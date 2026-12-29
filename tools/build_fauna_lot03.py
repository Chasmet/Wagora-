#!/usr/bin/env python3
"""WAGORA: original mobile-ready fauna, constructed in metres, Y up, face -Z."""
import json, math, struct, random, hashlib
from pathlib import Path
import numpy as np
from math import sin,cos,pi
ROOT=Path(__file__).resolve().parents[1]
# id, chapter, name, model, base, accent, luminous, habitat, temperament, descriptor
SPEC=[
("F01A",1,"Lumeole","moth","#466d4a","#f6d873",True,"air","curious","Papillon-lanterne aux ailes nacrées, quatre antennes et abdomen de lumière."),
("F01B",1,"Sylvapin","hare","#8caa69","#e6d3a6",False,"ground","shy","Lièvre sylvestre aux oreilles-feuilles et poitrail crème."),
("F02A",2,"Floreclat","flowerfox","#315b48","#8afabb",True,"ground","curious","Renarde végétale au collier de pétales bioluminescents et queue de fougère."),
("F02B",2,"Branchecorne","deer","#896849","#b8b878",False,"ground","shy","Petit cervidé à bois ramifiés et robe tachetée de lichen."),
("F03A",3,"Prismelle","ray","#454a7b","#d8a1ff",True,"air","quiet","Raie cristalline flottante, nageoires en prismes et cœur améthyste."),
("F03B",3,"Rochelin","armadillo","#76667e","#bda4a6",False,"ground","quiet","Fouisseur blindé aux plaques minérales imbriquées."),
("F04A",4,"Braisevoile","bird","#8b382b","#ffc15b",True,"air","shy","Oiseau de braise aux rémiges flamboyantes et triple panache."),
("F04B",4,"Basaltrille","lizard","#483e40","#a66d46",False,"ground","quiet","Salamandre de basalte aux crêtes et queue annelée."),
("F05A",5,"Aqualune","jelly","#387f94","#96ffed",True,"air","quiet","Méduse astrale des lagunes, cloche opaline et rubans de lumière."),
("F05B",5,"Nacrilon","turtle","#398b83","#d8d1a0",False,"ground","quiet","Tortue côtière à carapace de verre nacré et écailles turquoise."),
("F06A",6,"Givrelle","owl","#8baec1","#c5f8ff",True,"air","curious","Hibou du givre, plumage bleu givré et disques oculaires lumineux."),
("F06B",6,"Cornigivre","goat","#858c94","#eee7d9",False,"ground","shy","Caprin des sommets, laine blanche et cornes en spirale."),
("F07A",7,"Celestelle","dragonfly","#55729d","#9cbfff",True,"air","curious","Libellule céleste à quatre voiles iridescents et queue étoilée."),
("F07B",7,"Aeroroc","glider","#a18668","#d3c09d",False,"air","shy","Planeur des îles flottantes, oreilles rondes et membrane de vol."),
("F08A",8,"Luciforge","beetle","#54496b","#ffbf65",True,"ground","curious","Coléoptère de forge, élytres cuivrés et lanternes sous carapace."),
("F08B",8,"Ferrimule","crawler","#757a83","#d19c6e",False,"ground","quiet","Crustacé des conduits aux douze pattes courbées et pinces."),
("F09A",9,"Ombrelin","spectre","#5a4b83","#b1a3ff",True,"air","shy","Esprit de brume à masque de renard et trois rubans flottants."),
("F09B",9,"Ruinoc","snail","#77716e","#b8aa9a",False,"ground","quiet","Gastéropode des ruines à coquille spiralée décorée de stries."),
("F10A",10,"Nacrelide","star","#4c74aa","#9df4ff",True,"air","curious","Étoile vivante à cinq lobes et filaments orbitaux lumineux."),
("F10B",10,"Orbivelle","fish","#4f6589","#cfbce6",False,"air","quiet","Poisson de l'horizon volant, nageoires en voiles et queue en croissant."),
]
FOLDERS=["CH01-Premier-Sillage","CH02-Foret-des-Geants","CH03-Mines-aux-Echos","CH04-Mer-de-Cendres","CH05-Iles-de-Verre","CH06-Montagnes-du-Souffle","CH07-Cite-Suspendue","CH08-Fabrique-du-Silence","CH09-Route-Perdue","CH10-Au-dela-Horizon"]
def col(h):
 h=h.lstrip("#");return [int(h[i:i+2],16)/255 for i in (0,2,4)]
def rgb(h):
 return [((x+0.055)/1.055)**2.4 if x>0.04045 else x/12.92 for x in col(h)]
def mix(a,b,t):return [a[i]*(1-t)+b[i]*t for i in range(3)]
def quat(axis,a):
 q=np.array(axis,dtype=float);q=q/np.linalg.norm(q);return [*list(q*sin(a/2)),cos(a/2)]
def normal(v,f):
 n=np.zeros_like(v,dtype=np.float32);f=np.array(f,dtype=int);a=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
 for i in range(3):np.add.at(n,f[:,i],a)
 norms=np.linalg.norm(n,axis=1);return n/np.maximum(norms[:,None],1e-8)
