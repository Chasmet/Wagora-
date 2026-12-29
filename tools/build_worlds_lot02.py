"""Original WAGORA environment kit. Pure Python/numpy glTF 2.0 writer."""
import math, json, struct, random, hashlib, os
from pathlib import Path
import numpy as np
from math import sin,cos,pi
ROOT=Path(os.environ.get("WAGORA_WORLD_ROOT",Path(__file__).resolve().parents[1]))
ROOT.mkdir(exist_ok=True,parents=True)
# each palette is curated for a different silhouette, topology and atmosphere
WORLD=[
("Premier-Sillage","Le Premier Sillage","Gare de Verrebois","Acier laiton et traverses en chêne","Vallée verte, cascades et rochers","Poussière, feuilles et effondrement de rochers", "4d7650","bda36d","285d59","d9a24e","99d9d4","a7c7a8"),
("Foret-des-Geants","La Forêt des Géants","Gare des Racines","Passerelle tressée sur racines","Arbres géants, champignons et canopée","Pollen, feuilles, éclats de souche", "233f3b","705334","4b7461","a38e50","82eeac","729696"),
("Mines-aux-Echos","Les Mines aux Échos","Gare du Filon","Voie minière rivetée et cristal","Grottes violet indigo, filons, stalactites","Cristaux qui vibrent et éboulement", "383450","6a647e","55447c","c59e77","c48bff","635c8b"),
("Mer-de-Cendres","La Mer de Cendres","Gare de Braise","Rail blindé ignifuge sur basalte","Volcans, coulées de lave et arches basaltiques","Cendres, geysers de braise et explosions volcaniques", "453a40","555158","713b32","f2a549","ff6825","9c543d"),
("Iles-de-Verre","Les Îles de Verre","Gare des Marées","Viaduc flottant nacré","Lagunes turquoise et îlots de verre","Écume, vagues, geysers et rupture de barrage", "227c88","b7c8b9","3a8b96","dcd89c","76e5fa","9cdde1"),
("Montagnes-du-Souffle","Les Montagnes du Souffle","Gare du Col","Crémaillère givrée sur pont renforcé","Pics enneigés, falaises bleutées","Neige, rafales et avalanches", "546e8c","8bafc7","567d9d","d7e8ee","a4e7ff","c1d9e8"),
("Cite-Suspendue","La Cité Suspendue","Gare des Vents","Monorail double à lévitation","Îles aériennes, tours et nacelles","Nuages, pales, décharges électriques", "577189","a2b9cb","406b91","f2d794","91d7ff","adc6eb"),
("Fabrique-du-Silence","La Fabrique du Silence","Gare de Forge","Voie industrielle en poutres treillis","Usines, conduites, turbines et cheminées","Vapeur, étincelles, rupture de machines", "38464b","777f82","374c55","eab34e","f9b743","87939a"),
("Route-Perdue","La Route Perdue","Gare des Brumes","Rails anciens sur arches de pierre","Ruines, obélisques, ponts et brume","Brume, fissures et écroulements", "53515e","797782","575365","c4ab90","dfc7ff","a89eae"),
("Au-dela-Horizon","Au-delà de l’horizon","Gare du Noyau","Rail de résonance à anneaux","Noyau fracturé, portail orbital et Terre stylisée","Arcs d’énergie, onde de rupture du dispositif", "172b46","476281","2c456f","e0b56d","70daff","596ba2"),
]
def rgb(h):return tuple((int(h[i:i+2],16)/255)**2.2 for i in (0,2,4))
def unit(v):
    a=np.asarray(v,dtype=float);n=np.linalg.norm(a);return a/max(n,1e-8)
