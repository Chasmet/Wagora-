import os, sys, math, random, json
from math import sin, cos, pi, sqrt
from mathutils import Vector
import bpy
sys.path.insert(0,os.path.dirname(__file__))
import build_characters as C
V=Vector
OUT=os.environ.get('WAGORA_BOSS_OUTPUT',os.path.join(os.getcwd(),'exports','bosses'))
os.makedirs(OUT,exist_ok=True)
NAMES=['Gardien-des-Traverses','Cerf-de-Brume','Broyeur-Echo','Four-Ambulant','Leviathan-des-Marees','Veilleur-du-Sommet','Aiguilleur-Azur','Regulateur-Noir','Sentinelle-des-Brumes','Orchestrateur']
class Boss:
 def __init__(self,num,scale):
  C.reset(); C.S=scale; self.num=num; self.scale=scale; self.name=NAMES[num-1]; self.bones=[]; self.v=[]; self.f=[]; self.ids=[]; self.weights=[]; self.mats=[]; self.mi={}; self.limbs=[]; self.arms=[]; self.wings=[]; self.tails=[]; self.spins=[]; self.extras=[]; self.flying=False; self.bone('Root',(0,0,0),(0,0,.4),None)
 def bone(self,n,a,b,p='Body'):
  self.bones.append((n,tuple(a),tuple(b),p));return n
 def mat(self,n,c,r=.45,met=0,emit=None,strength=0,tex=None):
  m=C.mat(n,c,r,met,emit,strength)
  if tex:
   C.texture_detail(m,tex)
   # Packed, tileable PBR albedo. Surface variation follows metal, stone, fur and wood.
   np=C.np; N=192; rng=np.random.default_rng(self.num*101+len(self.mats)*23+5)
   y,x=np.mgrid[0:N,0:N].astype(float)/N
   noise=rng.random((N,N)); grain=(noise+np.roll(noise,1,0)+np.roll(noise,-1,0)+np.roll(noise,1,1)+np.roll(noise,-1,1))/5
   cloud=(np.sin(2*pi*(3*x+2*y))+.65*np.sin(2*pi*(7*x-5*y)+.6)+.45*np.cos(2*pi*(13*x+11*y)))/2.1
   if tex=='fur':field=.84+.19*cloud+.11*np.sin(2*pi*(65*x+1.9*np.sin(2*pi*y*4)))+.11*(grain-.5)
   elif tex=='fabric':field=.76+.21*cloud+.14*np.sin(2*pi*(24*x+2*np.sin(2*pi*y*3)))+.10*(grain-.5)
   else:
    scratches=np.maximum(0,(np.sin(2*pi*(34*x+4*y)+.7*np.sin(2*pi*y*9))-.93)*7)
    field=.74+.25*cloud+.14*(grain-.5)+.15*scratches
   base=np.clip(np.array(c)[None,None,:]*field[:,:,None],.001,1);srgb=np.where(base<.0031308,12.92*base,1.055*np.power(base,1/2.4)-.055)
   rgba=np.concatenate([srgb,np.ones((N,N,1))],axis=2).astype('float32')
   im=bpy.data.images.new('WGR_B%02d_%s_Albedo'%(self.num,m.name.replace(' ','_')),width=N,height=N,alpha=False)
   im.colorspace_settings.name='sRGB';im.pixels.foreach_set(rgba.ravel());im.pack()
   node=m.node_tree.nodes.new('ShaderNodeTexImage');node.image=im;m.node_tree.links.new(node.outputs['Color'],m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])

  self.mi[n]=len(self.mats);self.mats.append(m);return n
 def add(self,vs,fs,m,b,sm=True):
  off=len(self.v);self.v.extend(tuple(V(v)*self.scale) for v in vs);self.weights.extend([b]*len(vs))
  self.f.extend(tuple(i+off for i in f) for f in fs);self.ids.extend([(self.mi[m],sm)]*len(fs))
 def sphere(self,p,r,m,b,seg=20,rows=12,axis=None):
  p=V(p);u,v,n=C.basis(axis or (0,0,1));vs=[p+n*r[2]]
  for j in range(1,rows):
   t=pi*j/rows
   for i in range(seg):
    a=2*pi*i/seg;vs.append(p+u*(r[0]*sin(t)*cos(a))+v*(r[1]*sin(t)*sin(a))+n*(r[2]*cos(t)))
  vs.append(p-n*r[2]);fs=[]
  for i in range(seg):fs.append((0,1+i,1+(i+1)%seg))
  for j in range(rows-2):
   for i in range(seg):
    a=1+j*seg+i;c=1+j*seg+(i+1)%seg;fs.append((a,a+seg,c+seg,c))
  for i in range(seg):fs.append((len(vs)-1,1+(rows-2)*seg+(i+1)%seg,1+(rows-2)*seg+i))
  self.add(vs,fs,m,b)
 def profile(self,a,zaxis,prof,m,b,seg=24,flat=False):
  p=V(a);u,v,n=C.basis(zaxis);vs=[]
  for z,r in prof:
   for i in range(seg):q=2*pi*i/seg;vs.append(p+n*z+u*(r*cos(q))+v*(r*sin(q)))
  fs=[tuple(reversed(range(seg))),tuple((len(prof)-1)*seg+i for i in range(seg))]
  for j in range(len(prof)-1):
   for i in range(seg):fs.append((j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i))
  self.add(vs,fs,m,b,not flat)
 def rod(self,a,b,r,m,bone,r2=None,seg=18):
  a,b=V(a),V(b);d=b-a;r2=r if r2 is None else r2;l=d.length
  if l<.001:return
  self.profile(a,d,[(0,r*.78),(.06*l,r),(.94*l,r2),(l,r2*.78)],m,bone,seg)
 def tube(self,pts,rs,m,b,sides=12):
  pts=[V(x) for x in pts];vs=[];fs=[]
  for j,p in enumerate(pts):
   d=pts[min(j+1,len(pts)-1)]-pts[max(0,j-1)];u,v,n=C.basis(d,(0,1,0))
   for i in range(sides):a=2*pi*i/sides;vs.append(p+rs[j]*(u*cos(a)+v*sin(a)))
  for j in range(len(pts)-1):
   for i in range(sides):fs.append((j*sides+i,j*sides+(i+1)%sides,(j+1)*sides+(i+1)%sides,(j+1)*sides+i))
  fs.extend([tuple(reversed(range(sides))),tuple((len(pts)-1)*sides+i for i in range(sides))]);self.add(vs,fs,m,b)
 def curve(self,pts,r,m,b,end=None,n=18):
  pp=C.bezpath(pts,n);end=r if end is None else end;self.tube(pp,[r+(end-r)*i/(len(pp)-1) for i in range(len(pp))],m,b)
 def ring(self,p,axis,R,r,m,b,n=40,s=10):
  p=V(p);u,v,w=C.basis(axis);vs=[];fs=[]
  for i in range(n):
   a=2*pi*i/n;d=u*cos(a)+v*sin(a)
   for j in range(s):t=2*pi*j/s;vs.append(p+d*(R+r*cos(t))+w*(r*sin(t)))
  for i in range(n):
   for j in range(s):fs.append((i*s+j,((i+1)%n)*s+j,((i+1)%n)*s+(j+1)%s,i*s+(j+1)%s))
  self.add(vs,fs,m,b)
 def plate(self,p,axis,outline,depth,m,b,bevel=.13,up=(0,0,1)):
  p=V(p);u,v,n=C.basis(axis,up);vs=[];N=len(outline)
  for z,f in [(-depth*.5,1-bevel),(-depth*.30,1),(depth*.30,1),(depth*.5,1-bevel)]:
   for x,y in outline:vs.append(p+u*x*f+v*y*f+n*z)
  fs=[tuple(reversed(range(N))),tuple(3*N+i for i in range(N))]
  for j in range(3):
   for i in range(N):fs.append((j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i))
  self.add(vs,fs,m,b,False)
 def box(self,p,size,m,b,axis=(0,0,1)):
  x,y,z=[i*.5 for i in size];q=min(x,y)*.22
  self.plate(p,axis,[(-x+q,-y),(x-q,-y),(x,-y+q),(x,y-q),(x-q,y),(-x+q,y),(-x,y-q),(-x,-y+q)],z*2,m,b)
 def shield(self,p,axis,w,h,m,b,depth=.13):
  self.plate(p,axis,[(-w*.5,h*.25),(-w*.23,h*.5),(w*.23,h*.5),(w*.5,h*.25),(w*.40,-h*.22),(0,-h*.5),(-w*.40,-h*.22)],depth,m,b)
 def leaf(self,p,axis,w,h,m,b,depth=.055):
  self.plate(p,axis,[(0,-h*.54),(-w*.26,-h*.23),(-w*.49,h*.08),(-w*.30,h*.39),(0,h*.53),(w*.30,h*.39),(w*.49,h*.08),(w*.26,-h*.23)],depth,m,b,.18)
 def crystal(self,a,b,r,m,bone,seg=6):
  a,b=V(a),V(b);d=b-a;l=d.length
  self.profile(a,d,[(0,.55*r),(.12*l,r),(.70*l,r*.86),(l,.015*r)],m,bone,seg,True)
 def joint(self,p,axis,r,b,accent='Brass'):
  self.sphere(p,(r,r,r), 'Iron',b,18,10)
  p=V(p);axis=V(axis).normalized()
  for s in [-1,1]:
   q=p+axis*r*.68*s; self.rod(q,q+axis*s*.13*r,r*.80,accent,b);self.ring(q+axis*s*.14*r,axis,r*.71,.055*r,'Steel',b,24,8)
   self.rod(q,q+axis*s*.26*r,r*.29,'Iron',b,seg=10)
 def bolt(self,p,axis,r,b,mat='Brass'):
  p=V(p);n=V(axis).normalized();self.rod(p-n*.03,p+n*.045,r,mat,b,seg=6)
 def lamp(self,p,axis,r,b,col='Glow'):
  p=V(p);n=V(axis).normalized();self.rod(p-n*.16,p+n*.05,r*1.17,'Iron',b);self.ring(p+n*.06,n,r*1.02,r*.115,'Brass',b);self.sphere(p+n*.08,(r*.86,r*.86,r*.20),col,b,28,14,n)
  u,v,n=C.basis(n)
  for j in range(6):
   t=2*pi*j/6;self.bolt(p+n*.07+(u*cos(t)+v*sin(t))*r*1.09,n,r*.055,b)
 def gear(self,p,axis,R,b,mat='Brass',teeth=12):
  p=V(p);u,v,n=C.basis(axis);self.ring(p,n,R*.82,R*.14,mat,b,32,8);self.rod(p-n*R*.13,p+n*R*.13,R*.31,mat,b)
  for i in range(teeth):
   t=2*pi*i/teeth;d=u*cos(t)+v*sin(t);self.rod(p+d*R*.85,p+d*R*1.08,R*.11,mat,b,seg=8)
  for i in range(5):
   t=2*pi*i/5;self.rod(p+(u*cos(t)+v*sin(t))*R*.29,p+(u*cos(t)+v*sin(t))*R*.72,R*.09,mat,b,seg=8)
 def piston(self,a,b,r,bone,armor='Shell',plate=True):
  a,b=V(a),V(b);d=b-a;n=d.normalized()
  self.rod(a,b,r*.64,'Iron',bone);self.rod(a+d*.07,a+d*.57,r*.83,'Steel',bone)
  self.rod(a+d*.62,b-d*.06,r*.55,'Brass',bone)
  for t in [.10,.47,.63,.89]:self.ring(a+d*t,n,r*.72,r*.09,'Brass',bone,24,8)
  u,v,_=C.basis(n)
  for s in [-1,1]:
   q=u*s*r*.72;self.rod(a+d*.17+q,b-d*.15+q,r*.13,'Brass',bone)
  if plate:
   mid=(a+b)*.5;self.shield(mid+v*r*.64,v,r*1.65,d.length*.76,armor,bone,r*.34)
 def leg(self,k,points,kind='mech',armor='Shell',r=.30):
  a,c,d,e=map(V,points);h=self.bone('Leg%d_Upper'%k,a,c);j=self.bone('Leg%d_Lower'%k,c,d,h);f=self.bone('Leg%d_Foot'%k,d,e,j);self.limbs.append((h,j,f))
  if kind=='mech':
   self.joint(a,(1,0,0),r*1.2,h);self.piston(a,c,r,h,armor);self.joint(c,(1,0,0),r,j);self.piston(c,d,r*.80,j,armor)
   self.joint(d,(1,0,0),r*.70,f);self.box((d+e)*.5,(r*2.35,r*2.55,r*.92),armor,f)
   for s in [-1,0,1]: self.box(e+V((s*r*.61,-r*.15,.06)),(r*.55,r*1.22,r*.48),'Iron',f)
  else:
   self.sphere(a,(r*1.15,r*1.20,r*1.20),armor,h,20,12)
   self.tube([a,a.lerp(c,.40),c],[r,r*.90,r*.57],armor,h,16)
   self.sphere(c,(r*.61,r*.62,r*.64),armor,j,16,10);self.tube([c,c.lerp(d,.6),d],[r*.60,r*.44,r*.41],armor,j,16)
   if kind=='deer':
    self.box(e+V((0,0,.08)),(r*.86,r*1.40,r*.72),'Hoof',f)
    self.rod(d,e,r*.38,armor,f)
   else:
    self.sphere((d+e)*.50,(r*.78,r*.88,r*.49),armor,f)
    for s in [-1,0,1]:
     p=e+V((s*r*.47,-r*.24,.04));self.sphere(p,(r*.31,r*.50,r*.25),armor,f,16,10);self.crystal(p+V((0,-r*.26,0)),p+V((0,-r*.75,-r*.12)),r*.19,'Ivory',f)
 def arm(self,k,pts,r=.25,armor='Shell',tip='claw'):
  a,c,d=map(V,pts);h=self.bone('Arm%d_Upper'%k,a,c);j=self.bone('Arm%d_Fore'%k,c,d,h);q=self.bone('Arm%d_Tip'%k,d,d+V((0,-.4,0)),j);self.arms.append((h,j,q))
  self.joint(a,(1,0,0),r*1.12,h);self.piston(a,c,r,h,armor);self.joint(c,(1,0,0),r,j);self.piston(c,d,r*.82,j,armor);self.joint(d,(0,1,0),r*.75,q)
  if tip=='claw':
   for s in [-1,1]:
    bn=self.bone('Arm%d_Claw_%s'%(k,'L' if s<0 else 'R'),d+V((s*r*.55,0,0)),d+V((s*r*1.4,-r*.55,0)),q)
    path=[d+V((s*r*.50,0,0)),d+V((s*r*1.18,-r*.53,0)),d+V((s*r*.95,-r*1.38,0)),d+V((s*r*.25,-r*1.70,0))]
    self.curve(path,r*.33,armor,bn,r*.14)
    self.curve(path,r*.13,'Brass',bn,r*.05)
  return q
 def setup(self):
  self.mat('Iron',(.055,.058,.068),.52,.72,tex='scales');self.mat('Steel',(.22,.27,.31),.31,.86)
  self.mat('Brass',(.55,.29,.085),.33,.79,tex='leather');self.mat('Copper',(.42,.17,.07),.46,.65);self.mat('Ivory',(.81,.76,.61),.38,.22,tex='scales')
  self.mat('Wood',(.22,.10,.045),.76,tex='fabric');self.mat('Moss',(.13,.25,.075),.85);self.mat('Hoof',(.09,.08,.08),.5)
 def colors(self,base,glow,secondary=None):
  self.mat('Shell',base,.40,.48,tex='scales');self.mat('Accent',secondary or tuple(min(1,c*1.40+.04) for c in base),.42,.42)
  self.mat('Glow',glow,.26,.12,glow,3.8);self.mat('GlowSoft',tuple(min(1,.15+c*.65) for c in glow),.37,.17,glow,.65)
 def rivetband(self,p,axis,R,b):
  p=V(p);u,v,n=C.basis(axis);self.ring(p,n,R,.06,'Brass',b)
  for i in range(12):
   t=2*pi*i/12;d=u*cos(t)+v*sin(t);self.bolt(p+R*d,n,.045,b)
 def wing(self,name,root,mid,tip,edgepoints,mat,boneparent='Body',r=.16):
  root,mid,tip=map(V,(root,mid,tip));h=self.bone(name+'_Upper',root,mid,boneparent);j=self.bone(name+'_Outer',mid,tip,h);self.wings.append((h,j))
  self.rod(root,mid,r,'Brass',h,r*.65);self.rod(mid,tip,r*.66,'Brass',j,r*.18)
  # One continuous membrane, smoothly skinned across the wing joint.
  # Each span row is connected to its neighbours; no disconnected triangular panels.
  rootback=root+V((0,.83,-.55));e0,e1=map(V,edgepoints)
  vs=[];fs=[];N=28;W=9
  def interp(t,pts,ts):
   for k in range(len(ts)-1):
    if t<=ts[k+1]+1e-8:return pts[k].lerp(pts[k+1],(t-ts[k])/(ts[k+1]-ts[k]))
   return pts[-1]
  for i in range(N+1):
   t=i/N;lead=interp(t,[root,mid,tip],[0,.46,1]);trail=interp(t,[rootback,e0,e1,tip],[0,.46,.78,1])
   scallop=sin(pi*((t*3)%1))*.13*sin(pi*t)
   trail+=V((0,-scallop,scallop))
   wgt=max(0,min(1,(t-.40)/.19))
   for j in range(W+1):
    v=j/W;point=lead.lerp(trail,v)+V((0,0,.12*sin(pi*v)*sin(pi*t)))
    vs.append(point)
   # j above is grid index, store actual wing bone outside loop
  for i in range(N):
   for j0 in range(W):
    a=i*(W+1)+j0;fs.append((a,a+1,a+W+2,a+W+1))
  off=len(self.v);self.add(vs,fs,mat,h)
  for i in range(N+1):
   wt=max(0,min(1,(i/N-.40)/.19))
   for j0 in range(W+1):self.weights[off+i*(W+1)+j0]=((h,1-wt),(name+'_Outer',wt))
  self.curve([rootback,e0,mid],r*.23,'Brass',h,r*.12,18)
  self.curve([e0,e1,tip],r*.22,'Brass',name+'_Outer',r*.10,22)
  self.rod(mid,e1,r*.22,'GlowSoft',name+'_Outer',r*.08)
  self.rod(root,rootback,r*.17,'GlowSoft',h,r*.08)
 def tail(self,pts,r,organic=False):
  pts=list(map(V,pts))
  for i,(a,b) in enumerate(zip(pts[:-1],pts[1:])):
   n=self.bone('Tail%02d'%i,a,b,'Body' if i==0 else 'Tail%02d'%(i-1));self.tails.append(n);rr=r*(1-i/(len(pts)-.5))**.75
   self.tube([a,a.lerp(b,.35),b],[rr,rr*.98,rr*.80],'Shell',n,18)
   if organic:
    self.crystal(a+V((0,0,rr*.7)),a+V((0,.15,rr*2.0)),rr*.44,'GlowSoft',n)
    for s in [-1,1]:self.shield(a.lerp(b,.35)+V((s*rr*.74,0,0)),(s,0,0),rr*1.20,rr*1.25,'Accent',n,rr*.12)
   else:
    self.ring(a+(b-a)*.22,b-a,rr*1.01,rr*.12,'Brass',n,28,8);self.lamp(a+V((0,0,rr*.82)),(0,0,1),rr*.28,n)
    for s in [-1,1]:self.crystal(a.lerp(b,.4)+V((s*rr*.60,0,0)),a.lerp(b,.7)+V((s*rr*1.84,.22,.02)),rr*.31,'GlowSoft',n)
  return self.tails[-1]
 def finish(self):
  rig=C.rig_make('Boss%02d'%self.num,self.bones);mesh=bpy.data.meshes.new(self.name+'Mesh');mesh.from_pydata(self.v,[],self.f);mesh.update()
  for mat in self.mats:mesh.materials.append(C.MAT[mat.name] if False else mat)
  for po,(mi,sm) in zip(mesh.polygons,self.ids):po.material_index=mi;po.use_smooth=sm
  uv=mesh.uv_layers.new(name='UVMap')
  for po in mesh.polygons:
   axis=max(range(3),key=lambda k:abs(po.normal[k]));aa=(axis+1)%3;bb=(axis+2)%3
   for li in po.loop_indices:
    p=mesh.vertices[mesh.loops[li].vertex_index].co/self.scale;uv.data[li].uv=(p[aa]*.72,p[bb]*.72)
  ob=bpy.data.objects.new(self.name,mesh);bpy.context.collection.objects.link(ob)
  by={}
  for i,b in enumerate(self.weights):
   if isinstance(b,str):by.setdefault((b,1.0),[]).append(i)
   else:
    for bn,w in b:
     if w>1e-6:by.setdefault((bn,round(w,6)),[]).append(i)
  vg={}
  for (bn,w),ids in by.items():
   if bn not in vg:vg[bn]=ob.vertex_groups.new(name=bn)
   vg[bn].add(ids,w,'REPLACE')
  ob.parent=rig;mod=ob.modifiers.new('Armature','ARMATURE');mod.object=rig
  self.rig=rig;self.ob=ob
  return rig,ob
 # textures map contains Blender materials, not names: helper sets names above.