def oval(s,seg=22,rings=12,ridge=0.0,phase=0.0):
 # single pole caps, no zero-area degeneracies; elliptical, organic ridges
 v=[[0,s[1],0]];f=[]
 for j in range(1,rings):
  t=pi*j/rings
  for i in range(seg):
   a=2*pi*i/seg; r=1+ridge*(sin(5*a+phase)*sin(t)**2+0.35*cos(9*a+3*t))
   v.append([s[0]*sin(t)*cos(a)*r,s[1]*cos(t),s[2]*sin(t)*sin(a)*r])
 v.append([0,-s[1],0]);last=len(v)-1
 for i in range(seg):f.append((0,1+(i+1)%seg,1+i))
 for j in range(rings-2):
  b=1+j*seg;d=b+seg
  for i in range(seg):
   k=(i+1)%seg;f.extend([(b+i,b+k,d+i),(b+k,d+k,d+i)])
 for i in range(seg):f.append((last,1+(rings-2)*seg+i,1+(rings-2)*seg+(i+1)%seg))
 v=np.array(v,np.float32);f=np.array(f,np.uint32)
 # ensure outward
 if np.mean(np.sum(normal(v,f)*v,axis=1))<0:f=f[:,::-1]
 return v,f
def tube(points,rads,seg=10):
 pts=np.array(points,np.float32);v=[];f=[]
 for i,p in enumerate(pts):
  t=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)];t/=max(np.linalg.norm(t),1e-8)
  ref=np.array([0,1,0]) if abs(t[1])<.9 else np.array([1,0,0]);u=np.cross(t,ref);u/=np.linalg.norm(u);w=np.cross(t,u)
  r=rads[i];rx,ry=(r,r) if isinstance(r,(float,int)) else r
  for j in range(seg):
   a=2*pi*j/seg;v.append(p+rx*cos(a)*u+ry*sin(a)*w)
 for i in range(len(pts)-1):
  a=i*seg;b=a+seg
  for j in range(seg):
   k=(j+1)%seg;f.extend([(a+j,a+k,b+j),(a+k,b+k,b+j)])
 # cap ends
 v.extend([pts[0],pts[-1]])
 for j in range(seg):
  k=(j+1)%seg;f.extend([(len(v)-2,k,j),(len(v)-1,(len(pts)-1)*seg+j,(len(pts)-1)*seg+k)])
 return np.array(v,np.float32),np.array(f,np.uint32)
def wing(s,span,chord,kind="leaf"):
 # smooth three-dimensional tapered membrane, volumetric cross-section
 pts=[(0,0,0),(s*span*.25,.05,-chord*.15),(s*span*.55,.06,-chord*.07),(s*span*.82,.04,chord*.08),(s*span,0,chord*.2)]
 r=[(.07,.025),(chord*.40,.038),(chord*.50,.028),(chord*.32,.019),(.008,.009)]
 return tube(pts,r,14)