def lerp(a,b,t):return np.array(a)*(1-t)+np.array(b)*t
class Model:
    def __init__(self):
        self.mats=[];self.names={};self.groups={};self.nodes={};self.moves=[];self.tris=0
    def material(self,n,c,metal=0,rough=.65,em=0):
        self.names[n]=len(self.mats)
        m={'name':n,'pbrMetallicRoughness':{'baseColorFactor':[*c,1],'metallicFactor':metal,'roughnessFactor':rough}}
        if em:m['emissiveFactor']=list(c);m['extensions']={'KHR_materials_emissive_strength':{'emissiveStrength':em}}
        self.mats.append(m);return n
    def geo(self,v,f,mat,node='Static',color=None):
        v=np.asarray(v,dtype=np.float32);f=np.asarray(f,dtype=np.int32)
        # flat normals, vertex colours; vertex dedup only matching flat normal
        a=v[f];norm=np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]);norm/=np.maximum(np.linalg.norm(norm,axis=1)[:,None],1e-8)
        col=np.ones((len(a)*3,3),np.float32) if color is None else np.asarray(color,dtype=np.float32)[f].reshape(-1,3)
        dest=self.groups.setdefault((node,mat),[]);dest.append(np.concatenate([a.reshape(-1,3),np.repeat(norm,3,axis=0),col],axis=1))
        self.tris+=len(f)
    def pivot(self,name,loc):self.nodes[name]=list(map(float,loc));return name
    def move(self,node,path,values,times):self.moves.append((node,path,values,times))
    def save(self,path):
        buf=bytearray();views=[];access=[];meshes=[];nodes=[];nodeids={}
        def pack(a,typ,component,target=None,limits=False):
            a=np.asarray(a,dtype=np.float32 if component==5126 else np.uint32);b=a.tobytes();off=len(buf);buf.extend(b)
            while len(buf)%4:buf.append(0)
            view={'buffer':0,'byteOffset':off,'byteLength':len(b)}
            if target:view['target']=target
            views.append(view);d={'bufferView':len(views)-1,'componentType':component,'count':len(a),'type':typ}
            if limits:
                d['min']=np.atleast_1d(np.min(a,axis=0)).astype(float).tolist();d['max']=np.atleast_1d(np.max(a,axis=0)).astype(float).tolist()
            access.append(d);return len(access)-1
        for nod in dict.fromkeys(k[0] for k in self.groups):
            prim=[];pivot=np.array(self.nodes.get(nod,[0,0,0]),np.float32)
            for (nn,mat),p in self.groups.items():
                if nn!=nod:continue
                a=np.concatenate(p);a[:,:3]-=pivot
                # dedup by rounded position, normal, colour
                u,idx=np.unique(np.round(a,5),axis=0,return_inverse=True)
                pos=pack(u[:,:3],'VEC3',5126,34962,True);no=pack(u[:,3:6],'VEC3',5126,34962);co=pack(u[:,6:9],'VEC3',5126,34962);ix=pack(idx,'SCALAR',5125,34963)
                prim.append({'attributes':{'POSITION':pos,'NORMAL':no,'COLOR_0':co},'indices':ix,'material':self.names[mat]})
            meshes.append({'name':nod,'primitives':prim});nodeids[nod]=len(nodes);n={'name':nod,'mesh':len(meshes)-1}
            if any(pivot): n['translation']=pivot.tolist()
            nodes.append(n)
        anim=None
        if self.moves:
            sam=[];chan=[]
            for n,p,v,t in self.moves:
                si=pack(np.array(t),'SCALAR',5126,None,True);so=pack(v,'VEC4' if p=='rotation' else 'VEC3',5126)
                sam.append({'input':si,'output':so,'interpolation':'LINEAR'});chan.append({'sampler':len(sam)-1,'target':{'node':nodeids[n],'path':p}})
            anim=[{'name':'Ambiance','samplers':sam,'channels':chan}]
        for name,pos in self.nodes.items():
            if name not in nodeids: nodes.append({'name':name,'translation':pos})
        j={'asset':{'version':'2.0','generator':'Sync 30 Numérique - WAGORA original kit 02'},'extensionsUsed':['KHR_materials_emissive_strength'],'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':meshes,'buffers':[{'byteLength':len(buf)}],'bufferViews':views,'accessors':access,'materials':self.mats}
        if anim:j['animations']=anim
        js=json.dumps(j,separators=(',',':')).encode();js+=b' ' *((-len(js))%4);data=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf
        path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(data)
        return {'file':str(path.relative_to(ROOT)),'bytes':len(data),'triangles':self.tris,'animations':1 if anim else 0,'nodes':len(nodes),'sha256':hashlib.sha256(data).hexdigest()}
def palette(i):
    w=WORLD[i];m=Model()
    for n,h,metal,rough,em in [('ground',w[6],0,.94,0),('bed',w[7],.07,.83,0),('paint',w[8],.28,.55,0),('trim',w[9],.65,.32,0),('glow',w[10],.18,.32,2.4),('horizon',w[11],0,.92,0),('steel','82919b',.85,.27,0),('dark','232b31',.5,.57,0),('wood','825638',.02,.9,0),('leaf','578c46',0,.86,0),('leaf2','789d43',0,.82,0),('light','ffdfa2',.1,.35,1.8),('white','e5eef2',.09,.6,0),('lava','ff371c',.06,.5,2.8),('water','3dabb5',.25,.25,0),('rock','6c7178',.07,.9,0),('crystal','ab7fea',.35,.27,.25),('red','af4c42',.24,.64,0)]:
        m.material(n,rgb(h),metal,rough,em)
    return m

# mesh primitives: all coordinates in glTF/Godot metres, Y up, route +Z
def box(m,p,s,mat,node='Static',angle=0,bevel=.035):
    x,y,z=p;a,b,c=np.array(s)*.5;u=min(bevel,a*.4,b*.4,c*.4)
    if u<.0001:u=0.0001
    ring=[(-a+u,-c),(a-u,-c),(a,-c+u),(a,c-u),(a-u,c),(-a+u,c),(-a,c-u),(-a,-c+u)]
    vs=[]
    for yy,fac in [(-b,.96),(-b+u,1),(b-u,1),(b,.96)]:
        for xx,zz in ring:
            xx*=fac;zz*=fac;vs.append((x+xx*cos(angle)+zz*sin(angle),y+yy,z-xx*sin(angle)+zz*cos(angle)))
    f=[]
    for j in range(3):
        for k in range(8):
            a0=j*8+k;b0=j*8+(k+1)%8;f.extend([(a0,b0,b0+8),(a0,b0+8,a0+8)])
    for k in range(1,7):f.extend([(0,k+1,k),(24,24+k,24+k+1)])
    # ring horizontal winding is -Y for CCW XZ; reverse all faces for outward
    m.geo(vs,[(a,c,b) for a,b,c in f],mat,node)
