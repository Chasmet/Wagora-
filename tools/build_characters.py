import bpy, math, random, os, sys
import numpy as np
from mathutils import Vector, Matrix, Quaternion, Euler
from math import sin, cos, pi, sqrt
random.seed(46)
OUT=os.environ.get('WAGORA_OUTPUT_DIR',os.path.join(os.getcwd(),'exports')); os.makedirs(OUT,exist_ok=True)
# Authoring coordinates in stylized units, exported as actual metres.
S=.165
PARTS=[]; RIG=None; MAT={}; TEX={}
def V(p): return Vector(p)
def scl(p): return V(p)*S
def reset():
    global PARTS,RIG,MAT,TEX
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    PARTS=[];RIG=None;MAT={};TEX={}
def mat(name,c,rough=.53,metal=0,emit=None,strength=0,alpha=1):
    m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*c,alpha)
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,alpha);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
    if emit: p.inputs['Emission Color'].default_value=(*emit,1);p.inputs['Emission Strength'].default_value=strength
    MAT[name]=m
    if any(w in name for w in ['Fur ','Face soft','Belly caramel']):texture_detail(m,'fur')
    elif name.startswith('Jade plate') or name.startswith('Copper scale'):texture_detail(m,'scales')
    elif name.startswith('Scarf') or name.startswith('Thread'):texture_detail(m,'fabric')
    elif "Leather" in name or "leather" in name:texture_detail(m,'leather')
    return m
def make_normal(kind):
    if kind in TEX:return TEX[kind]
    N=256; rng=np.random.default_rng({'fur':24,'scales':41,'fabric':72,'leather':21}[kind]); yy,xx=np.mgrid[0:N,0:N].astype(float)/N
    noise=rng.random((N,N)); n=(noise+np.roll(noise,1,0)+np.roll(noise,-1,0)+np.roll(noise,1,1)+np.roll(noise,-1,1))/5
    if kind=='fur':h=.20*np.sin(2*pi*(63*xx+1.6*np.sin(2*pi*yy*5)))+.09*np.sin(2*pi*(37*xx+yy*8))+.10*n;strength=.35
    elif kind=='fabric':h=.19*np.sin(2*pi*37*xx)*np.sin(2*pi*39*yy)+.09*n;strength=.43
    elif kind=='leather':h=.23*n+.07*np.sin(2*pi*(21*xx+13*yy))+.04*np.sin(2*pi*(11*xx-19*yy));strength=.60
    else:h=.13*n+.04*np.sin(2*pi*(22*xx+15*yy))+.04*np.sin(2*pi*(9*xx-14*yy));strength=.52
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*strength;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*strength
    nz=np.sqrt(1+dx*dx+dy*dy);rgba=np.stack((.5-dx/nz*.5,.5-dy/nz*.5,.5+.5/nz,np.ones_like(h)),axis=-1).astype('float32')
    im=bpy.data.images.new('WAGORA_'+kind+'_normal',width=N,height=N,alpha=False); im.colorspace_settings.name='Non-Color';im.pixels.foreach_set(rgba.ravel());im.pack();TEX[kind]=im;return im

def texture_detail(m,kind):
    nodes=m.node_tree.nodes;links=m.node_tree.links;tex=nodes.new('ShaderNodeTexImage');tex.image=make_normal(kind);tex.extension='REPEAT';nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.60 if kind=='scales' else .75;links.new(tex.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],nodes.get('Principled BSDF').inputs['Normal']);return m

def setmat(obj,m): obj.data.materials.append(m)
def smooth(o):
    for p in o.data.polygons:p.use_smooth=True
    return o
def rig_make(name,bones):
    global RIG
    a=bpy.data.armatures.new(name+'Skeleton');r=bpy.data.objects.new(name+'_Rig',a);bpy.context.collection.objects.link(r);bpy.context.view_layer.objects.active=r;r.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
    for b,h,t,p in bones:
        eb=a.edit_bones.new(b);eb.head=scl(h);eb.tail=scl(t)
        if p:eb.parent=a.edit_bones[p];eb.use_connect=False
    bpy.ops.object.mode_set(mode='OBJECT');r.show_in_front=True;RIG=r;return r
def weight(obj,bone):
    vg=obj.vertex_groups.new(name=bone);vg.add(list(range(len(obj.data.vertices))),1.0,'REPLACE');PARTS.append(obj);return obj
def bindmesh(name,verts,faces,mats,bone,indices=None,shade=True):
    mesh=bpy.data.meshes.new(name);mesh.from_pydata([tuple(scl(v)) for v in verts],[],faces);mesh.update();uv=mesh.uv_layers.new(name='UVMap')
    for pp in mesh.polygons:
        nn=pp.normal;ax=max(range(3),key=lambda d:abs(nn[d]));ax1=(ax+1)%3;ax2=(ax+2)%3
        for li in pp.loop_indices:
            co=mesh.vertices[mesh.loops[li].vertex_index].co/S;uv.data[li].uv=(co[ax1]*1.3,co[ax2]*1.3)
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob)
    for m in mats:mesh.materials.append(m)
    if indices:
        for p,i in zip(mesh.polygons,indices):p.material_index=i
    if shade:smooth(ob)
    return weight(ob,bone)
def apply_transform(obj):
    bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def basis(n,up=(0,0,1)):
    n=V(n).normalized();v=V(up)-n*V(up).dot(n)
    if v.length<1e-5:v=V((0,1,0))-n*V((0,1,0)).dot(n)
    v.normalize();u=v.cross(n).normalized();return u,v,n
def orb(name,p,r,m,bone,rot=None,segments=28,rings=18):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=rings,radius=1,location=scl(p));o=bpy.context.object;o.name=name;o.scale=tuple(scl(r));
    if rot is not None:o.rotation_mode='QUATERNION';o.rotation_quaternion=rot
    setmat(o,m);smooth(o);apply_transform(o);return weight(o,bone)
def eyeorb(name,p,r,m,bone,n):
    x,y,z=basis(n);q=Matrix((x,y,z)).transposed().to_quaternion();return orb(name,p,r,m,bone,q,12 if max(r)<.065 else 30,8 if max(r)<.065 else 22)
def capsule(name,a,b,r1,r2,m,bone,seg=24):
    a,b=V(a),V(b);d=b-a;axis=d.normalized();u,v,n=basis(axis);vs=[];fs=[];N=12
    # tapered ellipsoid with round end caps
    for k in range(N+1):
        t=k/N;center=a+d*t;rr=(r1*(1-t)+r2*t)*sin(pi*t)**.47
        for i in range(seg):
            vtx=center+u*cos(2*pi*i/seg)*rr+v*sin(2*pi*i/seg)*rr;vs.append(vtx)
    for k in range(N):
        for j in range(seg):fs.append((k*seg+j,k*seg+(j+1)%seg,(k+1)*seg+(j+1)%seg,(k+1)*seg+j))
    return bindmesh(name,vs,fs,[m],bone)