def guard():
 b=Boss(1,.70);b.setup();b.colors((.035,.20,.25),(1,.42,.055),(.15,.37,.40));b.bone('Body',(0,0,1.9),(0,0,2.7),'Root');b.bone('Head',(0,-.8,2.7),(0,-.8,3.35))
 b.profile((0,.15,2.05),(0,1,0),[(-1.5,.80),(-1.38,1.01),(-1.10,1.10),(1.06,1.10),(1.35,.90)],'Shell','Body',40)
 for yy in [-1.22,-.58,.44,1.20]:b.rivetband((0,yy+.15,2.05),(0,1,0),1.09,'Body')
 b.lamp((0,-1.43,2.07),(0,-1,0),.53,'Body')
 for s in [-1,1]:
  b.gear((s*1.04,-.55,2.05),(s,0,0),.46,'Body',teeth=14)
  for z in [1.73,2.05,2.36]:
   b.box((s*1.05,.48,z),(1.50,.24,.13),'Wood','Body',(s,0,0))
   for y in [-.10,1.04]:b.bolt((s*1.14,y,z),(s,0,0),.065,'Body')
  for i in range(7):
   b.sphere((s*.60+random.uniform(-.13,.13),.32+i*.12,3.02),(.22,.19,.075),'Moss','Body',10,7)
 b.sphere((0,-.84,3.08),(.67,.52,.53),'Shell','Head',32,20);b.plate((0,-1.24,2.94),(0,-1,0),[(-.61,.12),(.61,.12),(.46,-.24),(-.46,-.24)],.21,'Brass','Head')
 for s in [-1,1]:
  b.lamp((s*.29,-1.26,3.13),(0,-1,0),.19,'Head')
  for k,y in enumerate([-.95,.95]):
   i=k+(0 if s<0 else 2);b.leg(i,[(s*.82,y,1.70),(s*1.27,y-.12,.90),(s*1.39,y,.21),(s*1.42,y-.13,.12)],r=.34)
  k=0 if s<0 else 1;b.arm(k,[(s*.91,.42,2.79),(s*1.38,.22,4.07),(s*1.65,-.65,3.70)],.29,tip='claw')
 b.curve([(-.33,-.80,3.56),(-.32,-.80,3.87),(.32,-.80,3.87),(.33,-.80,3.56)],.07,'Brass','Head')
 for x in [-.34,-.16,.0,.16,.34]:b.box((x,-1.39,1.58),(.09,.30,.08),'Iron','Body',(0,-1,0))
 return b