class GLB:
 def __init__(self,id,name,base,accent,luminous,kind):
  self.id=id; self.name=name;self.kind=kind;self.bin=bytearray();self.views=[];self.acc=[];self.meshes=[];self.materials=[];self.nodes=[];self.anim=[];self.movers=[];self.tot=0;self.groups={}
  b=rgb(base);a=rgb(accent);self.base=b;self.accent=a
  self.mat("Skin / natural pigment",b,.58,.04)
  self.mat("Underside",mix(b,a,.52),.68,.01)
  self.mat("Armor / pigment detail",mix(b,[.025,.03,.046],.28),.42,.09)
  self.mat("Markings / luminous organs" if luminous else "Markings",a,.34,.06,2.1 if luminous else 0)
  self.mat("Eyes / dark pupil",[.008,.013,.024],.14,.02)
  self.mat("Cornea highlight",[.85,.94,1.],.17,0,.4 if luminous else 0)
  self.mat("Membranes / iridescent",mix(b,a,.7),.38,.13,.42 if luminous else 0)
  self.mat("Claws / horns",mix(a,[.17,.12,.08],.4),.52,.05)
  self.root=self.node(name);self.body=self.node("BodyPivot",self.root)
 def mat(self,n,c,r,m,em=0):
  a={"name":n,"pbrMetallicRoughness":{"baseColorFactor":[*c,1],"roughnessFactor":r,"metallicFactor":m},"doubleSided":True}
  if em:a["emissiveFactor"]=c;a["extensions"]={"KHR_materials_emissive_strength":{"emissiveStrength":em}}
  self.materials.append(a);return len(self.materials)-1
 def node(self,n,p=None,t=(0,0,0)):
  i=len(self.nodes);self.nodes.append({"name":n,"translation":list(t)})
  if p is not None:self.nodes[p].setdefault("children",[]).append(i)
  return i
 def data(self,a,ctype,type_,target=None,bounds=False):
  a=np.asarray(a,dtype=np.float32 if ctype==5126 else (np.uint16 if ctype==5123 else np.uint32));self.bin.extend(b"\0"*((-len(self.bin))%4));off=len(self.bin);self.bin.extend(a.tobytes());v={"buffer":0,"byteOffset":off,"byteLength":a.nbytes}
  if target:v["target"]=target
  j=len(self.views);self.views.append(v);ac={"bufferView":j,"componentType":ctype,"count":a.shape[0],"type":type_}
  if bounds:ac["min"]=np.min(a,axis=0).reshape(-1).tolist();ac["max"]=np.max(a,axis=0).reshape(-1).tolist()
  k=len(self.acc);self.acc.append(ac);return k
 def geo(self,n,p,t,vf,mat,rotate=None):
  v,f=vf
  if rotate is not None:v=v@np.asarray(rotate,dtype=np.float32).T
  nrm=normal(v,f);v=v+np.asarray(t,dtype=np.float32)
  # Bake static detail meshes into articulated parent/material batches.
  self.groups.setdefault(p,{}).setdefault(mat,[]).append((v,nrm,f))
  self.tot+=len(f);return p
 def ell(self,n,p,t,s,mat=0,seg=20,rings=11,ridge=0,rot=None):return self.geo(n,p,t,oval(s,seg,rings,ridge),mat,rot)
 def sweep(self,n,p,t,pts,rads,mat=0,seg=10):return self.geo(n,p,t,tube(pts,rads,seg),mat)
 def joint(self,n,p,t,axis=(1,0,0),amp=.3,phase=0,role="limb"):
  i=self.node(n,p,t);self.movers.append((i,axis,amp,phase,role));return i
 def eyes(self,p,x,y,z,size=.09,side=.06):
  for s in [-1,1]:
   self.ell("Iris",p,(s*x,y,z),(size,size*1.12,size*.71),4,16,9)
   self.ell("Iris rim",p,(s*x,y,z+side*.4),(size*1.13,size*1.23,size*.62),3,16,8)
   self.ell("Catchlight",p,(s*x-.017,y+.027,z-size*.60),(size*.25,)*3,5,10,6)
 def spots(self,p,sx,y,z,sz=0.04,n=6):
  for i in range(n):
   z0=z+i*0.095
   self.ell("Marking",p,((-1 if i%2 else 1)*sx,y+.015*sin(i),z0),(sz,sz*.45,sz*1.3),3,10,6)
 def leg(self,p,s,z,y,length=.48,width=.11,hooved=False,phase=0):
  j=self.joint("Hip",p,(s*.23,y,z),(1,0,0),.48,phase,"leg")
  self.sweep("Upper leg",j,(0,0,0),[(0,0,0),(s*.028,-length*.27,.035),(s*.035,-length*.52,0)],[width,width*.82,width*.55],0)
  knee=self.joint("Knee",j,(s*.035,-length*.52,0),(1,0,0),.24,phase+.35,"leg")
  self.sweep("Lower leg",knee,(0,0,0),[(0,0,0),(0,-length*.23,-.025),(0,-length*.42,-.07)],[width*.52,width*.42,width*.36],2)
  self.ell("Hoof" if hooved else "Paw",knee,(0,-length*.44,-.095),(width*.75,width*.52,width*1.15),7 if hooved else 1,14,7)
  if not hooved:
   for q in [-1,0,1]: self.ell("Toe",knee,(q*width*.42,-length*.43,-.16),(width*.25,width*.23,width*.36),7,8,5)
 def tail(self,p,t,length=.7,style="fur"):
  j=self.joint("Tail",p,t,(0,1,0),.38,1.7,"tail")
  self.sweep("Tail volume",j,(0,0,0),[(0,0,0),(0,.08,length*.24),(0,.15,length*.53),(0,.25,length*.83),(0,.38,length)],[.105,.14,.12,.075,.012],0,14)
  if style=="leaf":
   for i in range(4):
    for s in [-1,1]:
     self.sweep("Leaf barb",j,(0,.07+i*.052,length*(.25+i*.16)),[(0,0,0),(s*.13,.045,.1),(s*.21,.07,.18)],[.028,.065,.006],3 if i%2 else 6,10)
  else:self.ell("Tail tip",j,(0,.31,length*.89),(.07,.08,.14),1,14,7)
  return j
 def wingpair(self,p,y,z,span,chord,role="wing",n=1,feathers=False):
  for i in range(n):
   for s in [-1,1]:
    pivot=self.joint("Wing L" if s<0 else "Wing R",p,(s*.14,y,z+i*.20),(0,0,1),s*(.65 if role=="wing" else .23),i*.5,role)
    self.geo("Wing membrane",pivot,(0,0,0),wing(s,span*(1-i*.20),chord*(1-i*.16)),6)
    for k in range(3 if feathers else 4):
     x=span*(.20+k*.16)*(1-i*.2)
     if feathers:self.sweep("Flight feather",pivot,(s*x,0,-.02),[(0,0,0),(s*.08,-.02,chord*.28),(s*.14,-.045,chord*.70)],[.07,.062,.007],3 if k%2 else 1,10)
     else:self.sweep("Wing vein",pivot,(0,0,0),[(0,.02,0),(s*x*.62,.045,-.06),(s*x,.025,chord*(.20 if k%2 else -.20))],[.012,.011,.003],3,7)
 def finish(self,path,habitat,lum):
  parent_of={child:i for i,n in enumerate(self.nodes) for child in n.get("children",[])}
  min_y=float("inf");max_y=-float("inf")
  for parent,mats in self.groups.items():
   delta=0.;k=parent
   while True:
    delta+=self.nodes[k]["translation"][1]
    if k not in parent_of:break
    k=parent_of[k]
   prim=[]
   for mat,parts in mats.items():
    vs=[];ns=[];fs=[];off=0
    for v,n,f in parts:vs.append(v);ns.append(n);fs.append(f+off);off+=len(v)
    v=np.concatenate(vs);nrm=np.concatenate(ns);f=np.concatenate(fs)
    min_y=min(min_y,float(np.min(v[:,1]))+delta);max_y=max(max_y,float(np.max(v[:,1]))+delta)
    pa=self.data(v,5126,"VEC3",34962,True);na=self.data(nrm,5126,"VEC3",34962);ia=self.data(f.reshape(-1),5123 if len(v)<65536 else 5125,"SCALAR",34963)
    prim.append({"attributes":{"POSITION":pa,"NORMAL":na},"indices":ia,"material":mat})
   self.nodes[parent]["mesh"]=len(self.meshes);self.meshes.append({"name":self.nodes[parent]["name"]+" geometry","primitives":prim})
  # Distinct authored in-place clips; limb joints rotate about anatomical pivots.
  clips=[("Idle",3.2,.23,.03),("Move",1.20,1.0,.07),("Feed",2.4,.36,.025),("Rest",3.8,.12,.018),("Alert",1.65,.32,.045),("Flee",.78,1.30,.09),("Social",2.6,.47,.045)]
  for name,dur,mult,bob in clips:
   times=np.linspace(0,dur,17,np.float32);ti=self.data(times,5126,"SCALAR",bounds=True);sam=[];ch=[]
   def track(node,path,values,ty):
    ac=self.data(np.asarray(values,dtype=np.float32),5126,ty);s=len(sam);sam.append({"input":ti,"output":ac,"interpolation":"LINEAR"});ch.append({"sampler":s,"target":{"node":node,"path":path}})
   yy=[];qq=[]
   for t in times:
    a=2*pi*t/dur
    rest=-.075 if name=="Rest" and habitat=="ground" else 0
    yy.append([0,rest+bob*sin(a)*(1 if habitat=="air" else .4),0]);qq.append(quat((1,0,0),(.07 if name=="Feed" else .025)*sin(a)))
   track(self.body,"translation",yy,"VEC3");track(self.body,"rotation",qq,"VEC4")
   for k,axis,amp,phase,role in self.movers:
    vals=[]
    for t in times:
     a=2*pi*t/dur
     if role=="wing":m=mult if name!="Rest" else .05
     elif role=="leg":m=mult if name in ["Move","Flee"] else .08
     elif role=="head":m=mult+(.35 if name=="Feed" else 0)
     else:m=mult
     base=(.12 if name=="Alert" and role=="head" else -.18 if name=="Feed" and role=="head" else 0)
     vals.append(quat(axis,base+amp*m*sin(a+phase)))
    track(k,"rotation",vals,"VEC4")
   self.anim.append({"name":name,"samplers":sam,"channels":ch})
  doc={"asset":{"version":"2.0","generator":"Sync30 WAGORA original procedural sculpt v3","extras":{"id":self.id,"habitat":habitat,"luminous":lum,"animation_note":"Articulated node clips, in place; movement handled by Godot."}},"scene":0,"scenes":[{"nodes":[self.root]}],"nodes":self.nodes,"meshes":self.meshes,"materials":self.materials,"animations":self.anim,"buffers":[{"byteLength":len(self.bin)}],"bufferViews":self.views,"accessors":self.acc,"extensionsUsed":["KHR_materials_emissive_strength"] if any("extensions" in m for m in self.materials) else []}
  j=json.dumps(doc,separators=(",",":"),ensure_ascii=False).encode();j+=b" "*((-len(j))%4);self.bin+=b"\0"*((-len(self.bin))%4)
  path.parent.mkdir(parents=True,exist_ok=True)
  path.write_bytes(struct.pack("<4sII",b"glTF",2,12+8+len(j)+8+len(self.bin))+struct.pack("<I4s",len(j),b"JSON")+j+struct.pack("<I4s",len(self.bin),b"BIN\0")+self.bin)
  return self.tot,len(self.anim),len(self.nodes),len(self.meshes),min_y,max_y