def cyl(m,a,b,r1,r2,mat,node='Static',n=12):
    a=np.array(a,float);b=np.array(b,float);d=unit(b-a);q=unit(np.cross(d,(0,1,0) if abs(d[1])<.9 else (1,0,0)));v=np.cross(d,q)
    vs=[a+r1*(cos(2*pi*k/n)*q+sin(2*pi*k/n)*v) for k in range(n)]+[b+r2*(cos(2*pi*k/n)*q+sin(2*pi*k/n)*v) for k in range(n)]
    f=[]
    for k in range(n):
        k2=(k+1)%n;f.extend([(k,k2,k2+n),(k,k2+n,k+n)])
    for k in range(1,n-1):f.extend([(0,k+1,k),(n,n+k,n+k+1)])
    m.geo(vs,f,mat,node)
def beam(m,a,b,r,mat,node='Static',n=8):cyl(m,a,b,r,r,mat,node,n)
def ell(m,p,s,mat,node='Static',n=12,k=6,rng=None):
    v=[(p[0],p[1]-s[1],p[2])]
    for j in range(1,k):
        th=-pi/2+pi*j/k
        for i in range(n):
            t=2*pi*i/n;rad=1 if rng is None else rng.uniform(.87,1.13)
            v.append((p[0]+s[0]*cos(th)*cos(t)*rad,p[1]+s[1]*sin(th)*rad,p[2]+s[2]*cos(th)*sin(t)*rad))
    v.append((p[0],p[1]+s[1],p[2]));f=[]
    for i in range(n):
        q=(i+1)%n;f.append((0,1+i,1+q))
        for j in range(k-2):a=1+j*n+i;b=1+j*n+q;f.extend([(a,a+n,b+n),(a,b+n,b)])
        f.append((len(v)-1,1+(k-2)*n+q,1+(k-2)*n+i))
    m.geo(v,f,mat,node)
def torus(m,p,r,t,mat,node='Static',axis='y',n=32,k=6,arc=2*pi):
    v=[]
    for i in range(n+1):
        a=arc*i/n
        for j in range(k):
            b=2*pi*j/k;x=(r+t*cos(b))*cos(a);z=(r+t*cos(b))*sin(a);y=t*sin(b)
            if axis=='z':y,z=z,y
            v.append((p[0]+x,p[1]+y,p[2]+z))
    f=[]
    for i in range(n):
        for j in range(k):
            a=i*k+j;b=i*k+(j+1)%k;f.extend([(a,b,b+k),(a,b+k,a+k)])
    if axis=='z':f=[(a,c,b) for a,b,c in f]
    m.geo(v,f,mat,node)
def crystal(m,p,r,h,mat='glow',node='Static',n=6):
    x,y,z=p;cyl(m,(x,y,z),(x,y+h*.68,z),r,r*.75,mat,node,n);cyl(m,(x,y+h*.68,z),(x+r*.18,y+h,z-r*.14),r*.75,.003,mat,node,n)
def arch(m,p,r,thick,mat='bed',node='Static',zwidth=.4):
    x,y,z=p
    v=[]
    for i in range(17):
        a=pi*i/16
        for rr in (r,r+thick):
            for zz in [-zwidth/2,zwidth/2]:v.append((x+cos(a)*rr,y+sin(a)*rr,z+zz))
    f=[]
    for i in range(16):
        for j,k in [(0,1),(1,3),(3,2),(2,0)]:
            a=4*i+j;b=4*i+k;f.extend([(a,b,b+4),(a,b+4,a+4)])
    f.extend([(0,2,3),(0,3,1),(64,65,67),(64,67,66)])
    m.geo(v,f,mat,node)