def deer():
 b=Boss(2,.76);b.setup();b.colors((.20,.29,.145),(.20,.93,.67),(.39,.46,.24));b.mat('Fur',(.69,.53,.34),.83,tex='fur');b.mat('Cream',(.88,.77,.53),.86,tex='fur');b.mat('Bark',(.25,.13,.06),.82,tex='fabric');b.mat('Leaf',(.28,.46,.09),.72);b.mat('Nose',(.048,.026,.018),.48);b.mat('Iris',(.9,.53,.055),.32,emit=(.7,.26,.02),strength=.24)
 b.bone('Body',(0,0,2.12),(0,0,2.90),'Root');b.bone('Neck',(0,-.68,2.38),(0,-1.02,3.35));b.bone('Head',(0,-1.05,3.31),(0,-1.55,3.68),'Neck')
 b.sphere((0,.15,2.29),(.65,1.21,.70),'Fur','Body',36,24);b.sphere((0,-.10,2.13),(.55,1.0,.58),'Cream','Body',32,20)
 b.tube([(0,-.60,2.29),(0,-.83,2.70),(0,-.98,3.10),(0,-1.04,3.48)],[.48,.42,.35,.29],'Cream','Neck',28)
 b.sphere((0,-1.25,3.48),(.34,.52,.34),'Fur','Head',30,20);b.sphere((0,-1.66,3.35),(.24,.34,.23),'Cream','Head',24,16);b.sphere((0,-1.93,3.41),(.16,.10,.10),'Nose','Head',24,12)
 b.bone('Jaw',(0,-1.29,3.32),(0,-1.74,3.20),'Head');b.sphere((0,-1.57,3.25),(.22,.32,.13),'Cream','Jaw')
 for s in [-1,1]:
  n=V((s*.90,-.35,.06));p=V((s*.29,-1.43,3.55));b.sphere(p,(.14,.11,.08),'Nose','Head',20,12,n);b.sphere(p+n*.068,(.108,.085,.037),'Iris','Head',20,12,n);b.sphere(p+n*.092,(.060,.059,.02),'Nose','Head',16,10,n)
  ear=b.bone('Ear'+str(s),(s*.25,-1.07,3.63),(s*.69,-.94,3.88),'Head');b.sphere((s*.48,-1.01,3.75),(.15,.10,.33),'Fur',ear,22,12,(s,.10,.30));b.sphere((s*.50,-1.10,3.76),(.105,.044,.23),'Cream',ear,20,12,(s,.05,.30))
  for k,y in enumerate([-.68,.83]):
   i=k+(0 if s<0 else 2);b.leg(i,[(s*.42,y,2.20),(s*.47,y+(0.20 if k else -.10),1.22),(s*.46,y-.05,.31),(s*.47,y-.13,.08)],kind='deer',armor='Fur',r=.28 if not k else .34)
  # Ancient tree antlers, 3 major prongs each, small branches and glowing mushrooms.
  main=[(s*.18,-1.09,3.75),(s*.47,-.98,4.22),(s*.92,-.80,4.37),(s*1.40,-.64,4.16),(s*1.91,-.57,4.37),(s*2.15,-.54,4.97)]
  b.curve(main,.13,'Bark','Head',.026,32)
  for j in [1,2,3,4]:
   p=V(main[j]);t=p+V((s*.20,.09,.65+(.12 if j%2 else 0)));b.curve([p,p+V((s*.05,.10,.30)),t],.075,'Bark','Head',.009)
   b.sphere(p+V((0,0,.13)),(.12,.10,.06),'Moss','Head',12,8)
   for k in range(2):
    q=p+V((s*(.07+k*.09),-.02,.13));b.rod(q,q+V((0,0,.15)),.035,'Cream','Head',seg=9);b.sphere(q+V((0,0,.16)),(.10,.09,.06),'GlowSoft','Head',16,9)
 # Distinct overlapping leaf coat along back and neck.
 for row in range(5):
  for j in range(14):
   a=pi*(j/13);y=-.83+row*.43;z=2.32+.67*sin(a);x=.65*cos(a)
   b.leaf((x,y+(j%2)*.08,z), (cos(a),0,sin(a)),.21+.035*sin(row+j),.39+.08*sin(j*.7),['Shell','Accent','Leaf'][(row+j)%3],'Body',.065)
 for s in [-1,1]:
  for j in range(10):
   p=(s*(.20+.12*sin(j*.7)),-.84-j*.020,2.65+j*.065);b.crystal(p,(s*.34,-.63,2.40+j*.065),.09,'Cream','Neck',8)
 # Layers of narrow, tapered mane tufts and bark foliage
 for row in range(7):
  for j in range(9):
   t=2*pi*j/9;z=2.46+row*.125;radius=.40-row*.014;p=V((radius*cos(t),-.85-row*.033+radius*sin(t),z))
   end=p+V((.10*cos(t),.11*sin(t),-.36))
   b.tube([p,p.lerp(end,.48),end],[.078,.061,.007],'Cream' if sin(t)<.28 else 'Fur','Neck',9)
 for s in [-1,1]:
  for j in range(9):
   p=V((s*(.33+.028*j),-.98+j*.052,4.0+.10*sin(j)))
   b.leaf(p,(0,-1,.4),.15,.22,'Leaf','Head',.025)
 b.bone('Tail00',(0,1.15,2.47),(0,1.61,2.05));b.tails.append('Tail00');b.sphere((0,1.40,2.26),(.17,.18,.38),'Cream','Tail00',20,14,(0,.6,-.6))
 return b