def tube(name,points,radii,m,bone,sides=12):
    points=[V(p) for p in points];vs=[];fs=[]
    for j,p in enumerate(points):
        d=points[min(j+1,len(points)-1)]-points[max(0,j-1)];u,v,n=basis(d,(0,1,0));rr=radii[j]
        for i in range(sides):vs.append(p+rr*(cos(2*pi*i/sides)*u+sin(2*pi*i/sides)*v))
    for j in range(len(points)-1):
        for i in range(sides):fs.append((j*sides+i,j*sides+(i+1)%sides,(j+1)*sides+(i+1)%sides,(j+1)*sides+i))
    fs.extend([tuple(reversed(range(sides))),tuple((len(points)-1)*sides+i for i in range(sides))]);return bindmesh(name,vs,fs,[m],bone)
def bezpath(points,n=24):
    # Catmull-Rom interpolation for natural bends.
    P=[V(p) for p in points];out=[]
    for j in range(len(P)-1):
        a=P[max(0,j-1)];b=P[j];c=P[j+1];d=P[min(j+2,len(P)-1)]
        for k in range(max(4,n//(len(P)-1))):
            t=k/max(4,n//(len(P)-1));out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
    out.append(P[-1]);return out
def strand(name,points,rad,m,bone,final=None,sides=10):
    pp=bezpath(points);rr=[rad+( (final if final is not None else rad)-rad)*t/(len(pp)-1) for t in range(len(pp))];return tube(name,pp,rr,m,bone,sides)
def box(name,p,sz,m,bone,bevel=.08):
    bpy.ops.mesh.primitive_cube_add(size=1,location=scl(p));o=bpy.context.object;o.name=name;o.scale=tuple(scl(sz));setmat(o,m);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    mod=o.modifiers.new('Soft leather edge','BEVEL');mod.width=bevel*S;mod.segments=4;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name);smooth(o);apply_transform(o);return weight(o,bone)
def ring(name,p,n,R,r,m,bone,stretch=(1,1)):
    u,v,z=basis(n);vs=[];fs=[];A=40;B=12
    for i in range(A):
        t=2*pi*i/A;rad=u*cos(t)*stretch[0]+v*sin(t)*stretch[1];center=V(p)+R*rad
        for j in range(B):
            a=2*pi*j/B;vs.append(center+r*cos(a)*rad.normalized()+r*sin(a)*z)
    for i in range(A):
        for j in range(B):fs.append((i*B+j,((i+1)%A)*B+j,((i+1)%A)*B+(j+1)%B,i*B+(j+1)%B))
    return bindmesh(name,vs,fs,[m],bone)
def leafscale(name,p,n,width,length,shade,edge,bone,up=(0,0,1)):
    # Closed, convex, rounded leaf-shaped overlapping plate with distinct copper rim.
    u,v,n=basis(n,up);p=V(p);verts=[];faces=[];idx=[];U=6;T=7
    for layer in [0,1]:
        for i in range(T+1):
            t=i/T;w=width*.5*(max(.035,sin(pi*t))**.62)*(1+.20*(1-t));yy=length*(.55-t)
            for j in range(U+1):
                x=(j/U*2-1);zz=((.105*length)*(max(0,1-x*x)**.7)*sin(pi*t)+.018*length)+(0 if layer==0 else -.055*length)
                # raised central ridge and soft curling lip
                if layer==0:zz+=.017*length*(1-abs(x))*sin(pi*t)+.022*length*t*t
                verts.append(p+u*(x*w)+v*yy+n*zz)
    side=(T+1)*(U+1)
    for layer in range(2):
        for i in range(T):
            for j in range(U):
                a=layer*side+i*(U+1)+j;b=a+1;c=a+U+2;d=a+U+1;faces.append((a,b,c,d) if layer==0 else (d,c,b,a));idx.append(0 if layer==0 and 0<j<U-1 and i<T-1 else 1)
    perimeter=list(range(U+1))+[i*(U+1)+U for i in range(1,T+1)]+[T*(U+1)+j for j in range(U-1,-1,-1)]+[i*(U+1) for i in range(T-1,0,-1)]
    for i,a in enumerate(perimeter):b=perimeter[(i+1)%len(perimeter)];faces.append((a,a+side,b+side,b));idx.append(1)
    return bindmesh(name,verts,faces,[shade,edge],bone,idx)
def scale_coat(prefix,c,rad,rows,bone,green,edge,filterfun=None,w_mult=1.0):
    cx,cy,cz=c;rx,ry,rz=rad
    for row,(deg,count,ww,ll) in enumerate(rows):
        t=math.radians(deg)
        for j in range(count):
            a=2*pi*(j+(.5 if row%2 else 0))/count
            if filterfun and not filterfun(deg,a):continue
            direction=V((sin(t)*cos(a),sin(t)*sin(a),cos(t)));p=V(c)+V((rx*direction.x,ry*direction.y,rz*direction.z));n=V((direction.x/rx,direction.y/ry,direction.z/rz)).normalized()
            leafscale(f'{prefix}_{row}_{j}',p+n*.025,n,ww*w_mult,ll*w_mult,random.choice(green),edge,bone)
def ribbon(name,points,widths,mat,bone,normal=(0,-1,0),thick=.022):
    P=bezpath(points,26);vs=[];fs=[];W=9
    for i,p in enumerate(P):
        t=i/(len(P)-1);idx=min(len(widths)-2,int(t*(len(widths)-1)));f=t*(len(widths)-1)-idx;w=widths[idx]*(1-f)+widths[idx+1]*f;D=P[min(i+1,len(P)-1)]-P[max(i-1,0)];n=V(normal);side=D.normalized().cross(n).normalized();
        for j in range(W):
            a=2*j/(W-1)-1;vs.append(p+side*a*w*.5+n*(.045*sin(pi*a)*sin(pi*t)))
    for i in range(len(P)-1):
        for j in range(W-1):a=i*W+j;fs.append((a,a+1,a+W+1,a+W))
    o=bindmesh(name,vs,fs,[mat],bone);mod=o.modifiers.new('Thickness','SOLIDIFY');mod.thickness=thick*S;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name);return o
def join_skin(name):
    bpy.ops.object.select_all(action='DESELECT');
    for o in PARTS:o.select_set(True)
    bpy.context.view_layer.objects.active=PARTS[0];bpy.ops.object.join();o=bpy.context.object;o.name=name;
    mod=o.modifiers.new('Rig deformation','ARMATURE');mod.object=RIG;o.parent=RIG
    # Apply material slot deduplication through mesh indices before export.
    mats=list(o.data.materials);unique=[];lookup={};mapping={}
    for i,m in enumerate(mats):
        k=m.name if m else None
        if k not in lookup:lookup[k]=len(unique);unique.append(m)
        mapping[i]=lookup[k]
    ids=[mapping[p.material_index] for p in o.data.polygons];o.data.materials.clear()
    for m in unique:o.data.materials.append(m)
    for p,i in zip(o.data.polygons,ids):p.material_index=i
    return o

def kovi():
    global S
    S=.166;reset()
    bones=[('root',(0,0,0),(0,0,.25),None),('body',(0,.04,.86),(0,.04,1.52),'root'),('head',(0,-.015,2.0),(0,-.015,2.58),'body'),('eye.L',(-.39,-.64,2.72),(-.39,-.64,2.86),'head'),('eye.R',(.39,-.64,2.72),(.39,-.64,2.86),'head'),('ear.L',(-.76,-.06,2.65),(-.96,-.06,2.75),'head'),('ear.R',(.76,-.06,2.65),(.96,-.06,2.75),'head'),('jaw',(0,-.55,2.35),(0,-.8,2.21),'head'),('arm.L',(-.57,-.03,1.94),(-.84,-.12,1.53),'body'),('forearm.L',(-.84,-.12,1.53),(-.89,-.42,1.29),'arm.L'),('hand.L',(-.89,-.42,1.29),(-.88,-.54,1.1),'forearm.L'),('arm.R',(.57,-.03,1.94),(.84,-.12,1.53),'body'),('forearm.R',(.84,-.12,1.53),(.89,-.42,1.29),'arm.R'),('hand.R',(.89,-.42,1.29),(.88,-.54,1.1),'forearm.R'),('leg.L',(-.33,.04,.9),(-.36,-.03,.47),'body'),('foot.L',(-.36,-.03,.47),(-.36,-.36,.18),'leg.L'),('leg.R',(.33,.04,.9),(.36,-.03,.47),'body'),('foot.R',(.36,-.03,.47),(.36,-.36,.18),'leg.R'),('tail.01',(0,.43,.85),(0,.88,.57),'body'),('tail.02',(0,.88,.57),(.49,.94,.33),'tail.01'),('tail.03',(.49,.94,.33),(1.02,.58,.25),'tail.02'),('tail.04',(1.02,.58,.25),(1.5,.04,.3),'tail.03'),('scarf.01',(-.51,.15,2.0),(-.91,.46,1.94),'body'),('scarf.02',(-.91,.46,1.94),(-1.43,.68,1.76),'scarf.01')]
    rig=rig_make('Kovi',bones)
    cream=mat('Fur warm ivory',(.76,.49,.28),.78);face=mat('Face soft biscuit',(.87,.64,.41),.76);belly=mat('Belly caramel cream',(.87,.69,.48),.82);shade=mat('Fur shaded tan',(.55,.32,.16),.78);pink=mat('Nose warm rose',(.34,.11,.08),.42);ear=mat('Ear inner peach',(.76,.35,.23),.68);dark=mat('Mouth',(.08,.013,.012),.56);lip=mat('Mouth lower lip',(.43,.11,.085),.58);tooth=mat('Teeth ivory',(.94,.83,.62),.45);amber=mat('Iris amber',(.65,.25,.035),.28,.05);rim=mat('Iris outer umber',(.17,.067,.012),.29);pupil=mat('Pupil deep obsidian',(.008,.003,.001),.17);glint=mat('Catchlight',(.97,.98,1),.18,emit=(.7,.8,1),strength=.12);sclera=mat('Eye ivory',(.88,.77,.57),.3);claw=mat('Claws ivory amber',(.76,.59,.36),.46)
    greens=[mat(f'Jade plate {i+1}',c,.47,.12) for i,c in enumerate([(.095,.29,.21),(.13,.35,.25),(.19,.40,.29),(.15,.31,.23),(.25,.42,.29),(.11,.25,.18)])];edge=mat('Copper scale edge',(.52,.265,.12),.47,.36);belt=mat('Satchel leather',(.20,.072,.025),.64);leather=mat('Leather warm edge',(.42,.18,.065),.62);stitch=mat('Thread warm',(.71,.46,.24),.83);brass=mat('Antique brass',(.62,.34,.085),.33,.75);scarf=mat('Scarf rust red',(.36,.055,.028),.9);scarf2=mat('Scarf folded red',(.47,.092,.043),.88);pendant=mat('Compass ivory',(.83,.73,.51),.52);needle=mat('Compass oxide',(.47,.09,.04),.38,.35)
    # body and face; soft forms intersect intentionally to create continuous silhouette.
    orb('Pear torso',(0,.065,1.40),(.67,.50,.77),cream,'body',segments=48,rings=32)
    orb('Cream breast',(0,-.29,1.42),(.53,.265,.68),belly,'body',segments=48,rings=32)
    orb('Hips',(0,.07,.87),(.58,.47,.33),shade,'body')
    orb('Head',(0,-.025,2.63),(.84,.72,.72),cream,'head',segments=56,rings=36)
    orb('Face mask',(0,-.385,2.58),(.72,.40,.55),face,'head',segments=48,rings=32)
    orb('Cheek.L',(-.36,-.56,2.47),(.35,.25,.28),face,'head',segments=40,rings=24);orb('Cheek.R',(.36,-.56,2.47),(.35,.25,.28),face,'head',segments=40,rings=24)
    orb('Snout',(0,-.726,2.43),(.36,.23,.22),face,'head',segments=40,rings=28)
    orb('Lower jaw',(0,-.59,2.28),(.36,.25,.17),belly,'jaw',segments=40,rings=24)
    orb('Nose',(0,-.937,2.48),(.135,.07,.085),pink,'head',segments=36,rings=24)
    for sign in [-1,1]:
        side='L' if sign<0 else 'R';n=V((sign*.37,-.92,.1)).normalized();center=V((sign*.395,-.625,2.73));eb='eye.'+side
        eyeorb('Eye ring '+side,center,(.25,.275,.047),shade,'head',n)
        eyeorb('Eye white '+side,center+n*.022,(.23,.252,.075),sclera,eb,n)
        eyeorb('Iris outer '+side,center+n*.074,(.202,.224,.036),rim,eb,n)
        eyeorb('Iris '+side,center+n*.095,(.18,.203,.028),amber,eb,n)
        eyeorb('Pupil '+side,center+n*.115,(.13,.151,.018),pupil,eb,n)
        u,v,_=basis(n);eyeorb('Eye catchlight '+side,center+n*.137-u*.05+v*.063,(.044,.05,.009),glint,eb,n);eyeorb('Eye glint small '+side,center+n*.137+u*.049-v*.060,(.018,.021,.009),glint,eb,n)
        # tapered brow and cheek whisker fur tufts (not huge ears)
        pp=[(sign*.20,-.644,2.97),(sign*.38,-.612,3.015),(sign*.54,-.54,2.97)];strand('Brow '+side,pp,.035,shade,'head',.017)
        ear_b='ear.'+side;orb('Little ear '+side,(sign*.764,-.06,2.68),(.18,.15,.19),cream,ear_b,segments=32,rings=20);orb('Inner ear '+side,(sign*.797,-.175,2.69),(.103,.047,.117),ear,ear_b)
        orb('Nostril '+side,(sign*.048,-.993,2.48),(.026,.012,.018),dark,'head',segments=20,rings=12)
    strand('Smile seam',[(-.245,-.85,2.36),(-.145,-.920,2.30),(0,-.942,2.285),(.145,-.92,2.30),(.245,-.85,2.36)],.026,dark,'jaw',.022,12)
    strand('Soft lower lip',[(-.13,-.916,2.27),(0,-.93,2.255),(.13,-.916,2.27)],.018,lip,'jaw',.014)
    # Armor cap and back: deliberately layered jade plates with copper edges.
    scale_coat('HeadArmor',(0,.025,2.63),(.84,.70,.70),[(17,5,.44,.49),(43,9,.48,.51),(65,12,.44,.50),(88,14,.43,.49),(110,13,.39,.45),(130,11,.34,.41)],'head',greens,edge,lambda d,a:d<=43 or sin(a)> (-.40 if d<75 else -.20))
    scale_coat('TorsoArmor',(0,.105,1.40),(.66,.49,.74),[(22,6,.37,.45),(43,9,.42,.47),(65,10,.43,.46),(88,11,.40,.47),(111,10,.37,.43),(135,7,.35,.41)],'body',greens,edge,lambda d,a:sin(a)>-.30)
    for sign in [-1,1]:
        side='L' if sign<0 else 'R';a='arm.'+side;f='forearm.'+side;h='hand.'+side;leg='leg.'+side;foot='foot.'+side
        # shoulders and hands defined with independently articulated overlapping anatomy.
        orb('Shoulder '+side,(sign*.59,-.035,1.81),(.27,.29,.36),cream,a)
        capsule('Upper arm '+side,(sign*.58,-.02,1.96),(sign*.856,-.16,1.45),.23,.21,cream,a)
        capsule('Forearm '+side,(sign*.83,-.14,1.55),(sign*.895,-.44,1.22),.235,.19,face,f)
        orb('Paw '+side,(sign*.895,-.47,1.20),(.205,.21,.23),face,h,segments=32,rings=24)
        for i in range(3):
            dx=(i-1)*.105;orb('Finger '+side+str(i),(sign*.895+dx,-.58,1.10),(.073,.10,.126),face,h,segments=24,rings=16)
            orb('Claw '+side+str(i),(sign*.895+dx,-.626,1.045),(.032,.052,.048),claw,h,segments=16,rings=12)
        # localized side/back shoulder scales on segmented bones
        for j in range(3):
            for k,ang in enumerate([-.15,.72,1.57,2.30]):
                aangle=ang if sign>0 else pi-ang;nn=V((cos(aangle),sin(aangle),.12)).normalized();c=V((sign*(.61+j*.075),-.05-j*.028,1.94-j*.18));p0=c+nn*.225;leafscale('ArmPlate '+side+str(j)+str(k),p0,nn,.24,.31,random.choice(greens),edge,a)
        orb('Thigh '+side,(sign*.34,.02,.71),(.28,.29,.41),cream,leg)
        orb('Foot '+side,(sign*.37,-.21,.235),(.28,.43,.235),face,foot,segments=40,rings=24)
        for i in range(3):
            orb('Toe '+side+str(i),(sign*.37+(i-1)*.15,-.52,.19),(.107,.15,.14),face,foot,segments=24,rings=16)
            orb('ToeClaw '+side+str(i),(sign*.37+(i-1)*.15,-.64,.15),(.046,.068,.052),claw,foot,segments=20,rings=12)
        for j in range(2):
            nn=V((sign*.8,.45,.35)).normalized();p0=V((sign*.34,.04,.85-j*.24))+nn*.255;leafscale('LegPlate '+side+str(j),p0,nn,.29,.35,random.choice(greens),edge,leg)
    # natural long tapering segmented armored tail; overlaps hide joints.
    tailpts=[(0,.41,.83),(0,.88,.57),(.49,.94,.33),(1.02,.58,.25),(1.50,.04,.30)];rads=[.31,.30,.23,.17]
    for j in range(4):
        a,b=V(tailpts[j]),V(tailpts[j+1]);D=(b-a).normalized();r=rads[j];q=Vector((0,0,1)).rotation_difference(D);bone='tail.%02d'%(j+1);orb('Tail segment '+str(j),a.lerp(b,.52),(r,r,(b-a).length*.65),cream,bone,q,32,20)
        u,v,_=basis(D,(0,0,1))
        for t in [.20,.60,.92]:
            for k in range(5):
                ang=2*pi*(k+.3*(j%2))/5;nn=(u*cos(ang)+v*sin(ang)).normalized();
                if nn.z<-.62:continue
                pp=a.lerp(b,t)+nn*(r*.87);leafscale(f'TailPlate{j}_{t}_{k}',pp,nn,r*1.12,r*1.55,random.choice(greens),edge,bone,up=-D)
    # Rust scarf with sculpted fabric grooves and two wind-responsive tails.
    ring('Scarf lower fold',(0,-.04,1.99),(0,0,1),.565,.115,scarf,'body',(1.09,.86));ring('Scarf raised folded edge',(0,-.045,2.075),(0,0,1),.56,.092,scarf2,'body',(1.09,.86));ring('Scarf upper seam',(0,-.05,2.128),(0,0,1),.535,.039,scarf,'body',(1.09,.87));orb('Scarf knot',(-.54,.12,2.04),(.22,.19,.16),scarf2,'scarf.01')
    ribbon('Scarf tail 1',[(-.57,.14,2.05),(-.94,.37,2.03),(-1.23,.5,1.94),(-1.51,.63,1.83)],[.24,.31,.22,.11],scarf,'scarf.01',(0,-1,.1),.024)
    ribbon('Scarf tail 2',[(-.58,.13,2.0),(-.92,.44,1.88),(-1.19,.67,1.74),(-1.45,.78,1.64)],[.20,.27,.25,.07],scarf2,'scarf.02',(0,-1,.1),.025)
    # Leather diagonal shoulder strap and compass pendant.
    ribbon('Shoulder leather strap',[(.41,-.327,2.0),(.25,-.53,1.76),(-.03,-.57,1.49),(-.38,-.46,1.19)], [.15,.14,.14,.15],belt,'body',(0,-1,0),.035)
    bag=box('Leather shoulder satchel',(-.48,-.41,1.05),(.48,.32,.49),belt,'body',.11)
    box('Satchel flap',(-.48,-.594,1.18),(.49,.082,.24),leather,'body',.07)
    box('Satchel closure',(-.48,-.658,1.04),(.104,.045,.18),leather,'body',.019);ring('Satchel brass buckle',(-.48,-.688,1.044),(0,-1,0),.055,.013,brass,'body',(1,1.25))
    for i in range(7):
        orb('Satchel seam '+str(i),(-.68+i*.065,-.654,1.26),(.015,.008,.012),stitch,'body',segments=12,rings=8)
    strand('Pendant chain',[(-.23,-.472,2.0),(-.15,-.55,1.88),(0,-.60,1.75),(.15,-.55,1.88),(.23,-.472,2.0)],.017,brass,'body',.017)
    eyeorb('Compass metal',(0,-.625,1.73),(.155,.155,.041),brass,'body',(0,-1,0));eyeorb('Compass face',(0,-.653,1.731),(.124,.124,.015),pendant,'body',(0,-1,0));ring('Compass inset',(0,-.673,1.731),(0,-1,0),.137,.014,brass,'body');c=V((0,-.675,1.731))
    for i in range(8):
        a=i*pi/4;d=V((sin(a),0,cos(a)));perp=V((cos(a),0,-sin(a)));l=.105 if i%2==0 else .058;bindmesh('Compass rose '+str(i),[c+d*l,c+perp*.018,c+d*.016,c-perp*.018],[(0,1,2,3)],[needle if i%2==0 else brass],'body',shade=False)
    return rig,join_skin('Kovi_Model')

def gradient_ellipsoid(name,c,rad,bone,m,colors,seg=64,rings=40):
    vs=[];fs=[];cols=[];cx,cy,cz=c;rx,ry,rz=rad
    for k in range(rings+1):
        t=pi*k/rings;z=cos(t)
        for j in range(seg):
            a=2*pi*j/seg;x=sin(t)*cos(a);y=sin(t)*sin(a)
            vs.append((cx+rx*x,cy+ry*y,cz+rz*z));col=colors(x,y,z);cols.append((*col,1))
    for k in range(rings):
        for j in range(seg):fs.append((k*seg+j,k*seg+(j+1)%seg,(k+1)*seg+(j+1)%seg,(k+1)*seg+j))
    o=bindmesh(name,vs,fs,[m],bone);uv=o.data.uv_layers['UVMap']
    for poly in o.data.polygons:
        for li in poly.loop_indices:
            vi=o.data.loops[li].vertex_index;u=(vi%seg)/seg;vv=1-(vi//seg)/rings
            if u==0 and any((other%seg)==seg-1 for other in poly.vertices): u=1.0
            uv.data[li].uv=(u,vv)
    cl=o.data.color_attributes.new(name='PrismColor',type='FLOAT_COLOR',domain='POINT')
    for i,c in enumerate(cols):cl.data[i].color=c
    o.data.color_attributes.active_color=cl
    return o
def colmat(name,rough=.39,metal=.12,emit=(.12,.035,.23),strength=.13):
    m=mat(name,(.7,.7,.7),rough,metal,emit,strength);nodes=m.node_tree.nodes;vc=nodes.new('ShaderNodeVertexColor');vc.layer_name='PrismColor';m.node_tree.links.new(vc.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color']);return m

def nim():
    global S
    S=.116;reset()
    bones=[('root',(0,0,0),(0,0,.25),None),('body',(0,0,.91),(0,0,1.35),'root'),('eye.L',(-.255,-.48,1.20),(-.255,-.48,1.35),'body'),('eye.R',(.255,-.48,1.20),(.255,-.48,1.35),'body'),('antenna.L',(-.37,.02,1.44),(-.51,.02,1.78),'body'),('antenna.C',(0,.04,1.53),(.09,.04,1.91),'body'),('antenna.R',(.37,.02,1.44),(.50,.02,1.78),'body'),('fin.L',(-.53,0,1.03),(-.84,-.015,.97),'body'),('fin.R',(.53,0,1.03),(.84,-.015,.97),'body'),('tail.L',(-.30,.13,.48),(-.40,.17,.14),'body'),('tail.C',(0,.16,.41),(.10,.19,.04),'body'),('tail.R',(.30,.13,.48),(.40,.17,.14),'body')];rig=rig_make('Nim',bones)
    prism=colmat('Astral pearlescent vertex color',.25,.04,emit=(.07,.024,.20),strength=.24)
    # Texture directly on emission channel; core glows continuously into violet body.
    W,H=512,256;yy,xx=np.mgrid[0:H,0:W].astype(float);a=xx/W*2*pi;theta=(1-yy/(H-1))*pi;x=np.sin(theta)*np.cos(a);y=np.sin(theta)*np.sin(a);z=np.cos(theta);g=np.exp(-2.2*((x/.48)**2+((z+.23)/.57)**2))*np.maximum(0,-y)**3.0
    px=np.stack((.025+.94*g,.008+.64*g,.075+.18*g,np.ones_like(g)),axis=-1).astype('float32');im=bpy.data.images.new('Nim_Astral_Emission',width=W,height=H,alpha=False);im.pixels.foreach_set(px.ravel());im.pack();node=prism.node_tree.nodes.new('ShaderNodeTexImage');node.image=im;principled=prism.node_tree.nodes.get('Principled BSDF');prism.node_tree.links.new(node.outputs['Color'],principled.inputs['Emission Color']);principled.inputs['Emission Strength'].default_value=2.1
    violet=mat('Nebula lilac',(.27,.105,.69),.23,.12,emit=(.18,.03,.5),strength=.48)
    blue=mat('Aurora blue',(.09,.29,.80),.25,.12,emit=(.03,.14,.8),strength=.42)
    gold=mat('Radiant golden pearl',(.99,.74,.27),.25,.03,emit=(1,.52,.09),strength=3.0)
    pale=mat('Starlight core',(.99,.944,.70),.2,.03,emit=(1,.79,.38),strength=3.7)
    star=mat('Floating gold constellation',(.99,.79,.24),.32,.08,emit=(1,.63,.17),strength=2.2)
    tailtip=mat('Luminous fin tips',(.73,.55,.95),.27,.05,emit=(.50,.28,.92),strength=.9)
    eye_gold=mat('Amber iris',(.77,.29,.024),.21,.04);eye_edge=mat('Dark amber rim',(.19,.035,.018),.28);pupil=mat('Black pupil',(.009,.002,.013),.11);sclera=mat('Pearl eye white',(.9,.65,.59),.29);glint=mat('Starlight eyes',(.98,.97,1),.18,emit=(.9,.8,1),strength=.4);mouth=mat('Plum mouth',(.075,.007,.063),.52);tongue=mat('Soft pink smile',(.71,.136,.25),.59)
    def bodycol(x,y,z):
        # Smooth celestial gradient on geometry, glTF COLOR_0; broad warm lower-front belly.
        t=(z+1)/2;front=max(0,-y);bottom=max(0,(.44-z)/1.44);warm=min(1,(front**3.0)*bottom*1.22);edge=abs(x)**2.1
        top=(.045+.09*(1-t),.016+.045*(1-t),.24+.29*(1-t));cyan=(.10,.25,.73);base=tuple(top[i]*(1-edge*.6)+cyan[i]*edge*.6 for i in range(3));w=(1,.76,.35)
        return tuple(base[i]*(1-warm)+w[i]*warm for i in range(3))
    body=gradient_ellipsoid('Nim smooth celestial body',(0,0,1.0),(.64,.55,.65),'body',prism,bodycol)
    # expressive large eyes with layered amber iris and pupil
    for s in [-1,1]:
        side='L' if s<0 else 'R';n=V((s*.36,-.92,.1)).normalized();center=V((s*.255,-.486,1.20));b='eye.'+side
        eyeorb('Eye rim '+side,center,(.182,.203,.038),eye_edge,'body',n);eyeorb('Sclera '+side,center+n*.015,(.168,.189,.053),sclera,b,n);eyeorb('Iris '+side,center+n*.050,(.153,.171,.035),eye_gold,b,n);eyeorb('Pupil '+side,center+n*.075,(.114,.126,.019),pupil,b,n);u,v,_=basis(n);eyeorb('Catchlight '+side,center+n*.097-u*.04+v*.056,(.039,.044,.009),glint,b,n);eyeorb('Tiny eye spark '+side,center+n*.097+u*.044-v*.042,(.016,.02,.008),glint,b,n)
    eyeorb('Open cheerful mouth',(0,-.553,1.115),(.118,.079,.025),mouth,'body',(0,-1,0));eyeorb('Smile tongue',(0,-.579,1.075),(.067,.029,.012),tongue,'body',(0,-1,0))
    # Three gently curved glowing antenna buds, recognizable from reference.
    for side,x,tip in [('L',-.37,(-.53,-.01,1.85)),('C',0,(.08,.015,2.13)),('R',.37,(.56,-.01,1.85))]:
        p0=(x,.035,1.45 if side!='C' else 1.57);p1=(x+(-.09 if side=='L' else .10),.035,1.68 if side!='C' else 1.84);pp=bezpath([p0,p1,tip],24);rr=[.075*(1-t/(len(pp)-1))+.025 for t in range(len(pp))];tube('Antenna curve '+side,pp,rr,violet,'antenna.'+side,16);r=.122 if side=='C' else .105;orb('Glowing antenna '+side,tip,(r,r,r),gold,'antenna.'+side,segments=40,rings=28);orb('Antenna core '+side,(tip[0]-.022,tip[1]-.073,tip[2]+.025),(r*.55,r*.38,r*.55),pale,'antenna.'+side,segments=28,rings=16)
    # tiny rounded flippers and three curved comet streamers
    for s in [-1,1]:
        side='L' if s<0 else 'R';orb('Soft fin '+side,(s*.64,-.03,1.0),(.24,.15,.13),violet,'fin.'+side,Quaternion((0,1,0),s*-.35),36,24);orb('Fin toe '+side,(s*.78,-.04,.97),(.10,.12,.095),blue,'fin.'+side)
    sets=[('L',[(-.28,.08,.51),(-.42,.09,.28),(-.62,.06,.12),(-.53,-.01,-.05)],[.25,.22,.15,.018]),('C',[(0,.15,.42),(.18,.20,.14),(-.03,.18,-.13),(-.18,.08,-.32)],[.31,.28,.16,.025]),('R',[(.28,.08,.51),(.46,.13,.26),(.30,.05,.06),(.47,-.02,-.11)],[.25,.21,.13,.018])]
    for side,points,widths in sets:
        ribbon('Comet tail '+side,points,widths,violet,'tail.'+side,(0,-1,.1),.045)
        p=bezpath(points);strand('Tail light vein '+side,[tuple(a+V((0,-.043,0))) for a in p[::max(1,len(p)//7)]],.018,tailtip,'tail.'+side,.003,8)
        tip=points[-1];orb('Small tail light '+side,tip,(.032,.015,.065),gold,'tail.'+side,segments=20,rings=12)
    # Small constellation stars and speckles on forehead/sides, flush to body.
    def surface(x,z): return V((x,-.55*sqrt(max(.05,1-(x/.64)**2-((z-1)/.65)**2))-.012,z))
    coords=[(-.47,1.39),(-.31,1.46),(-.11,1.50),(.075,1.43),(.29,1.50),(.43,1.38)]
    for j in range(len(coords)):
        x,z=coords[j];p=surface(x,z);s=.035 if j in [1,3,4] else .022;vs=[p+V((0,-.003,s)),p+V((s*.24,-.003,s*.24)),p+V((s,-.003,0)),p+V((s*.24,-.003,-s*.24)),p+V((0,-.003,-s)),p+V((-s*.24,-.003,-s*.24)),p+V((-s,-.003,0)),p+V((-s*.24,-.003,s*.24))];bindmesh('Constellation star '+str(j),vs,[tuple(range(8))],[star],'body',shade=False)
        if j:strand('Constellation link '+str(j),[surface(*coords[j-1]),surface((coords[j-1][0]+x)/2,(coords[j-1][1]+z)/2),p],.004,star,'body',.003,6)
    for s in [-1,1]:
        for j in range(15):
            x=s*(.39+random.random()*.15);z=.93+random.random()*.20;p=surface(x,z);rr=.006+random.random()*.009;eyeorb('Star freckle',p,(rr,rr,.004),star,'body',(s*.5,-.87,0))
    result=join_skin('Nim_Model');return rig,result

# ----- Animation production: individually named clips, rigged nodes, no baked fake static loop. -----
def T(rot=(0,0,0),loc=(0,0,0),scale=(1,1,1)):return (rot,loc,scale)
def poses(**kw):return kw
def pose_key(rig,frame,transforms):
    for pb in rig.pose.bones:
        a=transforms.get(pb.name,T());q=pb.bone.matrix_local.to_quaternion();pb.rotation_mode='QUATERNION';pb.rotation_quaternion=q.inverted() @ Euler(tuple(math.radians(x) for x in a[0]),'XYZ').to_quaternion() @ q;pb.location=q.inverted() @ scl(a[1]);pb.scale=a[2]
        for path in ('location','rotation_quaternion','scale'):pb.keyframe_insert(data_path=path,frame=frame,group=pb.name)
def clip(rig,name,keys):
    # Each action has its own NLA track for a separate glTF animation name.
    ad=rig.animation_data_create();act=bpy.data.actions.new(name);ad.action=act
    for f,ts in keys:pose_key(rig,f,ts)
    for fc in act.fcurves:
        for kp in fc.keyframe_points:kp.interpolation='BEZIER';kp.handle_left_type='AUTO_CLAMPED';kp.handle_right_type='AUTO_CLAMPED'
    act.use_fake_user=True;ad.action=None;tr=ad.nla_tracks.new();tr.name=name;st=tr.strips.new(name,0,act);st.name=name;st.blend_type='REPLACE';st.extrapolation='NOTHING';tr.mute=True
    return name

def kovi_animations(r):
    out=[];add=lambda name,keys:out.append(clip(r,name,keys))
    def D(**k):return {key.replace('_L','.L').replace('_R','.R'):v for key,v in k.items()}
    # Natural idles, distinct behavior from the rest.
    add('Kovi_Idle_Breathe',[(0,{}),(18,D(body=T(loc=(0,0,.025),scale=(1.03,1.03,1.015)),head=T((0,3,-2)),scarf_01=T((0,0,3)))),(37,D(body=T(loc=(0,0,-.018),scale=(.99,.99,.99)),head=T((1,-3,2)),tail_04=T((0,0,0)))),(54,D(eye_L=T(scale=(1,1,.12)),eye_R=T(scale=(1,1,.12)))),(58,{}),(72,{})])
    add('Kovi_Idle_Look_Around',[(0,{}),(18,D(head=T((0,-8,-24)),ear_L=T((0,0,-8)),tail_02=T((0,0,7)))),(40,D(head=T((0,6,24)),ear_R=T((0,0,8)))),(57,D(head=T((-9,0,0)),arm_L=T((-9,0,10)))),(74,{})])
    def gait(phase,run=False):
        a=sin(phase);b=cos(phase);amp=35 if run else 22;lift=.075 if run else .035;return D(root=T(loc=(0,0,abs(b)*lift)),body=T(((-10 if run else -3),0,3*a)),head=T((5 if run else 1,3*b,-2*a)),leg_L=T((amp*a,0,0)),leg_R=T((-amp*a,0,0)),foot_L=T((-18*max(0,a),0,0)),foot_R=T((-18*max(0,-a),0,0)),arm_L=T((-amp*.8*a,0,-6)),arm_R=T((amp*.8*a,0,6)),forearm_L=T((10+8*a,0,0)),forearm_R=T((10-8*a,0,0)))|{'tail.01':T((2,0,7*a)),'tail.02':T((0,0,9*b)),'scarf.01':T((5+8*b,0,0)),'scarf.02':T((8+10*a,0,0))}
    add('Kovi_Walk',[(i*8,gait(i*pi/2)) for i in range(5)]);add('Kovi_Run',[(i*5,gait(i*pi/2,True)) for i in range(5)])
    add('Kovi_Jump',[(0,{}),(7,D(root=T(loc=(0,0,-.08)),body=T((15,0,0)),leg_L=T((25,0,0)),leg_R=T((25,0,0)),arm_L=T((25,0,0)),arm_R=T((25,0,0)))),(16,D(root=T(loc=(0,0,.72)),head=T((-10,0,0)),leg_L=T((-18,0,0)),leg_R=T((20,0,0)),arm_L=T((-35,0,-15)),arm_R=T((-35,0,15)))) ,(28,D(root=T(loc=(0,0,.18)),body=T((-12,0,0)),leg_L=T((12,0,0)),leg_R=T((12,0,0)),arm_L=T((10,0,0)),arm_R=T((10,0,0)))),(35,{})])
    add('Kovi_Land',[(0,{}),(5,D(root=T(loc=(0,0,-.10)),body=T((16,0,0)),leg_L=T((22,0,0)),leg_R=T((22,0,0)),arm_L=T((20,0,0)),arm_R=T((20,0,0)))),(16,{})])
    sit=D(root=T(loc=(0,0,-.13)),body=T((4,0,0)),leg_L=T((-65,0,-9)),leg_R=T((-65,0,9)),foot_L=T((28,0,0)),foot_R=T((28,0,0)),arm_L=T((-30,0,-9)),arm_R=T((-30,0,9)),forearm_L=T((-28,0,0)),forearm_R=T((-28,0,0)),head=T((0,0,0)))
    add('Kovi_Sit_Wagon',[(0,sit),(22,sit|{'head':T((2,6,0))}),(44,sit)])
    add('Kovi_Drive_Wagon',[(0,sit),(14,sit|{'body':T((7,0,5)),'head':T((-2,0,-5)),'arm.L':T((-31,0,-4)),'arm.R':T((-28,0,11)),'scarf.01':T((12,0,7))}),(30,sit|{'body':T((6,0,-5)),'head':T((-2,0,5)),'arm.L':T((-26,0,-13)),'arm.R':T((-32,0,4)),'scarf.02':T((10,0,-7))}),(44,sit)])
    add('Kovi_Enter_Wagon',[(0,{}),(12,D(root=T(loc=(0,0,.20)),arm_L=T((-28,0,0)),arm_R=T((-42,0,0)),leg_L=T((-45,0,0)),leg_R=T((20,0,0)))),(25,sit)])
    add('Kovi_Exit_Wagon',[(0,sit),(13,D(root=T(loc=(0,0,.20)),arm_L=T((-40,0,-12)),arm_R=T((-20,0,12)),leg_L=T((20,0,0)),leg_R=T((-40,0,0)))),(28,{})])
    add('Kovi_Interact',[(0,{}),(12,D(head=T((-7,0,-12)),arm_R=T((-62,0,0)),forearm_R=T((-20,0,25)),hand_R=T((0,0,8)),body=T((-8,0,0)))),(23,D(arm_R=T((-68,0,0)),forearm_R=T((-23,0,12)),hand_R=T((8,0,0)))),(38,{})])
    add('Kovi_Roll_Defense',[(0,{}),(9,D(root=T(loc=(0,0,-.17)),body=T((26,0,0)),head=T((37,0,0)),leg_L=T((-55,0,10)),leg_R=T((-55,0,-10)),arm_L=T((-55,0,10)),arm_R=T((-55,0,-10)))|{'tail.01':T((32,0,0)),'tail.02':T((0,0,35)),'tail.03':T((0,0,30))}),(21,D(root=T(rot=(180,0,0),loc=(0,0,1.7)),body=T((30,0,0)),head=T((37,0,0)),arm_L=T((-55,0,10)),arm_R=T((-55,0,-10)),leg_L=T((-55,0,0)),leg_R=T((-55,0,0)))|{'tail.02':T((0,0,35))}),(33,D(root=T(rot=(350,0,0)),body=T((15,0,0)),head=T((15,0,0)))),(42,{})])
    add('Kovi_Tool_Strike',[(0,{}),(10,D(body=T((0,0,-22)),arm_R=T((25,0,18)),forearm_R=T((-45,0,0)),head=T((0,0,10)))),(17,D(body=T((-9,0,22)),arm_R=T((-72,0,-18)),forearm_R=T((-10,0,-15)),head=T((0,0,-12)))),(31,{})])
    add('Kovi_Hit_Reaction',[(0,{}),(6,D(body=T((-15,0,-12)),head=T((-18,0,8)),arm_L=T((12,0,-21)),arm_R=T((12,0,21)),root=T(loc=(0,0,.04)))),(24,{})])
    add('Kovi_Celebrate',[(0,{}),(12,D(root=T(loc=(0,0,.26)),arm_L=T((-115,0,-15)),arm_R=T((-115,0,15)),head=T((-10,0,0)))),(23,D(root=T(loc=(0,0,0)),arm_L=T((-75,0,-25)),arm_R=T((-75,0,25)),head=T((0,0,8)))),(38,{})])
    add('Kovi_Climb_Ladder',[(i*8,D(arm_L=T((-110+25*sin(i*pi/2),0,-5)),arm_R=T((-110-25*sin(i*pi/2),0,5)),forearm_L=T((-30,0,0)),forearm_R=T((-30,0,0)),leg_L=T((-15+30*sin(i*pi/2),0,0)),leg_R=T((-15-30*sin(i*pi/2),0,0)),body=T((-10,0,0)))) for i in range(5)])
    return out

def nim_animations(r):
    out=[];add=lambda name,keys:out.append(clip(r,name,keys))
    def idle(a):return {'root':T(loc=(0,0,.10*sin(a))),'body':T((4*sin(a),4*cos(a),3*sin(a)),scale=(1+.025*sin(a),1+.025*sin(a),1-.025*sin(a))),'fin.L':T((0,9*sin(a),0)),'fin.R':T((0,-9*sin(a),0)),'antenna.L':T((4*sin(a),0,6*sin(a))),'antenna.C':T((6*cos(a),0,2*sin(a))),'antenna.R':T((4*cos(a),0,-6*sin(a))),'tail.L':T((9*sin(a),6*cos(a),0)),'tail.C':T((11*cos(a),4*sin(a),0)),'tail.R':T((9*sin(a+.7),-6*cos(a),0))}
    add('Nim_Idle_Hover',[(i*14,idle(i*pi/2)) for i in range(5)])
    add('Nim_Curious',[(0,{}),(12,idle(.7)|{'body':T((0,-15,-24)),'antenna.L':T((0,0,-15))}),(30,idle(2)|{'body':T((0,14,24)),'antenna.R':T((0,0,16))}),(46,{})])
    def fly(a,ang=0,speed=1):return idle(a)|{'body':T((-12*speed,0,ang)),'root':T(loc=(0,0,.035*sin(a))),'fin.L':T((-18*speed,0,15*sin(a))),'fin.R':T((-18*speed,0,-15*sin(a))),'tail.L':T((-20*speed,8*sin(a),0)),'tail.C':T((-25*speed,7*cos(a),0)),'tail.R':T((-20*speed,-8*sin(a),0))}
    for name,ang,sp,step in [('Fly_Forward',0,1,9),('Fly_Fast',0,1.7,6),('Fly_Left',-23,.8,9),('Fly_Right',23,.8,9),('Fly_Backward',0,-.7,10)]:add('Nim_'+name,[(i*step,fly(i*pi/2,ang,sp)) for i in range(5)])
    add('Nim_Enter_Wagon',[(0,{}),(12,idle(1)|{'root':T(loc=(0,-.25,-.28)),'body':T((18,0,0))}),(25,{'root':T(loc=(0,-.36,-.55)),'body':T((0,0,0),scale=(.95,.95,.9)),'tail.C':T((20,0,0))})])
    add('Nim_Exit_Wagon',[(0,{'root':T(loc=(0,-.36,-.55)),'body':T(scale=(.95,.95,.9))}),(12,idle(1)|{'root':T(loc=(0,-.25,-.1)),'body':T((-20,0,0))}),(25,{})])
    add('Nim_Inspect',[(0,{}),(15,{'body':T((20,-10,0)),'root':T(loc=(0,0,-.22)),'antenna.C':T((24,0,0))}),(30,{'body':T((20,10,0)),'root':T(loc=(0,0,-.20)),'antenna.L':T((18,0,0))}),(45,{})])
    add('Nim_Warn',[(0,{}),(6,{'body':T(scale=(1.12,1.12,1.12)),'antenna.C':T((0,0,0),scale=(1.25,1.25,1.25)),'fin.L':T((0,0,-23)),'fin.R':T((0,0,23))}),(13,{}),(20,{'body':T(scale=(1.10,1.10,1.10))}),(31,{})])
    add('Nim_Light_Pulse',[(0,{}),(12,{'body':T(scale=(1.10,1.10,1.10)),'antenna.L':T(scale=(1.2,1.2,1.2)),'antenna.C':T(scale=(1.3,1.3,1.3)),'antenna.R':T(scale=(1.2,1.2,1.2))}),(26,{'body':T(scale=(1.05,1.05,1.05))}),(40,{})])
    add('Nim_Defensive_Attack',[(0,{}),(9,{'root':T(loc=(0,.13,.04)),'body':T((16,0,0),scale=(.87,.87,.92)),'fin.L':T((0,20,20)),'fin.R':T((0,-20,-20))}),(17,{'root':T(loc=(0,-.52,.04)),'body':T((-22,0,0),scale=(1.13,1.13,1.1)),'antenna.C':T(scale=(1.25,1.25,1.25)),'tail.L':T((-35,0,0)),'tail.C':T((-35,0,0)),'tail.R':T((-35,0,0))}),(31,{}),(40,{})])
    add('Nim_Recoil',[(0,{}),(6,{'root':T(loc=(0,.30,.1)),'body':T((30,10,-16),scale=(.9,.9,.9)),'eye.L':T(scale=(1,.15,1)),'eye.R':T(scale=(1,.15,1))}),(22,{})])
    add('Nim_Rest',[(0,{}),(22,{'root':T(loc=(0,0,-.22)),'body':T((10,0,0),scale=(1,1,.91)),'eye.L':T(scale=(1,.1,1)),'eye.R':T(scale=(1,.1,1)),'tail.L':T((27,0,0)),'tail.R':T((27,0,0))}),(56,{'root':T(loc=(0,0,-.22)),'body':T((10,0,0),scale=(1.025,1.025,.94)),'eye.L':T(scale=(1,.1,1)),'eye.R':T(scale=(1,.1,1))}),(70,{})])
    add('Nim_Happy',[(0,{}),(9,{'root':T(loc=(0,0,.29)),'body':T((0,0,22)),'fin.L':T((0,0,-32)),'fin.R':T((0,0,32))}),(18,{'root':T(loc=(0,0,.08)),'body':T((0,0,-22))}),(28,{'root':T(loc=(0,0,.25)),'body':T((0,0,14))}),(39,{})])
    return out

# ----- Verification-ready source, exports, and studio render. -----
def render_preview(name,rig,mesh):
    # Save rest pose without any animations evaluated; camera preview for a human QA look.
    for pb in rig.pose.bones:pb.location=(0,0,0);pb.rotation_quaternion=(1,0,0,0);pb.scale=(1,1,1)
    bpy.context.scene.frame_set(0);bpy.context.view_layer.update()
    scene=bpy.context.scene
    scene.render.engine='CYCLES';scene.cycles.samples=40;scene.cycles.use_denoising=False;scene.render.resolution_x=850;scene.render.resolution_y=850;scene.render.resolution_percentage=100
    scene.world.color=(.075,.075,.075);scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast';scene.view_settings.exposure=-1.1
    if name=='Kovi':
        target=V((.042,0,.275));cam=V((.99,-1.46,.78));ortho=.86;ground_z=-.006
    else:
        target=V((0,0,.105));cam=V((.49,-.80,.43));ortho=.38;ground_z=-.072
    bpy.ops.object.camera_add(location=cam);camera=bpy.context.object;camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.type='ORTHO';camera.data.ortho_scale=ortho;scene.camera=camera
    # Soft studio backdrop: no texture reliance.
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,ground_z));plane=bpy.context.object;g=mat('Preview ground',(.032,.050,.068),.82);plane.data.materials.append(g)
    for nm,loc,power,col,size in [('Key',(-1,-1.15,1.55),105,(1,.84,.64),.8),('Fill',(1.1,-.8,.85),48,(.54,.76,1),.85),('Rim',(.55,.65,1.15),115,(.65,.85,1),.65)]:
        if name=='Nim':loc=tuple(x*.55 for x in loc);power*=.31;size*=.5
        bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.name=nm;l.data.energy=power;l.data.color=col;l.data.shape='DISK';l.data.size=size;l.rotation_euler=(target-l.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=os.path.join(OUT,'WAGORA-'+name+'-preview.png');bpy.ops.render.render(write_still=True)

def export(name,rig,mesh,clips):
    scene=bpy.context.scene;scene.render.fps=30;scene.frame_start=0;scene.frame_end=100
    # Unmute strips for export. The NLA mode solos each track individually.
    for tr in rig.animation_data.nla_tracks:tr.mute=False
    rig.animation_data.action=None;bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);mesh.select_set(True);bpy.context.view_layer.objects.active=rig
    out=os.path.join(OUT,'WAGORA-'+name+'-animated.glb')
    bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_frame_step=2,export_skins=True,export_morph=False,export_all_vertex_colors=True,export_active_vertex_color_when_no_material=True,export_optimize_animation_size=True,export_optimize_animation_keep_anim_armature=False,export_optimize_animation_keep_anim_object=False,export_yup=True)
    for tr in rig.animation_data.nla_tracks:tr.mute=True
    scene.frame_set(0);bpy.context.view_layer.update()
    for pb in rig.pose.bones:pb.location=(0,0,0);pb.rotation_quaternion=(1,0,0,0);pb.scale=(1,1,1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'WAGORA-'+name+'-source.blend'))
    print('WAGORA_EXPORT',name,'vertices',len(mesh.data.vertices),'polys',len(mesh.data.polygons),'bones',len(rig.data.bones),'clips',clips,flush=True)
    render_preview(name,rig,mesh)

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['Kovi','Nim']
    for n in args:
        if n=='Kovi':r,m=kovi();clips=kovi_animations(r)
        elif n=='Nim':r,m=nim();clips=nim_animations(r)
        else:continue
        export(n,r,m,clips)