def rail(i,kind):
    m=palette(i);L=8 if kind!='Courbe' else 9.5*pi/4
    def path(t):
        if kind=='Courbe':
            a=t*pi/4;return np.array([9.5*(1-cos(a)),0,9.5*sin(a)]),a
        return np.array([0,1.25*t if kind=='Rampe' else 0,8*t]),0.
    def local(t,dx,dy):
        p,a=path(t);return tuple(p+np.array([cos(a)*dx,dy,-sin(a)*dx]))
    # custom profile extrusion, always the same wheel gauge 1.10m
    def profile(x,verts,mat):
        v=[]
        for j in range(25):
            for dx,dy in verts:v.append(local(j/24,x+dx,dy))
        N=len(verts);f=[]
        for j in range(24):
            for k in range(N):
                a=j*N+k;b=j*N+(k+1)%N;f.extend([(a,b,b+N),(a,b+N,a+N)])
        for k in range(1,N-1):f.extend([(0,k+1,k),(24*N,24*N+k,24*N+k+1)])
        m.geo(v,f,mat)
    for x in [-.55,.55]:
        # realistic rail I-section with cap/foot, chosen material details
        profile(x,[(-.135,-.065),(.135,-.065),(.135,-.018),(.055,-.018),(.055,.105),(.115,.105),(.115,.16),(-.115,.16),(-.115,.105),(-.055,.105),(-.055,-.018),(-.135,-.018)],'steel')
        if i in (2,3,6,7,9):profile(x,[(.12,.025),(.17,.025),(.17,.08),(.12,.08)],'glow' if i in (2,6,9) else 'trim')
    # bridge deck type differentiation
    if i in (0,2,3,5,7,8):profile(0,[(-1.06,-.44),(1.06,-.44),(1.06,-.2),(-1.06,-.2)],'bed')
    if i in (1,4,6,9):
        for x in [-.96,.96]:profile(x,[(-.12,-.55),(.12,-.55),(.12,-.2),(-.12,-.2)],'paint')
    for j in range(1,16):
        t=j/16;p,a=path(t);p[1]-=.13
        box(m,p,(1.89,.23,.29 if i in (0,1,8) else .34),'wood' if i in (0,1) else 'bed' if i in (2,5,8) else 'dark',angle=a)
        for x in [-.7,-.4,.4,.7]:
            q=local(t,x,-.035);cyl(m,q,(q[0],q[1]+.065,q[2]),.038,.033,'trim' if i!=5 else 'steel',n=6)
        if i==5:box(m,local(t,0,.03),(.27,.12,.19),'steel',angle=a)
        if i in (1,4,6,7,9):
            for side in (-1,1):
                q=local(t,side*.95,-.31);beam(m,q,local(min(1,t+.055),-side*.95,-.48),.045 if i!=9 else .075,'trim' if i in (4,9) else 'dark',n=6)
        if j%4==0:
            for side in [-1,1]:
                q=local(t,side*1.04,-.05);box(m,q,(.19,.17,.3),'paint',angle=a);box(m,(q[0],q[1]+.107,q[2]),(.14,.06,.22),'glow',angle=a)
        if i in [3,7] and j%2==0:
            box(m,local(t,0,-.31),(1.96,.21,.17),'trim',angle=a)
    if i in (4,6,8,9):
        for j in [3,8,13]:
            t=j/16;p,a=path(t)
            if i==4:
                for s in [-1,1]:ell(m,local(t,s*1.02,-.64),(.33,.25,.58),'paint');beam(m,local(t,s*1.02,-.27),local(t,s*1.02,-.56),.1,'trim')
            elif i==8:
                for x in [-.82,.82]:box(m,local(t,x,-.86),(.36,.9,.42),'bed',angle=a)
            else:
                for x in [-1.02,1.02]:
                    q=local(t,x,-.56);cyl(m,q,(q[0],q[1]+.18,q[2]),.23,.18,'glow',n=12)
    m.pivot('RailStart',path(0)[0]);m.pivot('RailEnd',path(1)[0])
    return m,{'length_m':round(L,3),'gauge_m':1.10,'entry':[0,0,0],'exit':list(map(float,path(1)[0])),'exit_yaw_degrees':45 if kind=='Courbe' else 0,'centerline':[list(map(float,path(j/24)[0])) for j in range(25)]}
def roof(m,p,w,d,h,mat='paint'):
    x,y,z=p;v=[(x-w/2,y,z-d/2),(x+w/2,y,z-d/2),(x,y+h,z-d/2),(x-w/2,y,z+d/2),(x+w/2,y,z+d/2),(x,y+h,z+d/2)]
    m.geo(v,[(0,2,1),(3,4,5),(0,1,4),(0,4,3),(0,3,5),(0,5,2),(1,2,5),(1,5,4)],mat)
def lamp(m,x,y,z,node='Static'):
    beam(m,(x,y,z),(x,y+.8,z),.055,'trim',node);cyl(m,(x,y+.76,z),(x,y+.95,z),.17,.12,'light',node,10);cyl(m,(x,y+.95,z),(x,y+1.12,z),.2,.015,'trim',node,10)