def crusher():
 b=Boss(3,.82);b.setup();b.colors((.20,.115,.40),(1,.18,.025),(.37,.26,.65));b.mat('Quartz',(.42,.27,.87),.25,.18,emit=(.25,.11,.60),strength=.45)
 b.bone('Body',(0,0,1.7),(0,0,2.7),'Root');b.bone('Core',(0,-.9,1.78),(0,-1.5,1.78));b.spins.append('Core')
 b.sphere((0,0,1.9),(1.17,1.17,.92),'Iron','Body',36,24);b.sphere((0,.09,2.25),(1.22,1.20,.77),'Shell','Body',36,24)
 for j in range(5):
  a=-pi*.63+j*pi*.315; p=(1.03*sin(a),.04,2.20+.71*cos(a))
  b.shield(p,(sin(a),0,cos(a)),.67,1.52,'Accent','Body',.12);b.curve([(p[0],-.9,p[2]-.10),p,(p[0],.93,p[2]-.10)],.045,'Copper','Body')
 for j in range(7):b.crystal(((j-3)*.25,.25,2.75),((j-3)*.33,.44,3.25+(.18 if j==3 else 0)),.18,'Quartz','Body')
 b.lamp((0,-1.12,1.86),(0,-1,0),.47,'Core')
 for s in [-1,1]:
  for j,y in enumerate([-.68,.03,.73]):b.leg(j+(0 if s<0 else 3),[(s*.91,y,1.56),(s*1.85,y-.07,1.13),(s*2.12,y+.17,.20),(s*2.25,y+.11,.11)],r=.22,armor='Shell')
  k=0 if s<0 else 1;d=(s*1.99,-1.06,2.69);tip=b.arm(k,[(s*.99,-.58,2.05),(s*1.61,-.87,2.53),d],.38,'Shell',tip='none')
  b.gear(d,(0,-1,0),.41,tip,'Copper',14)
  for sign in [-1,1]:
   bn=b.bone('Arm%d_Claw_%s'%(k,'L' if sign<0 else 'R'),(d[0],d[1],d[2]+sign*.22),(d[0]+s*.70,d[1]-.30,d[2]+sign*.27),tip)
   path=[(d[0],d[1],d[2]+sign*.23),(d[0]+s*.52,d[1]-.10,d[2]+sign*.62),(d[0]+s*.96,d[1]-.25,d[2]+sign*.34),(d[0]+s*.79,d[1]-.38,d[2]+sign*.06)]
   b.curve(path,.24,'Shell',bn,.10);b.curve(path,.10,'Copper',bn,.045)
   for j in range(3):
    p=V(path[1]).lerp(V(path[2]),j*.36);b.crystal(p,p+V((s*.09,-.12,-sign*.35)),.20,'Quartz',bn)
  b.curve([(s*.8,-.52,2.15),(s*1.4,-.23,1.78),(s*1.87,-.63,2.45)],.07,'Copper','Body')
 return b
def furnace():
 b=Boss(4,.91);b.setup();b.colors((.19,.075,.036),(1,.28,.015),(.36,.15,.057));b.mat('Brick',(.48,.16,.055),.83,tex='scales');b.mat('Valve',(.55,.055,.025),.41,.63)
 b.bone('Body',(0,0,2.15),(0,0,3.13),'Root');b.bone('Head',(0,0,3.29),(0,0,4.02));b.bone('Chimney',(0,0,3.73),(0,0,4.43),'Head')
 b.sphere((0,0,2.71),(1.12,.91,1.22),'Shell','Body',36,24);b.profile((0,0,2.65),(0,0,1),[(-.70,.92),(-.38,1.12),(.40,1.13),(.65,.94)],'Brick','Body',40)
 for z in [1.95,2.20,3.03,3.33]:b.rivetband((0,0,z),(0,0,1),1.04 if z>2.1 and z<3.1 else .91,'Body')
 for row in range(4):
  for j in range(14):
   t=2*pi*(j+.5*(row%2))/14; b.shield((1.10*cos(t),1.04*sin(t),2.13+row*.24),(cos(t),sin(t),0),.48,.22,'Brick','Body',.075)
 for x in [-.56,0,.56]:
  b.box((x,-sqrt(max(.22,1.14**2-x*x))-.015,2.62),(.22,.72,.10),'Iron','Body',(x*.22,-1,0));b.box((x,-sqrt(max(.22,1.14**2-x*x))-.085,2.62),(.14,.55,.06),'Glow','Body',(x*.22,-1,0))
 b.lamp((0,-.85,3.49),(0,-1,0),.24,'Body','Ivory')
 for i in range(6):
  t=2*pi*i/6;b.bolt((.18*cos(t),-.924,3.49+.18*sin(t)),(0,-1,0),.025,'Body','Iron')
 b.profile((0,0,3.60),(0,0,1),[(0,.55),(.24,.44),(.49,.39),(.65,.50)],'Iron','Chimney',32)
 for z in [3.65,3.98,4.23]:b.ring((0,0,z),(0,0,1),.47,.07,'Copper','Chimney')
 for j in range(8):
  t=2*pi*j/8;b.box((.42*cos(t),.42*sin(t),4.09),(.12,.25,.07),'Glow','Chimney',(cos(t),sin(t),0))
 for s in [-1,1]:
  k=0 if s<0 else 1;b.leg(k,[(s*.65,0,1.94),(s*.91,-.22,.91),(s*1.00,-.05,.25),(s*1.03,-.31,.10)],r=.37)
  d=(s*1.80,-.31,1.58);tip=b.arm(k,[(s*1.0,0,3.14),(s*1.63,.02,2.44),d],.38,'Shell',tip='claw' if s<0 else 'none')
  valve=b.bone('Valve%d'%k,(s*1.14,0,3.54),(s*1.14,0,3.93),'Body');b.spins.append(valve)
  b.rod((s*1.14,0,3.44),(s*1.14,0,3.85),.17,'Brass',valve);b.ring((s*1.14,0,3.87),(0,0,1),.35,.058,'Valve',valve)
  for j in range(4):
   a=j*pi/2;b.rod((s*1.14,0,3.87),(s*1.14+.32*cos(a),.32*sin(a),3.87),.047,'Valve',valve)
  b.curve([(s*.55,.26,3.55),(s*.86,.26,3.96),(s*1.05,.14,3.60)],.09,'Copper','Body')
  if s>0:
   b.shield((2.02,-.58,2.07),(0,-1,0),1.37,1.73,'Iron',tip,.35);b.shield((2.02,-.79,2.07),(0,-1,0),1.15,1.52,'Shell',tip,.18)
   for z in [1.47,2.62]:b.box((2.02,-.91,z),(1.03,.12,.08),'Brass',tip,(0,-1,0))
   for x in [1.78,2.02,2.26]:b.box((x,-.90,2.16),(.055,.48,.06),'Glow',tip,(0,-1,0))
 return b