def quadruped(g,kind):
 p=g.body
 if kind=="hare":
  g.ell("Hindquarters",p,(0,.42,.18),(.27,.29,.34),0,ridge=.06);g.ell("Chest",p,(0,.40,-.18),(.22,.24,.28),1)
  h=g.joint("Head",p,(0,.64,-.40),(1,0,0),.19,.4,"head");g.ell("Head",h,(0,0,0),(.22,.21,.23),0);g.ell("Snout",h,(0,-.055,-.17),(.13,.10,.10),1);g.eyes(h,.14,.055,-.16,.071)
  for s in [-1,1]:
   e=g.joint("Leaf ear",h,(s*.10,.16,.03),(0,0,1),s*.17,.5,"tail")
   g.sweep("Ear",e,(0,0,0),[(0,0,0),(s*.05,.21,.04),(s*.075,.39,.09),(s*.03,.52,.11)],[.075,.09,.066,.005],0,12);g.sweep("Inner ear",e,(0,0,-.045),[(0,.04,0),(s*.035,.22,0),(s*.055,.39,.035)],[.045,.055,.003],3,10)
  for s in [-1,1]:
   g.leg(p,s,-.23,.26,.26,.085,False,0 if s==1 else pi)
   g.leg(p,s,.22,.33,.32,.12,False,pi if s==1 else 0)
  g.ell("Short tuft tail",p,(0,.52,.49),(.13,.12,.14),1,ridge=.08)
 elif kind in ("deer","goat"):
  g.ell("Torso",p,(0,.72,.10),(.25,.28,.46),0,ridge=.025)
  g.ell("Chest",p,(0,.79,-.23),(.22,.29,.25),1)
  g.sweep("Neck",p,(0,0,0),[(0,.75,-.26),(0,1.02,-.40),(0,1.19,-.45)],[.19,.16,.14],0,14)
  h=g.joint("Head",p,(0,1.19,-.46),(1,0,0),.23,.15,"head");g.ell("Skull",h,(0,.015,-.055),(.17,.18,.23),0);g.ell("Muzzle",h,(0,-.09,-.22),(.12,.085,.14),1);g.eyes(h,.125,.042,-.16,.055)
  for s in [-1,1]:
   g.sweep("Ear",h,(s*.12,.10,.035),[(0,0,0),(s*.18,.12,.02),(s*.26,.16,.05)],[.06,.07,.005],1)
   if kind=="deer":
    g.sweep("Antler",h,(s*.10,.13,.04),[(0,0,0),(s*.055,.22,.005),(s*.11,.40,.09),(s*.14,.55,.13)],[.045,.038,.023,.004],7)
    for q in range(2):g.sweep("Antler tine",h,(s*(.15+q*.05),.33+q*.16,.07+q*.03),[(0,0,0),(s*.08,.05,-.10),(s*.13,.17,-.15)],[.027,.018,.003],7)
   else:
    points=[(s*(.07+.075*sin(t*pi/2)),.13+.32*t,.02+.12*sin(t*pi*1.35)) for t in np.linspace(0,1,13)]
    g.sweep("Spiral horn",h,(0,0,0),points,[.063*(1-t)+.007 for t in np.linspace(0,1,13)],7,12)
  for s in [-1,1]:
   for i,z in enumerate([-.24,.35]):g.leg(p,s,z,.60,.59,.087,True,(i+(s>0))*pi)
  if kind=="deer":
   for s in [-1,1]:g.spots(p,s*.23,.78,-.13,.052,6)
  else:
   for i in range(11):
    t=i/10;g.ell("Wool lock",p,(.21*sin(i*1.6),.83+.08*cos(i),-.28+.7*t),(.13,.15,.13),1,12,8,.08)
  g.ell("Tail",p,(0,.77,.53),(.09,.10,.18),1)
 elif kind=="flowerfox":
  g.ell("Body",p,(0,.44,.10),(.23,.25,.44),0,ridge=.03)
  h=g.joint("Head",p,(0,.64,-.35),(1,0,0),.22,.7,"head")
  g.ell("Head",h,(0,0,0),(.23,.22,.24),0);g.sweep("Muzzle",h,(0,-.06,-.12),[(0,0,0),(0,-.03,-.12),(0,-.045,-.23)],[.13,.095,.03],1,14);g.eyes(h,.15,.045,-.16,.074)
  for s in [-1,1]:
   g.sweep("Leaf ear",h,(s*.12,.13,.04),[(0,0,0),(s*.07,.16,0),(s*.15,.30,-.04)],[.07,.10,.004],6,12)
  for i in range(8):
   a=2*pi*i/8;g.sweep("Petal collar",p,(.18*cos(a),.56+.16*sin(a),-.25),[(0,0,0),(.15*cos(a),.14*sin(a),-.04),(.24*cos(a),.18*sin(a),.035)],[.045,.10,.004],3,12)
  for s in [-1,1]:
   g.leg(p,s,-.22,.35,.34,.085,False,0 if s==1 else pi);g.leg(p,s,.26,.35,.34,.105,False,pi if s==1 else 0)
  g.tail(p,(0,.52,.48),.82,"leaf")
 elif kind=="lizard":
  g.ell("Long body",p,(0,.24,.12),(.25,.17,.48),0,ridge=.07)
  h=g.joint("Head",p,(0,.29,-.40),(1,0,0),.14,.4,"head");g.ell("Head",h,(0,-.02,-.08),(.20,.15,.24),0);g.eyes(h,.145,.05,-.17,.058)
  for s in [-1,1]:
   for i,z in enumerate([-.24,.27]):
    j=g.joint("Splayed leg",p,(s*.19,.22,z),(0,1,0),s*.38,(i+(s>0))*pi,"leg")
    g.sweep("Leg",j,(0,0,0),[(0,0,0),(s*.21,-.055,.035),(s*.28,-.20,-.06)],[.09,.075,.043],0)
    for q in [-1,0,1]:g.sweep("Toe",j,(s*.27,-.20,-.06),[(0,0,0),(s*.08,0,-.04+q*.045),(s*.14,0,-.085+q*.065)],[.025,.02,.004],1,8)
  for i in range(9):g.sweep("Basalt crest",p,(0,.38,-.27+i*.09),[(0,0,0),(0,.10,.02),(0,.15,.07)],[.045,.06,.008],2,8)
  g.tail(p,(0,.24,.51),.94)
 elif kind=="armadillo":
  g.ell("Body",p,(0,.35,.10),(.27,.29,.43),0,ridge=.06)
  for i in range(7):
   z=-.21+i*.103;g.ell("Armor plate",p,(0,.44,z),(.32,.23,.09),2 if i%2 else 1,22,10,.08)
  h=g.joint("Head",p,(0,.28,-.39),(1,0,0),.19,.6,"head")
  g.sweep("Muzzle",h,(0,0,0),[(0,0,0),(0,-.035,-.12),(0,-.05,-.25)],[.17,.11,.025],0,14);g.eyes(h,.11,.04,-.11,.048)
  for s in [-1,1]:
   g.sweep("Ear",h,(s*.12,.1,.02),[(0,0,0),(s*.06,.10,.03),(s*.08,.16,.04)],[.045,.051,.003],1)
   for i,z in enumerate([-.19,.28]):g.leg(p,s,z,.26,.26,.095,False,(i+(s>0))*pi)
  g.tail(p,(0,.28,.48),.48)
 elif kind=="turtle":
  g.ell("Lower shell",p,(0,.28,.05),(.39,.15,.49),1);g.ell("Dome shell",p,(0,.41,.05),(.38,.28,.48),0,ridge=.07)
  # geometric scutes around shell
  for i in range(3):
   for j in range(6):
    a=2*pi*j/6+i*.4;r=.13+i*.08
    xx=r*cos(a);zz=r*sin(a)*1.25;yy=.64-.15*(r/.35)**2
    g.ell("Scute",p,(xx,yy,zz),(.075,.025,.089),2 if j%2 else 3,10,6,.05)
  h=g.joint("Head",p,(0,.30,-.49),(1,0,0),.16,.3,"head");g.ell("Neck",h,(0,0,-.07),(.10,.10,.18),0);g.ell("Head",h,(0,.02,-.20),(.15,.13,.16),0);g.eyes(h,.095,.06,-.27,.048)
  for s in [-1,1]:
   for i,z in enumerate([-.26,.30]):
    j=g.joint("Flipper",p,(s*.30,.23,z),(0,1,0),s*.43,(i+(s>0))*pi,"leg");g.sweep("Paddle",j,(0,0,0),[(0,0,0),(s*.16,-.075,.03),(s*.30,-.15,.18)],[.095,.12,.015],0,12)
  g.sweep("Tail",p,(0,.22,.48),[(0,0,0),(0,0,.08),(0,.02,.18)],[.08,.04,.004],0)