def station(i):
    m=palette(i);# transverse platform at x=3, rail runs z across front
    box(m,(3,-.17,4),(4.5,.34,8.0),'bed')
    for z in np.arange(.15,8,.35):
        box(m,(3.0,.019,float(z)),(4.35,.035,.32),'wood' if i<2 else 'bed',bevel=.01)
    for z in np.arange(.2,8,.6):box(m,(.87,.09,float(z)),(.17,.13,.43),'trim',bevel=.015)
    # Unique building forms: 10 tailor-made station designs.
    if i==0:
        box(m,(3.6,1.25,4.1),(2.6,2.5,4.4),'wood');roof(m,(3.6,2.57,4.1),3.3,5,1.15,'paint')
        for z in [2.4,5.8]:
            box(m,(2.27,1.4,z),(.08,.84,.83),'dark');box(m,(2.22,1.4,z),(.06,.68,.67),'glow')
            beam(m,(2.18,1.0,z),(2.18,1.85,z),.04,'trim')
        for z in [1.5,6.6]:beam(m,(1.32,.1,z),(1.32,2.18,z),.12,'wood');beam(m,(1.32,2.18,z),(3.2,2.18,z),.12,'wood')
        box(m,(2.23,2.25,4.1),(2.2,.14,5.5),'paint')
    elif i==1:
        for z in [1.25,3,5,6.75]:
            cyl(m,(4.5,.1,z),(4.1,3.8,z),.26,.15,'wood');cyl(m,(1.6,.1,z),(3.2,3.8,z),.2,.12,'wood');ell(m,(3.3,3.35,z),(1.9,.45,1.28),'leaf')
        for z in [1.6,6.5]:arch(m,(3.1,1.15,z),1.45,.16,'wood',zwidth=.25)
        for z in [2.1,6]:ell(m,(4.8,1.15,z),(.3,.55,.3),'glow')
    elif i==2:
        for z in [1.1,3,5,6.9]:
            box(m,(3.2,1.35,z),(3.7,2.7,.32),'bed');arch(m,(3.2,1.2,z),1.2,.28,'dark',zwidth=.7)
        box(m,(3.2,2.8,4),(3.6,.34,6.8),'dark')
        for z in [1.6,6.3]:crystal(m,(4.8,.1,z),.4,1.7)
    elif i==3:
        for z in [1.2,6.8]:
            box(m,(3.8,1.38,z),(2.55,2.75,.95),'dark');cyl(m,(4.5,2.6,z),(4.5,4.0,z),.23,.19,'dark');cyl(m,(4.5,4,z),(4.5,4.17,z),.3,.3,'trim')
        box(m,(3.8,2.61,4),(2.85,.4,6.6),'paint')
        for z in [2.5,4,5.5]:box(m,(2.38,1.4,z),(.1,1.1,1.15),'glow')
        for z in np.arange(1,7,.55):box(m,(2.4,2.9,float(z)),(.22,.2,.3),'trim')
    elif i==4:
        for z in [1.2,4,6.8]:
            for x in [1.4,4.8]:cyl(m,(x,-.2,z),(x,2.7,z),.11,.075,'trim');ell(m,(x,-.45,z),(.32,.23,.48),'paint')
            arch(m,(3.1,2.0,z),1.65,.09,'white',zwidth=.18)
        for z in [2,3.2,4.4,5.6,6.8]:box(m,(3.1,3.32,z),(2.55,.09,1.05),'paint',angle=.11)
    elif i==5:
        box(m,(3.6,1.22,4),(2.7,2.44,5.45),'bed')
        roof(m,(3.6,2.48,4),3.3,5.9,1.5,'white')
        for z in [1.65,6.35]:
            box(m,(2.21,1.56,z),(.12,.9,.92),'dark');box(m,(2.14,1.56,z),(.07,.71,.74),'light')
        for z in np.arange(1.3,6.9,.47):box(m,(3.0,2.5,float(z)),(.11,.12,.24),'trim')
    elif i==6:
        for z in [1.25,4,6.75]:
            for x in [1.4,4.9]:beam(m,(x,.05,z),(3.1,3.4,z),.11,'trim')
        for z in [1.25,4,6.75]:torus(m,(3.1,2.45,z),1.46,.11,'paint',axis='z')
        for z in [2,3.2,4.5,5.7,6.8]:box(m,(3.1,3.9,z),(2.16,.16,1.04),'white')
        for z in [1.2,6.8]:cyl(m,(4.85,-.7,z),(4.85,-.25,z),.45,.3,'glow')
    elif i==7:
        for z in [1.2,6.8]:box(m,(3.9,1.45,z),(2.4,2.9,1.1),'dark')
        for z in [1.4,4,6.6]:
            beam(m,(1.4,.1,z),(1.4,3,z),.12,'steel');beam(m,(1.4,.1,z),(4.7,3,z),.09,'trim')
        box(m,(3.2,3.0,4),(4,.28,6.3),'paint')
        for z in [2.3,4,5.7]:torus(m,(4.9,1.75,z),.48,.105,'trim',axis='z')
    elif i==8:
        for z in [1.2,3.05,4.95,6.8]:
            for x in [1.4,4.9]:box(m,(x,1.0,z),(.45,2,.53),'bed')
            arch(m,(3.14,1.9,z),1.56,.36,'rock',zwidth=.53)
        for z in [2,4,6]:box(m,(4.9,1.12,z),(.38,2.24,1.35),'paint')
        for z in [1.2,6.8]:crystal(m,(1.38,2.17,z),.19,.65,'crystal')
    else:
        for z in [1.35,4,6.65]:
            torus(m,(3.2,2.05,z),1.95,.18,'paint',axis='z',n=40);torus(m,(3.2,2.05,z),1.75,.04,'glow',axis='z',n=40)
        box(m,(3.2,3.8,4),(3.12,.32,6.4),'dark')
        for z in [2.1,4,5.9]:box(m,(4.85,1.55,z),(.45,2.3,1.2),'paint')
    # Station fixtures and functioning animated signal (physical rotation)
    for z in [1.05,6.95]:
        lamp(m,1.1,.13,z)
        box(m,(4.45,.32,z),(.68,.56,.58),'paint');box(m,(4.45,.65,z),(.74,.11,.63),'trim')
    box(m,(1.1,.8,4),(.19,1.65,.19),'dark');signal=m.pivot('Signal_Mobile',(1.1,1.7,4))
    box(m,(1.1,1.7,4),(.25,.32,.27),'dark',signal);box(m,(1.1,1.7,3.85),(.17,.20,.04),'glow',signal);beam(m,(1.1,1.7,4),(1.65,1.7,4),.065,'trim',signal)
    m.move(signal,'rotation',[[0,0,0,1],[0,sin(pi/5),0,cos(pi/5)],[0,0,0,1]],[0,1.5,3])
    m.pivot('PlatformSpawn',(2,0.12,3));m.pivot('Interaction',(2,0.12,4));return m