def leviathan():
 b=Boss(5,.90);b.setup();b.colors((.035,.19,.25),(.045,.91,.94),(.12,.42,.55));b.mat('Membrane',(.12,.56,.67),.29,.21,emit=(.08,.44,.61),strength=.40);b.flying=True
 b.bone('Body',(0,0,2.45),(0,-.3,3.02),'Root');b.bone('Head',(0,-.73,2.52),(0,-1.36,2.64))
 b.sphere((0,.06,2.55),(1.12,1.04,.56),'Shell','Body',36,24);b.sphere((0,-.70,2.58),(.93,.70,.48),'Accent','Head',32,20);b.sphere((0,-.28,2.24),(.89,.82,.26),'Ivory','Body',30,18)
 for s in [-1,1]:
  b.lamp((s*.50,-1.13,2.65),(s*.36,-.9,.05),.27,'Head')
  b.curve([(s*.22,-1.24,2.80),(s*.64,-.91,2.94),(s*.98,-.25,2.81)],.07,'Brass','Head')
  b.wing('Fin'+str(s),(s*.70,-.47,2.72),(s*1.92,-.32,2.95),(s*3.06,-.05,2.83),[(s*1.34,.77,2.10),(s*2.48,.70,2.17)],'Membrane',r=.17)
  b.shield((s*1.28,-.43,2.88),(0,0,1),.77,1.26,'Shell','Fin'+str(s)+'_Upper',.15)
  k=0 if s<0 else 1;tip=b.arm(k,[(s*.74,-.30,2.28),(s*1.05,-.51,1.77),(s*1.37,-.73,1.42)],.19,tip='claw')
  b.crystal((s*1.30,-.85,1.43),(s*1.72,-1.04,.91),.22,'GlowSoft',tip)
 b.ring((0,0,2.96),(0,0,1),.74,.06,'Brass','Body');b.lamp((0,.09,3.02),(0,0,1),.20,'Body')
 end=b.tail([(0,.79,2.47),(0,1.43,2.28),(-.18,2.05,1.98),(-.70,2.55,1.67),(-.58,3.12,1.40),(.0,3.44,1.20),(.63,3.30,1.02),(1.0,2.80,.95)],.40)
 for s in [-1,1]:b.crystal((1.0,2.80,.95),(1.+s*.63,2.35,.80),.22,'Membrane',end)
 return b
def summit():
 b=Boss(6,1.04);b.setup();b.colors((.64,.70,.75),(.07,.77,1),(.85,.87,.82))
 b.bone('Body',(0,0,2.1),(0,0,2.9),'Root');b.bone('Neck',(0,-.8,2.48),(0,-1.23,3.55));b.bone('Head',(0,-1.23,3.55),(0,-1.75,3.65),'Neck')
 b.sphere((0,.16,2.36),(.82,1.35,.76),'Iron','Body',32,20);b.sphere((0,.20,2.58),(.9,1.37,.65),'Shell','Body',32,20)
 b.tube([(0,-.73,2.46),(0,-.97,2.88),(0,-1.20,3.48)],[.48,.42,.29],'Iron','Neck',24)
 for j in range(5):b.shield((0,-1.01-j*.06,2.62+j*.17),(0,-1,0),.78-j*.06,.53,'Ivory','Neck',.15)
 b.sphere((0,-1.43,3.58),(.46,.59,.35),'Ivory','Head',32,18);b.shield((0,-1.87,3.46),(0,-1,0),.53,.39,'Shell','Head',.12);b.crystal((0,-1.03,2.73),(0,-1.38,2.19),.29,'Glow','Neck')
 for s in [-1,1]:
  b.lamp((s*.36,-1.65,3.65),(s*.9,-.35,.02),.15,'Head')
  for j,y in enumerate([-.82,.20,1.06]):b.leg(j+(0 if s<0 else 3),[(s*.70,y,2.20),(s*1.04,y-.12,1.19),(s*1.16,y+.03,.24),(s*1.21,y-.18,.09)],r=.28,armor='Ivory')
  horn=b.bone('Horn'+str(s),(s*.30,-1.21,3.78),(s*.75,-.99,4.32),'Head');b.extras.append(horn)
  path=[(s*.30,-1.21,3.78),(s*.77,-1.13,4.50),(s*1.20,-.94,4.70),(s*1.65,-.65,4.30),(s*1.51,-.47,3.97)]
  b.curve(path,.17,'Ivory',horn,.07,26);b.curve([(x,y+.10,z-.08) for x,y,z in path],.09,'Steel',horn,.025)
  for j in range(len(path)-1):b.rod(path[j],path[j+1],.035,'Brass',horn)
  # two folded bridge girders, physically separate on the back
  bn=b.bone('Bridge'+str(s),(s*.62,.18,2.91),(s*.75,1.28,3.02));b.extras.append(bn)
  for h in [0,.38]:
   a=V((s*.76,-.38,2.99+h));c=V((s*.76,1.62,2.99+h));b.rod(a,c,.105,'Steel',bn);b.rod(a+V((s*.18,0,0)),c+V((s*.18,0,0)),.073,'Brass',bn)
  for j in range(6):
   y=-.38+j*.37;b.rod((s*.76,y,3.0),(s*.76,y+.33,3.37),.055,'Steel',bn)
  for j in range(5):b.box((s*.75,-.23+j*.40,3.41),(.49,.29,.12),'Ivory',bn)
 return b
def azure():
 b=Boss(7,1.05);b.setup();b.colors((.025,.075,.27),(.055,.54,1),(.12,.25,.58));b.flying=True
 b.bone('Body',(0,0,2.25),(0,0,3.28),'Root');b.bone('Core',(0,-.78,2.76),(0,-1.30,2.76));b.bone('Crown',(0,0,3.58),(0,0,4.40));b.spins.append('Crown')
 b.profile((0,0,1.90),(0,0,1),[(-.35,1.02),(-.23,1.07),(.16,.80),(.60,.54),(.99,.52),(1.19,.72),(1.40,.71),(1.56,.54),(1.73,.19)],'Shell','Body',48)
 for z,r in [(1.57,1.02),(1.78,1.0),(2.93,.55),(3.10,.73),(3.34,.73)]:b.rivetband((0,0,z),(0,0,1),r,'Body')
 for s in [-1,1]:
  b.shield((s*.58,-.53,2.22),(s*.55,-.84,0),.57,1.32,'Ivory','Body',.10)
 for j in range(10):
  a=2*pi*j/10;b.rod((.65*cos(a),.65*sin(a),3.12),(.63*cos(a),.63*sin(a),3.45),.035,'Brass','Body');b.sphere((.63*cos(a),.63*sin(a),3.46),(.055,.055,.07),'Brass','Body',12,8)
 b.lamp((0,-.66,2.78),(0,-1,0),.43,'Core')
 for i,z in enumerate([1.37,1.08,.83]):
  bn=b.bone('Orbit%d'%i,(0,0,z),(0,0,z+.45));b.spins.append(bn);b.ring((0,0,z),(0,0,1),.87-i*.21,.055,'Brass',bn);b.ring((0,0,z+.07),(0,0,1),.84-i*.21,.024,'Glow',bn)
 b.rod((0,0,1.55),(0,0,.49),.17,'Brass','Body');b.crystal((0,0,.65),(0,0,.24),.17,'Glow','Body')
 b.ring((0,0,3.83),(0,0,1),.69,.048,'Brass','Crown')
 b.ring((0,0,3.98),(0,1,0),.36,.046,'Brass','Crown')
 b.crystal((0,0,3.70),(0,0,4.31),.12,'GlowSoft','Crown')
 for k,(a,c,d) in enumerate([((-.58,0,2.53),(-1.43,-.10,3.14),(-2.01,-.21,3.65)),((.58,0,2.53),(1.39,-.06,2.90),(2.03,-.20,3.29)),((0,-.31,1.69),(.60,-.77,1.48),(1.76,-.95,1.46))]):
  tip=b.arm(k,[a,c,d],.20,'Ivory','none');col=['Red','Green','Amber'][k];b.mat(col,[(.80,.025,.02),(.04,.77,.13),(1,.57,.035)][k],.32,.08,[(1,.03,.02),(.02,1,.12),(1,.55,.02)][k],2.7)
  p=V(d);b.plate(p+V((0,-.16,.22)),(0,-1,0),[(-.52,-.17),(.24,-.17),(.55,0),(.24,.17),(-.52,.17)],.17,'Brass',tip)
  b.plate(p+V((0,-.26,.22)),(0,-1,0),[(-.46,-.105),(.22,-.105),(.42,0),(.22,.105),(-.46,.105)],.04,col,tip);b.lamp(p+V((0,-.25,.56)),(0,-1,0),.15,tip,col)
 return b