def flying(g,kind):
 p=g.body
 if kind in ["moth","dragonfly","beetle"]:
  y=.20 if kind=="beetle" else .0
  g.ell("Thorax",p,(0,y,-.04),(.16,.18,.22),0,ridge=.05);g.ell("Abdomen",p,(0,y,.27),(.17,.16,.34 if kind!="dragonfly" else .60),2 if kind=="beetle" else 0,ridge=.04)
  for i in range(6 if kind=="dragonfly" else 4):
   z=.15+i*(.16 if kind=="dragonfly" else .10)
   g.ell("Luminous segment",p,(0,y+.105,z),(.13,.06,.061),3,16,8)
  h=g.joint("Head",p,(0,y,-.31),(1,0,0),.16,.3,"head");g.ell("Head",h,(0,0,0),(.17,.145,.15),0);g.eyes(h,.122,.028,-.095,.068)
  for s in [-1,1]:
   g.sweep("Antenna",h,(s*.065,.10,-.01),[(0,0,0),(s*.10,.16,-.06),(s*.19,.27,-.10),(s*.24,.34,-.09)],[.024,.019,.012,.008],7,8)
   g.ell("Antenna lantern",h,(s*.30,.44,-.10),(.028,)*3,3,10,7)
   for i in range(3):
    j=g.joint("Leg",p,(s*.095,y-.06,-.13+i*.16),(0,1,0),s*.45,(i+(s>0))*pi,"leg")
    g.sweep("Insect leg",j,(0,0,0),[(0,0,0),(s*.16,-.07,-.04),(s*.26,-.16,.07),(s*.29,-.19,.14)],[.031,.029,.016,.006],2,8)
  if kind=="beetle":
   for s in [-1,1]:
    j=g.joint("Elytron",p,(s*.07,y+.10,.10),(0,0,1),s*.12,.2,"wing")
    g.ell("Elytron shell",j,(s*.073,.04,.15),(.135,.115,.30),2,ridge=.045)
    for i in range(3):g.ell("Elytron window",j,(s*.13,.11,.06+i*.125),(.045,.018,.035),3,12,7)
  else:g.wingpair(p,y+.06,-.12,1.00 if kind=="moth" else .75,.48 if kind=="moth" else .22,n=2)
 elif kind in ["bird","owl"]:
  owl=kind=="owl";g.ell("Body",p,(0,0,.11),(.22,.28,.40),0,ridge=.055)
  g.ell("Breast",p,(0,-.10,-.10),(.20,.21,.24),1)
  h=g.joint("Head",p,(0,.26,-.25),(0,1,0),.31,.45,"head")
  g.ell("Head",h,(0,0,0),(.25 if owl else .19,.23,.22),0)
  if owl:
   for s in [-1,1]:g.ell("Facial disk",h,(s*.105,0,-.15),(.13,.15,.075),1)
   g.eyes(h,.11,.02,-.216,.066)
  else:g.eyes(h,.125,.012,-.13,.058)
  g.sweep("Beak",h,(0,-.055,-.14),[(0,0,0),(0,-.02,-.09),(0,-.045,-.18)],[.065,.044,.006],7,12)
  for s in [-1,1]:
   g.sweep("Crest",h,(s*.09,.16,.04),[(0,0,0),(s*.08,.15,.025),(s*.10,.21,.12)],[.048,.060,.005],3,10)
  g.wingpair(p,.08,-.02,1.0 if owl else .92,.42,feathers=True)
  tail=g.joint("Fan tail",p,(0,-.01,.36),(1,0,0),.22,.7,"tail")
  for i in range(-2,3):g.sweep("Tail feather",tail,(0,0,0),[(0,0,0),(i*.065,.01,.25),(i*.11,.055,.52)],[.05,.072,.005],3 if i%2 else 1)
  for s in [-1,1]:
   j=g.joint("Talon",p,(s*.11,-.20,.05),(1,0,0),.20,.6,"leg");g.sweep("Leg",j,(0,0,0),[(0,0,0),(0,-.10,.04),(0,-.18,-.025)],[.04,.031,.023],7)
   for i in [-1,0,1]:g.sweep("Toe",j,(0,-.18,-.025),[(0,0,0),(i*.034,-.01,-.05),(i*.052,-.035,-.085)],[.018,.015,.003],7,7)
 elif kind in ["ray","fish","glider"]:
  gl=kind=="glider";fish=kind=="fish";g.ell("Body",p,(0,0,.05),(.24 if fish else .28,.22 if gl else .14,.48),0,ridge=.04)
  g.ell("Belly",p,(0,-.075,.02),(.18,.10,.38),1)
  h=g.joint("Head",p,(0,.02,-.37),(1,0,0),.12,.6,"head")
  g.ell("Face",h,(0,0,-.03),(.20,.17,.20),0);g.eyes(h,.14,.035,-.125,.065)
  if gl:
   for s in [-1,1]:g.ell("Rounded ear",h,(s*.14,.15,.025),(.08,.095,.045),1)
  g.wingpair(p,0,-.02,.92 if not fish else .47,.44 if not fish else .32,"wing",1)
  j=g.joint("Tail base",p,(0,0,.43),(0,1,0),.48,.65,"tail")
  g.sweep("Tail",j,(0,0,0),[(0,0,0),(0,.025,.25),(0,.04,.52),(0,.03,.65)],[.085,.06,.027,.009],0,12)
  if fish:
   for s in [-1,1]:g.sweep("Crescent caudal fin",j,(0,.02,.40),[(0,0,0),(s*.17,.025,.17),(s*.29,.045,.09)],[.045,.11,.008],6,12)
  elif gl:g.ell("Tail tuft",j,(0,.02,.53),(.09,.075,.20),1)
  else:
   for i in range(6):g.ell("Crystal inlay",p,(0,.14,-.27+i*.11),(.043,.043,.045),3,12,8)
 elif kind in ["jelly","spectre","star"]:
  if kind=="jelly":
   g.ell("Jelly bell",p,(0,.18,0),(.42,.27,.39),6,28,15,.07)
   g.ell("Inner glow",p,(0,.10,0),(.27,.15,.26),3,24,12)
   g.eyes(p,.15,.145,-.31,.062)
   for i in range(8):
    a=i*2*pi/8;j=g.joint("Ribbon",p,(.28*cos(a),.02,.28*sin(a)),(cos(a),0,sin(a)),.3,i*.6,"tail")
    points=[(.045*sin(t*5+i),-.62*t,.06*cos(t*5+i)) for t in np.linspace(0,1,12)]
    g.sweep("Tentacle",j,(0,0,0),points,[.043*(1-t)+.007 for t in np.linspace(0,1,12)],3 if i%2==0 else 6,10)
   # lift body into positive as air habitat origin anchored above terrain
  elif kind=="spectre":
   g.ell("Ghost body",p,(0,.06,.04),(.28,.28,.34),0,ridge=.065)
   h=g.joint("Mask",p,(0,.12,-.22),(0,1,0),.2,.4,"head");g.ell("Mask",h,(0,0,-.085),(.23,.21,.13),1);g.eyes(h,.135,.015,-.185,.06)
   for s in [-1,1]:g.sweep("Mask ear",h,(s*.115,.13,.035),[(0,0,0),(s*.06,.14,0),(s*.12,.29,.07)],[.07,.08,.005],3)
   for i in range(3):
    j=g.joint("Spectral ribbon",p,((i-1)*.16,-.07,.23),(0,1,0),.35,i*.7,"tail")
    g.sweep("Ribbon",j,(0,0,0),[((i-1)*t*.19,-.23*t+.045*sin(t*7),.70*t) for t in np.linspace(0,1,11)],[.11*(1-t)+.005 for t in np.linspace(0,1,11)],3 if i==1 else 6,12)
  else:
   g.ell("Star core",p,(0,0,0),(.25,.25,.22),3,26,13)
   g.ell("Face",p,(0,0,-.17),(.18,.17,.08),1);g.eyes(p,.088,.035,-.24,.043)
   for i in range(5):
    a=2*pi*i/5+pi/2;j=g.joint("Star lobe",p,(.17*cos(a),.17*sin(a),.015),(0,0,1),.18,i*.6,"tail")
    g.sweep("Lobe",j,(0,0,0),[(0,0,0),(.15*cos(a),.15*sin(a),.04),(.31*cos(a),.31*sin(a),.08)],[.10,.13,.012],6,14)
    g.ell("Luminous tip",j,(.30*cos(a),.30*sin(a),.08),(.034,)*3,3,12,7)
 elif kind=="crawler":
  g.ell("Body",p,(0,.25,.02),(.34,.20,.43),0,ridge=.07)
  for i in range(5):g.ell("Carapace segment",p,(0,.35,-.24+i*.13),(.36,.14,.105),2 if i%2 else 1,ridge=.045)
  for s in [-1,1]:
   g.ell("Eye",p,(s*.20,.33,-.36),(.055,.058,.055),4)
   for i in range(6):
    j=g.joint("Walking leg",p,(s*.25,.20,-.28+i*.115),(0,1,0),s*.43,(i+(s>0))*pi,"leg")
    g.sweep("Jointed leg",j,(0,0,0),[(0,0,0),(s*.15,.035,.01),(s*.26,-.09,.03),(s*.36,-.195,.12)],[.045,.048,.032,.011],7,9)
   j=g.joint("Pincer",p,(s*.24,.20,-.31),(0,1,0),s*.25,.2,"tail")
   for a in [-1,1]:g.sweep("Claw",j,(0,0,0),[(0,0,0),(s*.1,.05,-.15),(s*.17+a*.06,.02,-.26),(s*.12+a*.05,0,-.34)],[.085,.06,.043,.006],1,10)
 elif kind=="snail":
  g.ell("Foot",p,(0,.10,.05),(.24,.09,.46),0,ridge=.03)
  g.ell("Mantle",p,(0,.21,.12),(.25,.15,.35),1)
  pts=[];r=[]
  for t in np.linspace(0,1,70):
   a=t*3.4*pi;rad=.29*(1-t)+.03;pts.append([rad*cos(a),.43+rad*sin(a),.13+.12*t]);r.append(.12*(1-t)+.027)
  g.sweep("Spiral shell",p,(0,0,0),pts,r,2,14)
  g.ell("Shell base",p,(0,.40,.13),(.31,.30,.34),0,ridge=.045)
  # counter-relief coil visible on either side
  for s in [-1,1]:
   pts=[(s*(.25+.06*sin(t*pi)),.43+(.24*(1-t)+.02)*sin(2.5*pi*t),.15+(.24*(1-t)+.02)*cos(2.5*pi*t)) for t in np.linspace(0,1,45)]
   g.sweep("Shell spiral relief",p,(0,0,0),pts,[.018]*len(pts),1,8)
  h=g.joint("Head",p,(0,.20,-.31),(1,0,0),.17,.6,"head");g.ell("Head",h,(0,0,-.06),(.17,.13,.15),0)
  for s in [-1,1]:
   j=g.joint("Eye stalk",h,(s*.08,.07,-.08),(0,0,1),s*.15,.3,"tail");g.sweep("Feelers",j,(0,0,0),[(0,0,0),(s*.07,.13,-.04),(s*.10,.24,-.065)],[.025,.021,.014],0,9);g.ell("Eye",j,(s*.10,.24,-.065),(.042,)*3,4,12,7)