def terrain(m,i,rng):
    # clear travel corridor with varied side relief and distant silhouette
    step=1.5;nx=35;nz=43;vs=[];cols=[]
    for iz in range(nz):
        z=-8+iz*step
        for ix in range(nx):
            x=(ix-(nx-1)/2)*step
            side=max(0,abs(x)-5)
            h=-.50+min(1,side/9)*(sin(x*.31+z*.13)*.75+cos(z*.34-x*.13)*.55+.45)
            if i in [2,5,8]:h+=side*.09
            if i in [4,6]:h=-1.85+max(0,1-abs(x)/6)*1.3
            if i==3:h+=side*.03
            if i==9:h=-.6+side*.025*sin(z*.13)
            vs.append((x,h,z));shade=rng.uniform(.78,1.0);cols.append([shade]*3)
    f=[]
    for j in range(nz-1):
        for k in range(nx-1):
            a=j*nx+k;f.extend([(a,a+nx,a+1),(a+1,a+nx,a+nx+1)])
    m.geo(vs,f,'water' if i==4 else 'ground',color=cols)
def tree(m,x,z,h,rng,giant=False):
    a=(x,-.1,z);b=(x+rng.uniform(-.35,.35),h*.79,z+rng.uniform(-.4,.4));r=h*(.071 if giant else .044)
    cyl(m,a,b,r*1.15,r*.38,'wood',n=10)
    for j in range(4 if giant else 3):
        angle=rng.random()*2*pi;dist=h*.18;yy=h*(.6+j*.065);end=(x+cos(angle)*dist,yy+h*.18,z+sin(angle)*dist)
        beam(m,(b[0],yy,b[2]),end,r*.32,'wood',n=7)
        ell(m,end,(h*.22,h*.14,h*.19),'leaf2' if j%2 else 'leaf',n=10,k=5,rng=rng)
    ell(m,(b[0],h*.91,b[2]),(h*.20,h*.14,h*.18),'leaf',n=12,k=6,rng=rng)
def mountain(m,x,z,h,base,mat,rng):
    # multiple irregular geologic strata on conical mass
    v=[];n=12
    for j,(yy,rr) in enumerate([(0,base),(h*.25,base*.79),(h*.57,base*.52),(h*.84,base*.24),(h,base*.04)]):
        for k in range(n):
            a=2*pi*k/n;rad=rr*rng.uniform(.78,1.21);v.append((x+rad*cos(a)+j*.17,yy-1+rng.uniform(-.25,.25),z+rad*sin(a)))
    f=[]
    for j in range(4):
        for k in range(n):
            a=j*n+k;b=j*n+(k+1)%n;f.extend([(a,a+n,b+n),(a,b+n,b)])
    for k in range(1,n-1):f.append((48,48+k+1,48+k))
    m.geo(v,f,mat)