def regulator():
 b=Boss(8,1.14);b.setup();b.colors((.046,.035,.057),(1,.012,.042),(.14,.11,.15));b.bone('Body',(0,0,2.15),(0,0,3.1),'Root');b.bone('Head',(0,0,3.32),(0,0,4.42))
 b.sphere((0,0,2.75),(.79,.49,1.04),'Iron','Body',28,18)
 b.plate((0,-.31,2.68),(0,-1,0),[(-.67,.62),(-1.00,.24),(-.72,-.37),(0,-1.06),(.72,-.37),(1.00,.24),(.67,.62)],.44,'Shell','Body')
 b.plate((0,-.67,2.77),(0,-1,0),[(.67*cos(i*pi/3),.67*sin(i*pi/3)) for i in range(6)],.17,'Brass','Body')
 b.bone('Reactor',(0,-.75,2.77),(0,-.75,3.15));b.spins.append('Reactor')
 b.plate((0,-.79,2.77),(0,-1,0),[(.55*cos(i*pi/3),.55*sin(i*pi/3)) for i in range(6)],.12,'Glow','Reactor')
 b.plate((0,-.86,2.77),(0,-1,0),[(.41*cos(i*pi/3),.41*sin(i*pi/3)) for i in range(6)],.10,'Shell','Reactor')
 b.crystal((0,-.93,2.55),(0,-.95,3.02),.22,'Glow','Reactor')
 for s in [-1,1]:
  b.plate((s*.70,0,3.33),(0,-1,0),[(-.37,-.24),(-.37,.25),(s*.89,.21),(s*.82,-.04),(s*.18,-.34)],.47,'Shell','Body')
  b.curve([(s*.39,-.34,3.45),(s*.82,-.35,3.54),(s*1.41,-.30,3.52)],.035,'Glow','Body')
  b.plate((s*.16,-.05,3.95),(0,-1,0),[(-.18,-.49),(-.22,.05),(0,.57),(.14,.02),(.17,-.49)],.38,'Shell','Head')
 b.crystal((0,-.26,3.61),(0,-.28,4.20),.13,'Glow','Head')
 for k,(x,y) in enumerate([(-1.30,.42),(1.30,.42),(0,-.96)]):
  d=V((x,y,0));b.leg(k,[d*.34+V((0,0,1.87)),d*.83+V((0,0,1.18)),d*1.42+V((0,0,.24)),d*1.50+V((0,0,.08))],r=.24)
  b.crystal(d*1.42+V((0,0,.45)),d*1.58+V((0,0,.04)),.17,'Shell','Leg%d_Foot'%k)
 for s in [-1,1]:
  k=0 if s<0 else 1;d=(s*2.00,-.05,2.77);tip=b.arm(k,[(s*.63,0,2.95),(s*1.30,.05,2.59),d],.23,'Shell','none')
  bn=b.bone('Module%d'%k,d,(d[0],d[1],d[2]+.45),tip);b.spins.append(bn);b.extras.append(bn)
  b.ring(d,(0,1,0),.78,.13,'Iron',bn);b.ring((d[0],d[1]-.11,d[2]),(0,1,0),.79,.047,'Copper',bn)
  for j in range(7):
   a=2*pi*j/7;pp=V(d)+V((.78*cos(a),0,.78*sin(a)));b.shield(pp,(0,-1,0),.37,.48,'Shell',bn,.18);b.crystal(pp+V((0,-.14,-.12)),pp+V((0,-.14,.13)),.043,'Glow',bn)
  if k==0:b.lamp(d,(0,-1,0),.30,bn)
  else:
   b.sphere(d,(.28,.28,.28),'Glow',bn)
   for n in [(0,1,0),(1,.45,0),(.5,0,1)]:b.ring(d,n,.46,.045,'Brass',bn)
 return b
def dragon():
 b=Boss(9,1.16);b.setup();b.colors((.43,.45,.69),(.31,.67,1),(.68,.65,.85));b.mat('Membrane',(.50,.40,.73),.32,.13,emit=(.28,.18,.57),strength=.38);b.mat('Pale',(.75,.72,.84),.48,.09,tex='scales')
 b.bone('Body',(0,0,1.94),(0,0,2.65),'Root');b.bone('Neck',(0,-.76,2.2),(0,-1.13,3.20));b.bone('Head',(0,-1.13,3.2),(0,-1.73,3.59),'Neck');b.bone('Jaw',(0,-1.38,3.31),(0,-1.91,3.20),'Head')
 b.sphere((0,.24,2.02),(.72,1.30,.80),'Shell','Body',36,24);b.sphere((0,-.45,1.93),(.58,.68,.61),'Pale','Body',30,20)
 b.tube([(0,-.62,2.13),(0,-.91,2.55),(0,-1.08,2.95),(0,-1.12,3.35)],[.47,.40,.31,.25],'Shell','Neck',28)
 for j in range(6):b.shield((0,-.96-j*.04,2.21+j*.17),(0,-1,0),.65-j*.065,.43,'Pale','Neck',.085)
 b.sphere((0,-1.36,3.43),(.36,.57,.32),'Shell','Head',32,20);b.sphere((0,-1.78,3.36),(.26,.39,.19),'Pale','Head',30,18);b.sphere((0,-1.68,3.23),(.25,.39,.12),'Pale','Jaw',26,16)
 for s in [-1,1]:
  b.sphere((s*.29,-1.56,3.52),(.105,.092,.057),'Iron','Head',18,12,(s*.75,-.6,0))
  b.sphere((s*.34,-1.60,3.54),(.088,.063,.036),'Glow','Head',18,12,(s*.75,-.6,0))
  for j in range(3):
   a=(s*(.22+j*.07),-1.10+j*.11,3.63-j*.025);b.curve([a,(s*(.46+j*.08),-.79+j*.12,3.94),(s*(.68+j*.14),-.41+j*.15,4.11-j*.06)],.09,'Ivory','Head',.013)
  for j,y in enumerate([-.63,.84]):
   k=j+(0 if s<0 else 2);b.leg(k,[(s*.49,y,2.03),(s*.78,y+(0.27 if j else -.15),1.10),(s*.90,y,.27),(s*.89,y-.25,.12)],'dragon','Shell',.32 if not j else .38)
   b.shield((s*.65,y-.15,1.70),(s*.82,-.4,0),.52,.72,'Brass','Leg%d_Upper'%k,.11)
  b.wing('Wing'+str(s),(s*.49,-.40,2.52),(s*1.74,-.08,3.78),(s*3.54,.12,3.03),[(s*1.05,1.02,1.83),(s*2.83,1.47,1.53)],'Membrane',r=.17)
  b.curve([(s*1.74,-.08,3.78),(s*2.26,.38,2.72),(s*2.72,1.07,1.92)],.045,'Brass','Wing'+str(s)+'_Outer',.014)
 for j in range(7):
  y=-.55+j*.33;b.crystal((0,y,2.67),(0,y+.19,3.13-abs(y)*.12),.20,'GlowSoft','Body')
  for s in [-1,1]:
   for k in range(3):
    p=(s*(.48+.09*k),y,2.20+.12*k);b.shield(p,(s,0,.35),.25,.35,'Accent' if (j+k)%2 else 'Shell','Body',.075)
 for row in range(9):
  y=-.87+row*.235;rad=.62*(max(.28,1-((y-.24)/1.50)**2)**.55)
  for j in range(12):
   t=2*pi*(j+.5*(row%2))/12;x=rad*cos(t);z=2.07+rad*sin(t)*1.10
   b.leaf((x,y,z),(cos(t),0,sin(t)),.22,.31,'Accent' if (row+j)%3 else 'Shell','Body',.045)
 for row in range(7):
  z=2.38+row*.13;cy=-.78-row*.051;rad=.36-row*.018
  for j in range(10):
   t=j*2*pi/10
   if sin(t)<-.5:continue
   b.leaf((rad*cos(t),cy+rad*sin(t),z),(cos(t),sin(t),.12),.20,.26,'Accent','Neck',.035)
 for s in [-1,1]:
  b.shield((s*.26,-1.55,3.52),(s*.7,-.6,.2),.27,.41,'Shell','Head',.09)
  for j in range(3):
   a=V((s*(.20+j*.06),-1.10+j*.10,3.52-j*.07));b.crystal(a,a+V((s*.22,.25,.13)),.10,'GlowSoft','Head')
  for j in range(4):
   p=V((s*.20,-1.66+j*.085,3.25));b.crystal(p,p+V((0,0,-.10)),.034,'Ivory','Head')
 end=b.tail([(0,1.27,2.00),(0,1.92,1.86),(.16,2.55,1.61),(.57,3.01,1.27),(1.15,3.16,1.03),(1.76,2.90,.89),(2.15,2.40,.92)],.49,True)
 for j in range(4):b.curve([(2.12,2.43,.94),(2.52+j*.075,2.16,.97+j*.09),(2.83+j*.11,1.90,.82+j*.11)],.095,'GlowSoft',end,.006)
 return b