def main():
 registry=[]
 for id,chapter,name,kind,base,accent,lum,hab,temper,desc in SPEC:
  g=GLB(id,name,base,accent,lum,kind)
  if kind in ["hare","deer","goat","flowerfox","lizard","armadillo","turtle"]:quadruped(g,kind)
  else:flying(g,kind)
  folder=FOLDERS[chapter-1];filename=f"WAGORA-{id}-{name}-animated.glb";path=ROOT/"glb"/folder/filename
  tr,anim,nodes,meshes,min_y,max_y=g.finish(path,hab,lum)
  record=dict(id=id,chapter=chapter,name=name,kind=kind,luminous=lum,habitat=hab,temperament=temper,description=desc,accent=accent,file=str(path.relative_to(ROOT)),repo_path=f"assets/glb/fauna/{folder}/{filename}",bytes=path.stat().st_size,sha256=hashlib.sha256(path.read_bytes()).hexdigest(),triangles=tr,clips=anim,articulated_nodes=nodes,meshes=meshes,min_y=round(min_y,4),max_y=round(max_y,4),animations=["Idle","Move","Feed","Rest","Alert","Flee","Social"])
  registry.append(record);print(id,name,tr,anim,path.stat().st_size,flush=True)
 (ROOT/"Registre-WAGORA-Lot03-Faune.json").write_text(json.dumps(registry,ensure_ascii=False,indent=2))
if __name__=="__main__":main()