def background(i):
    m=palette(i);rng=random.Random(920+i);terrain(m,i,rng)
    for side in [-1,1]:
        for j in range(9):
            x=side*rng.uniform(15,26);z=j*7+rng.uniform(-2,3);h=rng.uniform(4.5,10) if i!=5 else rng.uniform(10,18)
            mountain(m,x,z,h,rng.uniform(4,8),'horizon' if i in (0,1,4,6,9) else 'rock' if i in (2,3,8) else 'white' if i==5 else 'bed',rng)
    if i==0:
        for j in range(31):
            side=(-1)**j;x=side*rng.uniform(6,19);z=rng.uniform(-5,48);tree(m,x,z,rng.uniform(2.4,5.6),rng)
        for j in range(42):
            x=rng.choice([-1,1])*rng.uniform(4.5,17);z=rng.uniform(-4,48);ell(m,(x,.18,z),(rng.uniform(.24,.8),rng.uniform(.2,.6),rng.uniform(.3,.75)),'rock',n=9,k=5,rng=rng)
        for x,z in [(-13,15),(15,39)]:
            box(m,(x,1.8,z),(3.2,4.6,1.5),'rock');water=m.pivot('Cascade_'+str(z),(x,2.05,z-1))
            for k in range(6):box(m,(x-1.1+k*.41,2.05,z-.98),(.27,4.1,.13),'water',water)
            m.move(water,'scale',[[1,1,1],[1,.93,1],[1,1,1]],[0,2,4])
    elif i==1:
        for j in range(29):tree(m,rng.choice([-1,1])*rng.uniform(6,20),rng.uniform(-3,50),rng.uniform(6,11),rng,True)
        for j in range(45):
            x=rng.choice([-1,1])*rng.uniform(5,20);z=rng.uniform(-5,50);h=rng.uniform(.35,1.25);beam(m,(x,-.05,z),(x,h,z),.08,'wood');ell(m,(x,h,z),(h*.65,h*.25,h*.58),'red' if j%3==0 else 'glow',n=10,k=5)
        for j in range(4):
            x=(-1)**j*(7+j);z=9+j*10;n=m.pivot('Liane_'+str(j),(x,3,z));beam(m,(x,3,z),(x+.5,1,z+.3),.06,'leaf',n);m.move(n,'rotation',[[0,0,0,1],[0,0,sin(.065),cos(.065)],[0,0,0,1]],[0,2,4])
    elif i==2:
        for j in range(36):
            x=rng.choice([-1,1])*rng.uniform(5.5,18);z=rng.uniform(-5,50);h=rng.uniform(.6,3.2);crystal(m,(x,0,z),h*.16,h,'crystal' if j%2 else 'glow')
        for j in range(14):
            z=j*4;arch(m,(0,4.5,z),7,.65,'rock',zwidth=.6)
            for x in [-5,-3,3,5]:cyl(m,(x,6.2,z),(x,3.6+rng.random()*1.7,z),.38,.025,'rock',n=7)
        for j in range(3):
            x=(-1)**j*7;z=10+j*12;n=m.pivot('Prisme_'+str(j),(x,.8,z));crystal(m,(x,.8,z),.36,1.5,'glow',n);m.move(n,'rotation',[[0,0,0,1],[0,1,0,0],[0,0,0,-1]],[0,3,6])
    elif i==3:
        for x,z in [(-14,17),(17,42)]:
            mountain(m,x,z,11,8,'dark',rng);torus(m,(x+.6,10.05,z),.96,.18,'lava')
            for k in range(6):beam(m,(x,9.7,z),(x+(-1)**k*(1.3+k*.64),.25,z+2+k*.53),.3,'lava',n=7)
        for j in range(28):
            x=rng.choice([-1,1])*rng.uniform(5,17);z=rng.uniform(-3,50);h=rng.uniform(.5,2.5);cyl(m,(x,-.1,z),(x,h,z),.4,.28,'dark',n=6);box(m,(x,h,z),(.5,.14,.5),'lava')
        for j in range(4):
            x=(-1)**j*6;z=8+j*10;n=m.pivot('Braise_'+str(j),(x,.5,z));ell(m,(x,.5,z),(.25,.8,.25),'lava',n);m.move(n,'scale',[[.5,.35,.5],[1,1.6,1],[.5,.35,.5]],[0,1.5,4])
    elif i==4:
        for j in range(18):
            x=rng.choice([-1,1])*rng.uniform(6,20);z=rng.uniform(-5,50);ell(m,(x,-.8,z),(2.1,.94,2.7),'bed',n=12,k=6,rng=rng)
            for k in range(3):crystal(m,(x+rng.uniform(-1,1),.05,z+rng.uniform(-1,1)),.25,rng.uniform(.7,2.6),'glow')
        for j in range(5):
            x=(-1)**j*(6+j);z=5+j*8;n=m.pivot('Onde_'+str(j),(x,-1.7,z));torus(m,(x,-1.7,z),1.5,.055,'white',n,n=24);m.move(n,'scale',[[.6,1,.6],[1.3,1,1.3],[.6,1,.6]],[0,2,4])
    elif i==5:
        for j in range(26):
            x=rng.choice([-1,1])*rng.uniform(6,20);z=rng.uniform(-4,55);h=rng.uniform(1,3.4);cyl(m,(x,-.15,z),(x,h,z),h*.34,.02,'white',n=9);cyl(m,(x,h*.45,z),(x,h*.81,z),h*.19,.01,'horizon',n=6)
        for j in range(6):
            x=(-1)**j*(9+j);z=5+j*8;n=m.pivot('Neige_'+str(j),(x,3,z));ell(m,(x,3,z),(2,.27,.84),'white',n,n=9,k=5);m.move(n,'translation',[[x,3,z],[x-1.7,3.2,z+.8],[x,3,z]],[0,3,6])
    elif i==6:
        for j in range(16):
            x=rng.choice([-1,1])*rng.uniform(8,24);z=rng.uniform(0,56);height=rng.uniform(1.4,5.4)
            cyl(m,(x,height-3,z),(x,height,z),.12,2.9,'rock',n=10);ell(m,(x,height,z),(3,.55,2.2),'ground',n=12,k=5)
            for k in range(2):box(m,(x+k*1.2-.5,height+1.1,z),(1,2.2,1.2),'paint');roof(m,(x+k*1.2-.5,height+2.2,z),1.3,1.5,.95,'white')
            torus(m,(x,height-.45,z),2.1,.11,'glow',n=24)
        for j in range(4):
            x=(-1)**j*8;z=8+j*11;n=m.pivot('Helice_'+str(j),(x,5,z));cyl(m,(x,4.8,z),(x,5.2,z),.28,.28,'trim',n)
            for a in range(4):
                t=a*pi/2;box(m,(x+cos(t)*1.1,5,z+sin(t)*1.1),(1.6,.1,.24),'white',n,angle=-t)
            m.move(n,'rotation',[[0,0,0,1],[0,1,0,0],[0,0,0,-1]],[0,1.5,3])
    elif i==7:
        for j in range(14):
            x=rng.choice([-1,1])*rng.uniform(7,22);z=j*4;h=rng.uniform(2.8,6.6);box(m,(x,h*.5,z),(3,h,2.8),'dark');box(m,(x,h*.65,z-1.42),(2.4,.38,.08),'glow')
            cyl(m,(x+.85,h,z),(x+.85,h+2.0,z),.35,.31,'steel');cyl(m,(x+.85,h+2,z),(x+.85,h+2.2,z),.42,.42,'trim')
            beam(m,(x-1.3,h*.45,z),(x-2.1,h*.45,z+2),.2,'trim')
        for j in range(4):
            x=(-1)**j*7;z=8+j*12;n=m.pivot('Turbine_'+str(j),(x,2.5,z));torus(m,(x,2.5,z),1.07,.12,'trim',axis='z')
            for a in range(6):t=a*pi/3;beam(m,(x,2.5,z),(x+cos(t)*.95,2.5+sin(t)*.95,z),.14,'steel',n,6)
            m.move(n,'rotation',[[0,0,0,1],[0,0,1,0],[0,0,0,-1]],[0,1.5,3])
    elif i==8:
        for j in range(16):
            x=rng.choice([-1,1])*rng.uniform(7,21);z=j*3.4;h=rng.uniform(2,5.5)
            for k in range(4):
                box(m,(x,k*h/4+h/8,z),(1.1,h/4-.045,.92),'bed',angle=.05*k)
            if j%3==0:arch(m,(x+1.8,h*.5,z),1.55,.31,'rock')
        for j in range(4):
            x=(-1)**j*7;z=9+j*12;n=m.pivot('Nacre_'+str(j),(x,1.9,z));crystal(m,(x,1.25,z),.36,1.3,'glow',n);m.move(n,'translation',[[x,1.9,z],[x,2.3,z],[x,1.9,z]],[0,2.5,5])
    else:
        for j in range(16):
            x=rng.choice([-1,1])*rng.uniform(6,19);z=rng.uniform(1,57);h=rng.uniform(2,7);crystal(m,(x,.05,z),h*.19,h,'paint' if j%2 else 'crystal');torus(m,(x,h*.55,z),h*.45,.09,'glow',n=24)
        # original stylised planet and concentric orbital machine; never a reused model
        ell(m,(0,18,67),(11,11,11),'water',n=32,k=16)
        for x,y,z,s in [(-3,21,59,3),(4,16,58,4),(-5,14,60,2),(1,24,61,2.5)]:ell(m,(x,y,z),(s,s*.65,s*.4),'leaf',n=12,k=6)
        for j in range(3):
            z=13+j*16;n=m.pivot('Anneau_'+str(j),(0,6,z));torus(m,(0,6,z),5.2,.16,'trim',n,axis='z',n=48);torus(m,(0,6,z),4.8,.055,'glow',n,axis='z',n=48)
            for k in range(8):
                a=2*pi*k/8;crystal(m,(cos(a)*5.2,6+sin(a)*5.2,z),.14,.55,'glow',n)
            m.move(n,'rotation',[[0,0,0,1],[0,0,1,0],[0,0,0,-1]],[0,4,8])
    m.pivot('EffectOrigin',(6,1.5,18));return m