def maestro():
 b=Boss(10,1.45);b.setup();b.colors((.08,.045,.15),(.66,.22,1),(.33,.19,.47));b.mat('WhiteArmor',(.79,.74,.72),.34,.33,tex='scales');b.mat('Crack',(.95,.025,.09),.29,.10,emit=(1,.015,.045),strength=3.0);b.flying=True
 b.bone('Body',(0,0,2.65),(0,0,3.42),'Root');b.bone('Reactor',(0,0,3.05),(0,0,3.82));b.spins.append('Reactor')
 b.sphere((0,0,3.10),(.97,.97,.97),'GlowSoft','Reactor',40,26)
 # faceted non-uniform armor fragments reveal radiant core through gaps
 for row,theta in enumerate([.36,.83,1.31,1.79,2.25,2.72]):
  count=5 if row in [0,5] else 9
  for i in range(count):
   a=2*pi*(i+.5*(row%2))/count;n=V((sin(theta)*cos(a),sin(theta)*sin(a),cos(theta)));p=V((0,0,3.1))+n*.995
   b.shield(p,n,.47 if count>5 else .38,.49,'Shell' if (row+i)%3==0 else 'Accent','Reactor',.105)
 for i,n in enumerate([(0,0,1),(.58,.35,.74),(-.54,.66,.48)]):
  bn=b.bone('Gyro%d'%i,(0,0,3.10),(0,0,3.68));b.spins.append(bn)
  b.ring((0,0,3.10),n,1.30+i*.18,.105,'Brass',bn,56,10);b.ring((0,0,3.10),n,1.30+i*.18,.051,'Glow',bn,56,8)
  u,v,w=C.basis(n)
  for j in range(15):
   a=2*pi*j/15;p=V((0,0,3.1))+(u*cos(a)+v*sin(a))*(1.30+i*.18);b.box(p,(.14,.15,.13),'WhiteArmor',bn,w)
 b.lamp((0,-1.03,3.12),(0,-1,0),.34,'Reactor')
 b.rod((0,0,1.78),(0,0,4.52),.14,'Brass','Body')
 for z in [1.73,4.42]:b.ring((0,0,z),(0,0,1),.57,.076,'Brass','Body');b.ring((0,0,z+.08),(0,0,1),.52,.043,'Glow','Body')
 b.crystal((0,0,4.40),(0,0,5.08),.13,'WhiteArmor','Body')
 # Five radially swept mechanical arms; each with a crescent conductor.
 for k in range(5):
  a=2*pi*k/5+pi/2;u=V((cos(a),0,sin(a)));v=V((-sin(a),0,cos(a)));center=V((0,0,3.1));p=center+u*1.20;c=center+u*1.85+v*.39;d=center+u*2.39+v*.55
  tip=b.arm(k,[p,c,d],.24,'WhiteArmor','none')
  pts=[d-v*.56-u*.24,d-v*.36+u*.36,d+v*.17+u*.45,d+v*.66+u*.22,d+v*.86-u*.20]
  b.curve(pts,.24,'Shell',tip,.065,24);b.curve([q+V((0,-.10,0)) for q in pts],.115,'WhiteArmor',tip,.022,24);b.curve([q+V((0,-.225,0)) for q in pts],.043,'Crack',tip,.009,24)
  for j,q in enumerate(pts[1:4]):
   b.leaf(q+V((0,-.21,0)),(0,-1,0),.34,.40,'WhiteArmor',tip,.10);b.bolt(q+V((0,-.29,0)),(0,-1,0),.045,tip)
  b.lamp(d+V((0,-.13,0)),(0,-1,0),.19,tip)
 # Three long landing anchors, not ordinary humanoid legs.
 for k,(x,y) in enumerate([(-1.0,.33),(1.0,.33),(0,-.63)]):
  p=V((x,y,0));b.leg(k,[p*.62+V((0,0,1.93)),p*1.17+V((0,0,1.18)),p*1.36+V((0,0,.38)),p*1.48+V((0,0,.13))],r=.29,armor='WhiteArmor')
  b.crystal(p*1.36+V((0,-.12,.62)),p*1.48+V((0,-.12,-.18)),.20,'Glow','Leg%d_Foot'%k)
 return b
T=C.T
SPECIAL={
 1:('Clamp_Slam','Rail_Grasp','Maintenance_Reset'),2:('Antler_Warn','Protective_Stomp','Calm_Down'),3:('Quartz_Crush','Twin_Claw_Sweep','Resonance_Overload'),4:('Furnace_Stomp','Shield_Sweep','Cooling_Vent'),5:('Tidal_Sweep','Tail_Whip','Beacon_Sync'),6:('Horn_Thrust','Ice_Stomp','Deploy_Bridge'),7:('Signal_Barrage','Rotor_Sweep','Route_Override'),8:('Module_Strike','Reactor_Surge','Desynchronize'),9:('Wing_Gust','Spectral_Breath','Mist_Awakening'),10:('Crown_Sweep','Reactor_Wave','Renaissance_Phase')}