def main():
    report=[]
    for i,w in enumerate(WORLD):
        folder=ROOT/'assets'/f'CH{i+1:02d}-{w[0]}'
        for kind in ['Droit','Courbe','Rampe']:
            m,meta=rail(i,kind);r=m.save(folder/f'WAGORA-CH{i+1:02d}-Rail-{kind}.glb');r.update(meta);r['type']='rail';r['variant']=kind;report.append(r)
        for kind,builder in [('Gare',station),('Panorama',background)]:
            m=builder(i);r=m.save(folder/f'WAGORA-CH{i+1:02d}-{kind}-anime.glb');r['type']=kind.lower();report.append(r)
        print(i+1,w[1],sum(x['bytes'] for x in report[-5:]),flush=True)
    data={'version':'2.0','date':'2026-12-29','coordinate_system':'Godot glTF, metres, Y up, rail +Z, common gauge 1.10 m','chapters':[{'chapter':i+1,'slug':w[0],'name':w[1],'station':w[2],'rail':w[3],'background':w[4],'effects':w[5],'sky_color':'#'+w[11],'glow':'#'+w[10]} for i,w in enumerate(WORLD)],'resources':report}
    (ROOT/'Registre-WAGORA-Lot02.json').write_text(json.dumps(data,ensure_ascii=False,indent=2));print('TOTAL',len(report),sum(x['bytes'] for x in report),sum(x['triangles'] for x in report),sum(x['animations'] for x in report))
if __name__=='__main__':main()