def animations(b,r):
 names=set(x[0] for x in b.bones);prefix='B%02d_'%b.num
 clips=[]
 def add(name,keys):
  keys=[(f,{k:v for k,v in d.items() if k in names}) for f,d in keys]
  clips.append(C.clip(r,prefix+name,keys))
 def move(t,fast=False):
  a=sin(t); c=cos(t);amp=32 if fast else 17
  d={'Root':T(loc=(0,0,(.14 if b.flying else .048)*sin(2*t) if b.flying else abs(sin(t))*(.12 if fast else .045))), 'Body':T(((-6 if fast else -1),3*a,2*c)),'Head':T((3*c,2*a,3*a)),'Neck':T((2*c,2*a,3*a))}
  for i,(h,j,f) in enumerate(b.limbs):
   # alternating phases through actual upper, lower and distal appendage bones
   w=sin(t+i*pi+(i//2)*.6);v=cos(t+i*pi+(i//2)*.6)
   d[h]=T((w*amp,0,2*v));d[j]=T((-max(0,w)*amp*.75,0,0));d[f]=T((max(0,w)*amp*.45,0,0))
  for i,(h,j,q) in enumerate(b.arms):
   w=sin(t+i*pi*.7);d[h]=T((5*w,4*w,5*w));d[j]=T((7*w,0,3*w));d[q]=T((0,3*w,4*w))
  for i,(h,j) in enumerate(b.wings):
   s=-1 if i==0 else 1;d[h]=T((3*c,s*a*(29 if fast else 17),0));d[j]=T((0,s*sin(t-.7)*12,0))
  for i,n in enumerate(b.tails):d[n]=T((3*sin(t-i*.6),2*c,(18 if fast else 10)*sin(t-i*.58)))
  for i,n in enumerate(b.spins):d[n]=T((0,0,(1 if i%2 else -1)*t*180/pi))
  return d
 def stance(power,side=1,guard=False):
  d={'Root':T(loc=(0,0, power*(.18 if b.flying else -.14))), 'Body':T((-power*7,side*power*3,side*9*power)), 'Head':T((power*9,0,-side*power*12)), 'Neck':T((power*7,0,side*power*11))}
  for i,(h,j,f) in enumerate(b.limbs):
   d[h]=T((power*(10 if i%2==0 else -7),0,power*side*3));d[j]=T((-power*14,0,0));d[f]=T((power*5,0,0))
  for i,(h,j,q) in enumerate(b.arms):
   s=1 if i%2==0 else -1;d[h]=T((power*(-28 if guard else 24),s*power*10,side*s*power*22));d[j]=T((power*(-38 if guard else -20),0,s*side*power*19));d[q]=T((power*10,0,side*s*power*8))
  for n in names:
   if '_Claw_' in n:d[n]=T((0,0,(-1 if n.endswith('L') else 1)*power*(20 if guard else -24)))
  for i,(h,j) in enumerate(b.wings):
   s=-1 if i==0 else 1;d[h]=T((0,s*power*(40 if guard else -35),0));d[j]=T((0,s*power*20,0))
  for i,n in enumerate(b.tails):d[n]=T((power*-7,0,side*power*(18 if i%2==0 else 9)))
  for i,n in enumerate(b.extras):d[n]=T((power*20,side*power*22,side*power*14))
  d['Jaw']=T((power*25,0,0))
  for i,n in enumerate(b.spins):d[n]=T((power*22,0,power*90*(1 if i%2==0 else -1)))
  return d
 def idle(t):
  d={'Root':T(loc=(0,0,(.12 if b.flying else .012)*sin(t))), 'Body':T((sin(t)*1.5,cos(t)*1.4,0)), 'Head':T((2*cos(t),0,5*sin(t))),'Neck':T((1.5*cos(t),0,3*sin(t))),'Jaw':T((2*max(0,sin(t)),0,0))}
  for i,(h,j,q) in enumerate(b.arms):d[h]=T((3*sin(t+i),0,4*cos(t+i)));d[j]=T((3*cos(t+i),0,0))
  for i,(h,j) in enumerate(b.wings):s=1 if i else -1;d[h]=T((0,s*sin(t)*9,0));d[j]=T((0,s*sin(t-.5)*5,0))
  for i,n in enumerate(b.tails):d[n]=T((2*sin(t-i*.6),0,4*sin(t-i*.7)))
  for i,n in enumerate(b.spins):d[n]=T((0,0,(1 if i%2==0 else -1)*180*t/pi))
  for n in names:
   if n.startswith('Ear'):d[n]=T((0,0,3*cos(t+1)))
  return d
 add('Idle',[(i*18,idle(i*pi/2)) for i in range(5)])
 add('Alert',[(0,{}),(12,stance(.42,1,True)),(32,stance(.63,-1,True)),(52,{})])
 add('Swim' if b.num==5 else 'Hover' if b.flying else 'Walk',[(i*10,move(i*pi/2)) for i in range(5)])
 add('Flight_Fast' if b.flying else 'Charge',[(i*6,move(i*pi/2,True)) for i in range(5)])
 add('Turn_Left',[(0,{}),(14,move(.7)|{'Root':T((0,0,-22))}),(32,move(2.2)|{'Root':T((0,0,-50))})])
 add('Turn_Right',[(0,{}),(14,move(.7)|{'Root':T((0,0,22))}),(32,move(2.2)|{'Root':T((0,0,50))})])
 # Individually named, anatomically specialized moves. No damage logic is baked into the assets.
 n1,n2,n3=SPECIAL[b.num]
 wind=stance(.74,-1);strike=stance(1.0,1)
 if b.num==1: strike|={'Arm0_Upper':T((58,0,-12)),'Arm1_Upper':T((58,0,12))}
 if b.num==2: strike|={'Neck':T((37,0,0)),'Head':T((35,0,0)),'Root':T(loc=(0,0,.18))}
 if b.num==3: strike|={'Arm0_Tip':T((0,18,40)),'Arm1_Tip':T((0,-18,-40))}
 if b.num==4: strike|={'Root':T(loc=(0,0,.32)),'Body':T((23,0,4))}
 if b.num==5: strike|={'Body':T((0,28,21)),'Root':T(loc=(0,0,.40))}
 if b.num==6: strike|={'Neck':T((40,0,0)),'Head':T((17,0,0))}
 if b.num==7: strike|={'Arm0_Fore':T((0,8,-40)),'Arm1_Fore':T((0,-8,40)),'Arm2_Fore':T((30,0,0))}
 if b.num==8: strike|={'Module0':T((30,0,115)),'Module1':T((-30,0,-115))}
 if b.num==9: strike|={'Wing-1_Upper':T((0,66,0)),'Wing1_Upper':T((0,-66,0))}
 if b.num==10:
  for i,(h,j,q) in enumerate(b.arms):strike[h]=T((35,(-1)**i*32,(-1)**i*30));strike[j]=T((-44,0,22*(-1)**i))
 add(n1,[(0,{}),(13,wind),(25,strike),(36,stance(.47,1)),(56,{})])
 special=stance(.85,-1)
 if b.num==5:
  for i,n in enumerate(b.tails):special[n]=T((0,0,-40*sin(i*.80+1)))
 if b.num==9:special|={'Jaw':T((42,0,0)),'Neck':T((-17,0,0)),'Head':T((18,0,0))}
 if b.num==4:special|={'Arm1_Upper':T((0,3,-45)),'Arm1_Fore':T((0,0,-35))}
 if b.num==10:
  for i,n in enumerate(b.spins):special[n]=T((25,40,120*(-1)**i))
 add(n2,[(0,{}),(10,stance(.75,1,True)),(23,special),(37,stance(.60,1)),(56,{})])
 add('Guard',[(0,{}),(12,stance(.92,1,True)),(43,stance(.88,-1,True)),(56,{})])
 add('Hit_Reaction',[(0,{}),(6,stance(.48,-1)|{'Body':T((-13,7,-9)),'Root':T(loc=(0,.10,.045))}),(22,{})])
 add('Stagger',[(0,{}),(10,stance(.72,-1)|{'Body':T((-19,10,-10))}),(23,stance(.58,1)|{'Body':T((16,-9,12))}),(46,{})])
 sp=stance(.85,1,True)
 if b.num==6:
  for x in b.extras:
   if x.startswith('Bridge'):sp[x]=T((0,0,-47 if x.endswith('-1') else 47))
 if b.num==4:sp['Chimney']=T((0,0,20),scale=(1.03,1.10,1.03))
 if b.num==2:sp|={'Head':T((13,0,0)),'Neck':T((16,0,0))}
 add(n3,[(0,{}),(20,sp),(35,stance(.60,-1,True)),(52,sp),(75,{})])
 down=stance(.66,-1,True)|{'Root':T(loc=(0,0,-(.78 if b.flying else .18))),'Body':T((23,0,8)),'Head':T((24,0,0)),'Neck':T((20,0,0))}
 if b.num==2:down|={'Body':T((10,0,0)),'Head':T((15,0,0))}
 add('Pacified' if b.num==2 else 'Defeat',[(0,{}),(20,stance(.85,-1)),(38,down),(70,down)])
 add('Recover',[(0,down),(20,stance(.30,1)),(42,{})])
 return clips

def export(b):
 # Explicit socket bones for Godot effects and gameplay.
 b.bone('Socket_Impact',(0,-.8,2.1),(0,-1.2,2.1))
 b.bone('Socket_Aura',(0,0,2.65),(0,0,3.0))
 bone_names=set(x[0] for x in b.bones)
 used={n for w in b.weights for n in ([w] if isinstance(w,str) else [x[0] for x in w])};assert used<=bone_names,used-bone_names
 r,ob=b.finish();clips=animations(b,r)
 scene=bpy.context.scene;scene.render.fps=30;scene.frame_start=0;scene.frame_end=100
 for tr in r.animation_data.nla_tracks:tr.mute=False
 r.animation_data.action=None;bpy.ops.object.select_all(action='DESELECT');r.select_set(True);ob.select_set(True);bpy.context.view_layer.objects.active=r
 fn='WAGORA-Boss-%02d-%s-animated.glb'%(b.num,b.name);p=os.path.join(OUT,fn)
 bpy.ops.export_scene.gltf(filepath=p,export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_frame_step=1,export_skins=True,export_optimize_animation_size=True,export_optimize_animation_keep_anim_armature=False,export_yup=True)
 print('BOSS_EXPORT',b.num,fn,os.path.getsize(p),len(r.data.bones),len(clips),len(ob.data.vertices),len(ob.data.polygons),flush=True)
 for tr in r.animation_data.nla_tracks:tr.mute=True
 scene.frame_set(0)
 for pb in r.pose.bones:pb.location=(0,0,0);pb.rotation_quaternion=(1,0,0,0);pb.scale=(1,1,1)
 bpy.context.view_layer.update()
 if os.environ.get('WAGORA_BOSS_RENDER','1')=='1':
  scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=False;scene.render.resolution_x=720;scene.render.resolution_y=720;scene.render.resolution_percentage=100;scene.world.color=(.075,.075,.075);scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast';scene.view_settings.exposure=-.50
  vs=[V(v) for v in b.v];lo=V(tuple(min(p[i] for p in vs) for i in range(3)));hi=V(tuple(max(p[i] for p in vs) for i in range(3)));center=(lo+hi)*.5;dim=max(hi-lo);target=center+V((0,0,.02*dim))
  bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,lo.z-.035));floor=bpy.context.object;floor.data.materials.append(C.mat('Studio Ground',(.045,.060,.077),.85))
  bpy.ops.object.camera_add(location=target+V((.93,-1.66,.52))*dim);cam=bpy.context.object;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=dim*1.23;scene.camera=cam
  for offset,pow,col,siz in [((-.95,-1.0,1.4),600,(1,.82,.63),.75),((1.0,-.45,.65),390,(.63,.78,1),.70),((.1,1.0,1.4),750,(.63,.71,1),.62)]:
   bpy.ops.object.light_add(type='AREA',location=target+V(offset)*dim);l=bpy.context.object;l.data.energy=pow*dim*dim*.12;l.data.size=siz*dim;l.data.color=col;l.rotation_euler=(target-l.location).to_track_quat('-Z','Y').to_euler()
  preview=os.path.join(OUT,fn.replace('-animated.glb','-preview.png'));scene.render.filepath=preview;bpy.ops.render.render(write_still=True)
 return p
BUILD=[guard,deer,crusher,furnace,leviathan,summit,azure,regulator,dragon,maestro]
if __name__=='__main__':
 args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [str(i) for i in range(1,11)]
 for a in args:
  n=int(a);random.seed(100+n);export(BUILD[n-1]())
