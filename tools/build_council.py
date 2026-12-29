import os,sys,math,random
import bpy,numpy as np
from mathutils import Vector,Quaternion,Matrix
from math import sin,cos,pi,sqrt
sys.path.insert(0,os.path.dirname(__file__))
import build_characters as C
OUT=os.environ.get('WAGORA_COUNCIL_OUTPUT',os.path.join(os.getcwd(),'exports','council'))
REF=os.environ.get('WAGORA_COUNCIL_REFS',os.path.join(os.getcwd(),'reference','council'))
os.makedirs(OUT,exist_ok=True)
P=[
 dict(name='Veyran',ref='849f7000-0019-4eb5-bce5-d6a80a40dc3d',height=1.89,width=.99,belly=1.0,skin=(.39,.23,.145),hair=(.40,.41,.42),coat=(.047,.048,.054),accent=(.61,.39,.13),vest=(.70,.63,.49),length=.35,head=(511,170,130,111,83,47,13),eyes=(487,536),nose=515,mouth=514,half=60,hairtype='swept',beard=True),
 dict(name='Dorian-Vale',ref='0a4fcd6e-3f38-4016-9332-495a52186917',height=1.84,width=.91,belly=.89,skin=(.48,.30,.20),hair=(.063,.052,.045),coat=(.64,.61,.53),accent=(.04,.36,.43),vest=(.055,.061,.071),length=.37,head=(516,182,152,134,106,65,17),eyes=(493,541),nose=521,mouth=520,half=59,hairtype='wave',beard=False),
 dict(name='Sareth',ref='75fdee64-0de8-473d-af18-838ed6b64778',height=1.92,width=1.20,belly=1.04,skin=(.19,.084,.045),hair=(.024,.018,.014),coat=(.045,.049,.054),accent=(.26,.035,.064),vest=(.088,.078,.073),length=.55,head=(514,174,128,110,83,34,17),eyes=(490,539),nose=518,mouth=520,half=59,hairtype='short',beard=True),
 dict(name='Odran',ref='e9b664b5-a431-48fe-8921-13ff4df8219b',height=1.76,width=1.19,belly=1.40,skin=(.54,.32,.22),hair=(.18,.082,.047),coat=(.026,.105,.093),accent=(.62,.39,.15),vest=(.69,.54,.35),length=.46,head=(516,200,138,115,91,53,8),eyes=(492,547),nose=528,mouth=525,half=64,hairtype='wave',beard=True),
 dict(name='Malken',ref='c22c0b74-90e4-4a7e-87cd-2f3cde80b81b',height=1.81,width=.95,belly=.95,skin=(.35,.195,.112),hair=(.037,.028,.025),coat=(.073,.078,.11),accent=(.20,.06,.29),vest=(.087,.082,.115),length=.76,head=(517,211,175,153,124,80,17),eyes=(507,556),nose=532,mouth=534,half=58,hairtype='undercut',beard=False)
]
V=Vector
def smoothstep(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def ga(x,c,w):return math.exp(-((x-c)/w)**2)
def rgbmul(c,k):return tuple(min(1,a*k) for a in c)
def addmat(name,c,rough=.6,metal=0,tex=None,emit=None):
 m=C.mat(name,c,rough,metal,emit,.7 if emit else 0)
 if tex:C.texture_detail(m,tex)
 return m
class Human:
 def __init__(self,p):
  C.reset(); C.S=1.0;self.p=p;self.name=p['name'];self.s=p['height']/1.80;self.w=p['width'];self.b=p['belly'];self.bones=[];self.parts=[];self.morph=None
  for k,c,r,m,t in [('Skin',p['skin'],.57,0,None),('Hair',p['hair'],.52,0,None),('HairLight',rgbmul(p['hair'],1.32),.58,0,None),('HairDark',rgbmul(p['hair'],.62),.65,0,None),('Coat',p['coat'],.70,0,'fabric'),('CoatTrim',p['accent'],.48,.13,'fabric'),('Lining',rgbmul(p['coat'],.54),.67,0,'fabric'),('Vest',p['vest'],.56,.0,'fabric'),('Pants',(.033,.035,.041),.75,0,'fabric'),('Boot',(.024,.024,.027),.40,0,'leather'),('Gold',(.64,.36,.12),.29,.82,None),('Silver',(.55,.58,.60),.32,.82,None),('Button',(.20,.15,.105),.31,.68,None),('White',(.67,.64,.59),.34,0,None),('Iris',(.12,.082,.046),.29,0,None),('Pupil',(.008,.009,.012),.32,0,None),('Mouth',(.08,.017,.016),.63,0,None)]:
   setattr(self,k,addmat(self.name+'_'+k,c,r,m,t))
  self.Glass=addmat(self.name+'_Lens',(.74,.87,.92),.20,.15)
  self.Light=addmat(self.name+'_Cyan',(.03,.25,.35),.28,.2,emit=(.02,.65,.9))
  h=.94;sh=1.46; self.B('Root',(0,0,0),(0,0,.14));self.B('Pelvis',(0,0,h),(0,0,1.05),'Root');self.B('Spine',(0,0,1.05),(0,0,1.22),'Pelvis');self.B('Chest',(0,0,1.22),(0,0,sh),'Spine');self.B('Neck',(0,0,sh),(0,0,1.575),'Chest');self.B('Head',(0,0,1.575),(0,0,1.78),'Neck');self.B('Jaw',(0,-.015,1.625),(0,-.08,1.586),'Head')
  for sign,side in [(-1,'L'),(1,'R')]:
   shoulder=(sign*.190*self.w,0,1.45);elbow=(sign*.275*self.w,-.006,1.18);wrist=(sign*.322*self.w,-.015,.96);hand=(sign*.342*self.w,-.026,.89)
   self.B('Clavicle.'+side,(sign*.045,0,1.44),shoulder,'Chest');self.B('UpperArm.'+side,shoulder,elbow,'Clavicle.'+side);self.B('Forearm.'+side,elbow,wrist,'UpperArm.'+side);self.B('Hand.'+side,wrist,hand,'Forearm.'+side)
   for i,x in enumerate([-.024,-.008,.009,.024]):
    px=hand[0]+x; l=[.061,.071,.066,.052][i]
    a=(px,-.030,.896);b=(px+sign*.003,-.041,.896-l*.53);c=(px+sign*.002,-.053,.896-l)
    self.B('Finger%d_1.%s'%(i,side),a,b,'Hand.'+side);self.B('Finger%d_2.%s'%(i,side),b,c,'Finger%d_1.%s'%(i,side))
   a=(hand[0]-sign*.028,-.041,.93);b=(hand[0]-sign*.045,-.06,.899);c=(hand[0]-sign*.044,-.074,.878)
   self.B('Thumb_1.'+side,a,b,'Hand.'+side);self.B('Thumb_2.'+side,b,c,'Thumb_1.'+side)
   hip=(sign*.099*self.w,0,.95);knee=(sign*.104*self.w,-.009,.51);ankle=(sign*.108*self.w,0,.105);toe=(sign*.108*self.w,-.14,.045)
   self.B('Thigh.'+side,hip,knee,'Pelvis');self.B('Shin.'+side,knee,ankle,'Thigh.'+side);self.B('Foot.'+side,ankle,toe,'Shin.'+side);self.B('Toe.'+side,toe,(toe[0],-.19,.044),'Foot.'+side)
   self.B('Coat.'+side,(sign*.115*self.w,0,.99),(sign*.14*self.w,.02,p['length']),'Pelvis')
  self.B('Socket_Dialogue',(0,-.10,1.67),(0,-.13,1.67),'Head')
  self.rig=C.rig_make(self.name,self.bones)
 def B(self,n,a,b,p=None): self.bones.append((n,tuple(V(a)*self.s),tuple(V(b)*self.s),p))
 def mesh(self,name,verts,faces,mats,weights,uv=None,ids=None,smooth=True):
  me=bpy.data.meshes.new(name);me.from_pydata([tuple(V(v)*self.s) for v in verts],[],faces);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
  for m in mats:me.materials.append(m)
  if ids:
   for q,i in zip(me.polygons,ids):q.material_index=i
  u=me.uv_layers.new(name='UVMap')
  for f in me.polygons:
   f.use_smooth=smooth
   n=f.normal; ax=max(range(3),key=lambda d:abs(n[d]));ax1=(ax+1)%3;ax2=(ax+2)%3
   for li in f.loop_indices:
    vi=me.loops[li].vertex_index
    if uv:
     uu,vv=uv[vi]; # fix seam for faces with both 0 and ~1
     if uu<.05 and any(uv[me.loops[j].vertex_index][0]>.95 for j in f.loop_indices):uu+=1
     u.data[li].uv=(uu,vv)
    else:
     co=me.vertices[vi].co/self.s;u.data[li].uv=(co[ax1]*10,co[ax2]*10)
  gs={}
  if isinstance(weights,str):weights=[{weights:1}]*len(verts)
  for i,ww in enumerate(weights):
   for b,v in ww.items():
    if v<.0001:continue
    if b not in gs:gs[b]=o.vertex_groups.new(name=b)
    gs[b].add([i],v,'REPLACE')
  mod=o.modifiers.new('Skin','ARMATURE');mod.object=self.rig; o.parent=self.rig;self.parts.append(o)
  return o
 def orb(self,name,pos,r,mat,bone,seg=36,rings=20):
  C.S=self.s;o=C.orb(name,pos,r,mat,bone,segments=seg,rings=rings);C.S=1;mod=o.modifiers.new('Skin','ARMATURE');mod.object=self.rig;o.parent=self.rig;self.parts.append(o);return o
 def tube(self,name,pts,rs,mat,bone,sides=12):
  C.S=self.s;o=C.tube(name,pts,rs,mat,bone,sides);C.S=1;mod=o.modifiers.new('Skin','ARMATURE');mod.object=self.rig;o.parent=self.rig;self.parts.append(o);return o
 def bodyw(self,z):
  a=smoothstep(.99,1.12,z);b=smoothstep(1.16,1.32,z)
  return {'Pelvis':1-a,'Spine':a*(1-b),'Chest':a*b}
 def rings(self,name,rows,mat,weight,seg=64,ang=(-pi,pi),cap=True,fold=.0):
  # rows: z,x center,y center,width radius,depth radius
  vs=[];ws=[];uv=[];fs=[]
  closed=abs(ang[1]-ang[0]-2*pi)<1e-4; N=seg if closed else seg+1
  for j,(z,x,y,rx,ry) in enumerate(rows):
   for i in range(N):
    a=ang[0]+(ang[1]-ang[0])*i/seg
    wrinkle=1+fold*(.5*sin(a*7+z*38)+.3*cos(a*13-z*35)+.2*sin(a*21+z*51))
    v=(x+sin(a)*rx*wrinkle,y-cos(a)*ry*wrinkle,z);vs.append(v);ws.append(weight(v));uv.append((i/seg,z*6))
  for j in range(len(rows)-1):
   for i in range(seg):
    k=(i+1)%N
    fs.append((j*N+i,j*N+k,(j+1)*N+k,(j+1)*N+i))
  if cap and closed: fs+=[tuple(reversed(range(N))),tuple((len(rows)-1)*N+i for i in range(N))]
  return self.mesh(name,vs,fs,[mat],ws,uv)
 def limb(self,name,points,radii,mat,weights,seg=32,fold=.019):
  vs=[];fs=[];uv=[];ww=[]
  for j,p in enumerate(points):
   p=V(p);d=V(points[min(j+1,len(points)-1)])-V(points[max(j-1,0)]);u,v,n=C.basis(d,(0,1,0))
   rr=radii[j];rx,ry=(rr,rr) if isinstance(rr,(int,float)) else rr
   for i in range(seg):
    a=i*2*pi/seg;rrr=1+fold*(sin(a*6+j*.92)+.3*cos(a*12-j*.65));q=p+u*(rx*cos(a)*rrr)+v*(ry*sin(a)*rrr);vs.append(q);ww.append(weights[j]);uv.append((i/seg,j/len(points)*3))
  for j in range(len(points)-1):
   for i in range(seg):fs.append((j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i))
  fs+=[tuple(reversed(range(seg))),tuple((len(points)-1)*seg+i for i in range(seg))]
  return self.mesh(name,vs,fs,[mat],ww,uv)
 def shell_pt(self,z,a,rx,ry,cy=0): return (sin(a)*rx,cy-cos(a)*ry,z)
 def garments(self):
  w,b=self.w,self.b
  rows=[(.908,0,0,.145*w,.105*b),(.95,0,0,.158*w,.114*b),(1.00,0,-.004,.149*w,.119*b),(1.06,0,-.008,.147*w,.123*b),(1.12,0,-.006,.151*w,.125*b),(1.19,0,-.002,.164*w,.123*b),(1.27,0,0,.181*w,.116*b),(1.34,0,0,.184*w,.108*b),(1.42,0,0,.189*w,.097*b),(1.46,0,.005,.180*w,.085),(1.49,0,.005,.12*w,.073),(1.51,0,0,.064,.057)]
  self.rings('Tailored vest',rows,self.Vest,lambda v:self.bodyw(v[2]),72,fold=.018)
  # open-front overcoat, double lapel geometry, collar and seams
  coatrows=[(z,x,y,max(rx+.017,(.195*w)*(1-smoothstep(.99,1.10,z))),ry+.018) for z,x,y,rx,ry in rows]
  low=self.p['length']; skirt=[(low,0,.018,.203*w,.164*b),(low+.045,0,.017,.203*w,.164*b),(.5*(low+.93),0,.012,.198*w,.156*b),(.9,0,.003,.199*w,.151*b),(.97,0,0,.194*w,.142*b)]
  if low>.70:skirt=[(low,0,.025,.176*w,.14*b),(low+.03,0,.015,.176*w,.14*b),(.9,0,.005,.197*w,.148*b),(.97,0,0,.194*w,.142*b)]
  allr=skirt+coatrows[2:]
  def coatw(v):
   z=v[2];s='L' if v[0]<0 else 'R';t=1-smoothstep(.87,1.035,z)
   out={k:a*(1-t) for k,a in self.bodyw(z).items()};out['Coat.'+s]=t;return out
  self.rings('Open long coat',allr,self.Coat,coatw,88,ang=(.56,2*pi-.56),cap=False,fold=.032)
  inner=[(z-.002,x,y,rx-.006,ry-.006) for z,x,y,rx,ry in allr]
  self.rings('Visible inner lining',inner,self.Lining,coatw,64,ang=(.54,2*pi-.54),cap=False,fold=.025)
  for s,a in [('R',.56),('L',-.56)]:
   pts=[self.shell_pt(z,a,rx+.002,ry+.003,y) for z,x,y,rx,ry in allr];rr=[.0044 if self.name in ['Veyran','Odran'] else .0033]*len(pts)
   # tapered piping weighted along lower coat
   self.limb('Tailored coat edging '+s,pts,rr,self.CoatTrim,[coatw(v) for v in pts],12,0)
   pts2=[self.shell_pt(z,a+(0.13 if a>0 else -.13),rx+.004,ry+.005,y) for z,x,y,rx,ry in allr]
   self.limb('Parallel seam '+s,pts2,[.0015]*len(pts2),self.Gold,[coatw(v) for v in pts2],8,0)
   # triangular chest lapels
   sg=1 if s=='R' else -1
   pp=[(sg*.040,-.100,1.51),(sg*.105*w,-.102,1.46),(sg*.155*w,-.105,1.37),(sg*.075*w,-.138,1.15),(sg*.052*w,-.139,1.32),(sg*.025,-.091,1.48)]
   self.mesh('Sculpted lapel '+s,pp,[(0,1,2,3,4,5)],[self.Lining],[self.bodyw(v[2]) for v in pp],smooth=False)
   self.limb('Lapels trim '+s,pp+[pp[0]],[.003]*7,self.Gold,[self.bodyw(v[2]) for v in pp+[pp[0]]],9,0)
  # tall standing collar and inner shirt neck
  self.rings('High collar',[(1.475,0,0,.090,.073),(1.54,0,0,.068,.063),(1.575,0,.002,.065,.060)],self.Coat,lambda v:{'Chest':.35,'Neck':.65},48,ang=(.48,2*pi-.48),cap=False)
  self.rings('Ivory inner collar',[(1.48,0,0,.064,.055),(1.556,0,0,.056,.053)],self.Vest,lambda v:{'Neck':1},48)
  self.rings('Neck skin',[(1.51,0,0,.051,.046),(1.57,0,-.004,.049,.046),(1.625,0,-.003,.060,.052)],self.Skin,lambda v:{'Neck':1-smoothstep(1.57,1.62,v[2]),'Head':smoothstep(1.57,1.62,v[2])},48)
  # buttons & pentagonal insignia
  for k in range(5):
   z=1.07+k*.066; self.orb('Vest metal button',(0,-(.127*b+.012),z),(.0065,.0036,.0065),self.Gold,'Spine' if z<1.22 else 'Chest',16,10)
  center=V((.037,-.097,1.468));vs=[]
  for dep in [0,-.007]:
   for i in range(5):
    ang=2*pi*i/5;vs.append(center+V((sin(ang)*.014,dep,cos(ang)*.014)))
  self.mesh('Council pentagon brooch',vs,[(0,1,2,3,4),(9,8,7,6,5)]+[(i,(i+1)%5,(i+1)%5+5,i+5) for i in range(5)],[self.Gold],'Chest',smooth=False)
  self.orb('Insignia center',(center.x,center.y-.009,center.z),(.006,.002,.006),self.Lining,'Chest',16,8)
  for sg,side in [(-1,'L'),(1,'R')]:
   sh=V((sg*.19*w,0,1.45));el=V((sg*.275*w,-.006,1.18));wr=V((sg*.322*w,-.015,.96))
   pts=[sh+V((0,0,.032)),sh,sh.lerp(el,.22),sh.lerp(el,.52),sh.lerp(el,.82),el,el.lerp(wr,.18),el.lerp(wr,.43),el.lerp(wr,.76),wr]
   arm='UpperArm.'+side;fore='Forearm.'+side
   rad=[(.042*w,.052*w),(.066*w,.065*w),(.063*w,.057*w),(.052*w,.052*w),(.042*w,.047*w),(.037*w,.043*w),(.042*w,.045*w),(.045*w,.043*w),(.035*w,.035*w),(.030*w,.031*w)]
   self.limb('Sculpted sleeve '+side,pts,rad,self.Coat,[{arm:1}]*4+[{arm:.86,fore:.14},{arm:.5,fore:.5},{arm:.14,fore:.86}]+[{fore:1}]*3,40)
   for f in [.88,.95]:
    a=el.lerp(wr,f); d=(wr-el).normalized();self.limb('Cuff piping '+side,[a-d*.003,a+d*.003],[.034*w,.034*w],self.CoatTrim,[{fore:1}]*2,32,0)
   # shoulder panel and epaulet
   if self.name=='Sareth':
    self.orb('Structured shoulder plate '+side,tuple(sh+V((sg*.018,0,.006))),(.073,.069,.061),self.Lining,arm,32,20)
   else:
    self.tube('Shoulder seam '+side,[(sg*.06,-.061,1.477),(sg*.13*w,-.085,1.475),(sg*.20*w,-.056,1.454)], [.003]*3,self.Gold,'Chest')
   # anatomically separated hands and fingers with knuckles
   h=V((sg*.342*w,-.026,.912));self.orb('Hand palm '+side,h,(.034,.022,.045),self.Skin,'Hand.'+side,32,20)
   for i,x in enumerate([-.024,-.008,.009,.024]):
    px=sg*.342*w+x;l=[.061,.071,.066,.052][i]
    a=V((px,-.030,.896));q=V((px+sg*.003,-.041,.896-l*.53));c=V((px+sg*.002,-.053,.896-l))
    self.limb('Finger %d %s'%(i,side),[a,a.lerp(q,.55),q,q.lerp(c,.52),c,c+V((0,-.001,-.002))],[.0084,.008,.0076,.0066,.0051,.002],self.Skin,[{'Finger%d_1.%s'%(i,side):1}]*2+[{'Finger%d_1.%s'%(i,side):.5,'Finger%d_2.%s'%(i,side):.5}]+[{'Finger%d_2.%s'%(i,side):1}]*3,14,0)
   a=V((sg*.342*w-sg*.028,-.041,.93));q=V((sg*.342*w-sg*.045,-.06,.899));c=V((sg*.342*w-sg*.044,-.074,.878))
   self.limb('Thumb '+side,[a,a.lerp(q,.55),q,q.lerp(c,.55),c],[.012,.011,.010,.008,.004],self.Skin,[{'Thumb_1.'+side:1}]*2+[{'Thumb_1.'+side:.5,'Thumb_2.'+side:.5}]+[{'Thumb_2.'+side:1}]*2,16,0)
   if self.name=='Sareth':self.orb('Fingerless glove '+side,h+V((0,.005,.011)),(.035,.024,.032),self.Boot,'Hand.'+side)
   # legs with continuous blended knee deformations
   x=sg*.099*w;th='Thigh.'+side;kn='Shin.'+side;ft='Foot.'+side
   legrows=[(.97,x,0,.080*w,.088*b),(.93,x,0,.087*w,.091*b),(.86,x,0,.077*w,.079*b),(.78,x,-.003,.070*w,.069*b),(.69,sg*.102*w,-.010,.061*w,.055),(.57,sg*.104*w,-.011,.052*w,.049),(.51,sg*.104*w,-.009,.048*w,.047),(.46,sg*.105*w,.004,.047*w,.048),(.39,sg*.106*w,.014,.052*w,.052),(.28,sg*.107*w,.010,.043*w,.046),(.19,sg*.108*w,0,.033*w,.035),(.105,sg*.108*w,0,.031*w,.033)]
   def lw(v):
    a=smoothstep(.43,.58,v[2]);return {th:a,kn:1-a}
   self.rings('Tailored trouser '+side,list(reversed(legrows)),self.Pants,lw,48,fold=.045)
   self.rings('Boot shaft '+side,[(.065,sg*.108*w,0,.045*w,.047),(.12,sg*.108*w,0,.044*w,.043),(.19,sg*.108*w,0,.044*w,.046),(.23,sg*.108*w,0,.041*w,.041)],self.Boot,lambda v:{kn:1},40,fold=.012)
   self.orb('Boot foot '+side,(sg*.108*w,-.061,.052),(.052*w,.111,.048),self.Boot,ft,40,22)
   self.orb('Sole '+side,(sg*.108*w,-.063,.017),(.054*w,.115,.015),self.Lining,ft,40,12)
   self.tube('Boot trim '+side,[(sg*.108*w-.035,-.08,.055),(sg*.108*w,-.13,.061),(sg*.108*w+.035,-.08,.055)],[.0024]*3,self.Gold,ft)
  if self.name=='Dorian-Vale':
   self.orb('Wrist instrument',(-.306*w,-.043,1.048),(.025,.013,.047),self.Silver,'Forearm.L',24,16)
   self.orb('Device cyan insert',(-.306*w,-.055,1.048),(.008,.004,.026),self.Light,'Forearm.L',20,12)
  if self.name=='Odran':
   for k in range(2):
    pts=[(-.095+.17*i/24,-.151*b,1.122-(.048+k*.012)*sin(pi*i/24)) for i in range(25)]
    self.tube('Golden chain '+str(k),pts,[.0021]*25,self.Gold,'Spine',8)
  if self.name=='Malken':
   pp=[(-.035,-.091,1.51),(.026,-.10,1.48),(.084,-.12,1.35),(.028,-.142,1.36),(-.018,-.13,1.45)]
   self.mesh('Violet scarf',pp,[(0,1,2,3,4)],[self.CoatTrim],'Chest',smooth=False)
 def headmat(self):
  # UV atlas with blended front reference. Actual head geometry and deformation are independent of reference.
  p=self.p; image_path=os.path.join(REF,'exec-'+p['ref']+'.png')
  if not os.path.isfile(image_path):
   names={'Veyran':'01-Veyran-President','Dorian-Vale':'02-Dorian-Vale-Scientifique','Sareth':'03-Sareth-Securite','Odran':'04-Odran-Financier','Malken':'05-Malken-Stratege'}
   image_path=os.path.join(REF,'WAGORA-Conseil-'+names[self.name]+'.png')
  im=bpy.data.images.load(image_path,check_existing=True)
  W,H=im.size;buf=np.empty(W*H*4,np.float32);im.pixels.foreach_get(buf);a=buf.reshape(H,W,4)
  N=768; t,u=np.mgrid[0:N,0:N].astype(float)/(N-1)
  ang=(u-.5)*2*pi; xx=np.sin(ang);fr=np.cos(ang)
  # anatomically align eyes, nose, lips and chin from concept portrait
  cx,chin,mouth,nose,eye,hair,top=p['head']
  yp=np.interp(t,[0,.09,.275,.435,.62,.79,1],[chin+5,chin,mouth,nose,eye,hair,top])
  mid_eye=sum(p['eyes'])/2;mid=np.interp(t,[0,.09,.275,.435,.62,.79,1],[p['mouth'],p['mouth'],p['mouth'],p['nose'],mid_eye,cx,cx])
  eyehalf=(p['eyes'][1]-p['eyes'][0])/2/.42
  half=np.interp(t,[0,.09,.275,.435,.62,.79,1],[19,31,p['half']*.74,p['half']*.90,eyehalf,p['half']*.96,23])
  xp=mid+xx*half
  x0=np.clip(xp.astype(int),0,W-2); ypix=H-1-yp;y0=np.clip(ypix.astype(int),0,H-2)
  dx=(xp-x0)[...,None];dy=(ypix-y0)[...,None]
  samp=(a[y0,x0,:3]*(1-dx)+a[y0,x0+1,:3]*dx)*(1-dy)+(a[y0+1,x0,:3]*(1-dx)+a[y0+1,x0+1,:3]*dx)*dy
  # use cheek sample for realistic matching side color, texture blend before visible silhouette
  cy=int(H-1-nose);sub=a[cy-4:cy+4,int(mid_eye-26):int(mid_eye-16),:3];side=np.median(sub,axis=(0,1))
  side=np.array(p['skin'])*.72;mix=np.clip((fr-.10)/.60,0,1);mix=mix*mix*(3-2*mix)
  too_white=(samp.min(axis=-1)>.80);mix*=np.where(too_white,0,1)
  rng=np.random.default_rng(42+len(self.name));noise=rng.normal(0,.009,(N,N,1))
  col=np.clip(samp*mix[...,None]*.88+side[None,None,:]*(1-mix[...,None])+noise,0,1)
  pixels=np.concatenate([col,np.ones((N,N,1))],axis=2).astype(np.float32)
  tex=bpy.data.images.new(self.name+'_FaceAtlas',N,N,alpha=False);tex.pixels.foreach_set(pixels.ravel());tex.pack()
  m=addmat(self.name+'_Face',tuple(side),.55);n=m.node_tree.nodes;it=n.new('ShaderNodeTexImage');it.image=tex;m.node_tree.links.new(it.outputs['Color'],n.get('Principled BSDF').inputs['Base Color'])
  return m,tuple(float(v) for v in side)
 def face(self):
  p=self.p;mat,skin=self.headmat(); self.Skin.diffuse_color=(*skin,1);self.Skin.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(*skin,1)
  # precise head cross-sections, taper jaw and forehead, separate profile and nose
  N=96;K=96;vs=[];fs=[];uv=[];weights=[]
  # chin at 1.57, crown 1.80; facial landmarks centered on texture
  for j in range(K+1):
   t=j/K;z=1.572+.225*t
   rx=np.interp(t,[0,.045,.12,.24,.39,.52,.62,.75,.86,.95,1],[.012,.035,.063,.078,.085,.090,.089,.083,.073,.043,.004])
   if self.name=='Odran':rx*=1.08
   if self.name=='Sareth':rx*=1.07
   ry=np.interp(t,[0,.07,.17,.33,.50,.65,.76,.88,.96,1],[.016,.040,.066,.081,.086,.090,.091,.077,.045,.004])
   for i in range(N+1):
    a=(i/N-.5)*2*pi;x=sin(a)*rx;y=.013-cos(a)*ry;f=max(0,cos(a))**4
    # sculpt eye sockets, brows, cheeks, muzzle, nose bridge and nose tip
    nose=.033*ga(t,.445,.075)*ga(x,0,.017)+.019*ga(t,.54,.13)*ga(x,0,.010)
    sockets=-.010*ga(t,.62,.046)*(ga(x,-.036,.022)+ga(x,.036,.022))
    cheeks=.011*ga(t,.49,.10)*(ga(x,-.052,.023)+ga(x,.052,.023))
    brow=.010*ga(t,.692,.050)*(ga(x,-.034,.032)+ga(x,.034,.032))
    lips=.010*ga(t,.29,.05)*ga(x,0,.037);chin=.008*ga(t,.10,.060)*ga(x,0,.036)
    y-=f*(nose+sockets+cheeks+brow+lips+chin)
    v=(x,y,z);vs.append(v);uv.append((i/N,t));jawm=(1-smoothstep(.18,.37,t))*max(0,cos(a))**1.5*.85;weights.append({'Head':1-jawm,'Jaw':jawm})
  for j in range(K):
   for i in range(N):fs.append((j*(N+1)+i,j*(N+1)+i+1,(j+1)*(N+1)+i+1,(j+1)*(N+1)+i))
  head=self.mesh('Sculpted portrait '+self.name,vs,fs,[mat],weights,uv);self.morph=head
  # optional facial expression targets for Godot lipsync / AnimationTree
  head.shape_key_add(name='Basis')
  shapes=['viseme_A','viseme_E','viseme_O','viseme_U','viseme_M','Blink','Brow_Raise','Frown','Smile','Anger']
  for name in shapes:
   k=head.shape_key_add(name=name)
   for i,(x,y,z) in enumerate(vs):
    t=(z-1.572)/.225;front=max(0,min(1,(-y-.015)/.035));m=ga(t,.275,.105)*ga(x,0,.047)*front
    dx=dy=dz=0
    if name=='viseme_A':dz=-.024*m*(1 if t<.29 else -.16);dy=-.004*m
    elif name=='viseme_E':dx=.010*m*(1 if x>0 else -1);dz=.003*m
    elif name=='viseme_O':dx=-x*.32*m;dz=-.012*m*(1 if t<.29 else -.35);dy=-.011*m
    elif name=='viseme_U':dx=-x*.44*m;dy=-.013*m
    elif name=='viseme_M':dz=(.29-t)*.09*m
    elif name=='Blink':dz=(.62-t)*.12*ga(t,.62,.08)*ga(abs(x),.035,.023)*front
    elif name=='Brow_Raise':dz=.013*ga(t,.70,.065)*ga(abs(x),.036,.030)*front
    elif name=='Frown':dz=-.013*ga(t,.28,.08)*ga(abs(x),.032,.014)*front
    elif name=='Smile':dz=.016*ga(t,.29,.07)*ga(abs(x),.034,.014)*front
    elif name=='Anger':dz=-.012*ga(t,.69,.07)*ga(abs(x),.022,.025)*front;dy=-.007*ga(t,.69,.06)*front
    k.data[i].co+=V((dx,dy,dz))*self.s
  # external ears, ear canal and lobes
  for sg in (-1,1):
   self.orb('Ear helix',(sg*.085,.011,1.671),(.018,.021,.036),self.Skin,'Head',32,24)
   self.orb('Ear concha',(sg*.095,-.001,1.669),(.009,.013,.019),self.Skin,'Head',20,14)
  # hair scalp with groove geometry. Face reference supplies original hairline and beard.
  hc=.010-.001*(self.name=='Odran');high=.012 if p['hairtype'] in ('wave','undercut','swept') else .002
  HVS=[];HFS=[];HUV=[];NN=100;KK=25
  for j in range(KK+1):
   v=j/KK
   for i in range(NN):
    a=(i/NN-.5)*2*pi;front=max(0,cos(a));bottom=.40+.46*front
    t=bottom+(1-bottom)*v
    rx=np.interp(t,[.40,.52,.62,.75,.86,.95,1],[.085,.090,.089,.083,.073,.043,.003])
    ry=np.interp(t,[.40,.52,.62,.75,.86,.95,1],[.084,.087,.090,.091,.080,.045,.003])
    r=1+(high/.09)*sin(pi*v)**.8;rf=1+.008*sin(17*a+7*v)
    z=1.572+.225*t+high*sin(pi*v/2)
    HVS.append((sin(a)*rx*r*rf,.013-cos(a)*ry*r*rf,z));HUV.append((i/NN,v))
  for j in range(KK):
   for i in range(NN):HFS.append((j*NN+i,j*NN+(i+1)%NN,(j+1)*NN+(i+1)%NN,(j+1)*NN+i))
  self.mesh('Hair cap',HVS,HFS,[self.Hair],'Head',HUV)
  if p['hairtype']!='short':
   for i in range(32):
    a=(i/32-.5)*2*pi;front=max(0,cos(a));bottom=.43+.43*front
    pts=[]
    for j in range(14):
     v=j/13;t=bottom+(1-bottom)*v;aa=a+.64*sin(v*pi/2)*(-1 if self.name=='Odran' else 1)
     rx=np.interp(t,[.40,.52,.62,.75,.86,.95,1],[.087,.092,.091,.085,.075,.045,.003]);ry=np.interp(t,[.40,.52,.62,.75,.86,.95,1],[.086,.089,.093,.094,.083,.047,.003])
     r=1+(high/.09)*sin(pi*v)**.8
     pts.append((sin(aa)*rx*r,.013-cos(aa)*ry*r,1.572+.225*t+high*sin(pi*v/2)+.0023))
    rr=[.0007+.0012*max(0,sin(pi*j/13))**.5 for j in range(14)]
    self.tube('Sculpted hair strand %02d'%i,pts,rr,self.HairLight if i%7==0 else self.Hair,'Head',8)
   if self.name=='Malken':
    self.tube('Silver lock',[(.005,-.073,1.76),(.026,-.079,1.781),(.042,-.067,1.804),(.036,-.018,1.815)],[.003,.005,.005,.002],self.Silver,'Head',12)
  if self.name=='Dorian-Vale':
   # clear lens implied by source; actual lightweight rim geometry sits on the face
   for sg in (-1,1):
    x=sg*.035;zz=1.572+.225*.62;pts=[(x-.031,-.084,zz+.016),(x+.030,-.084,zz+.016),(x+.028,-.087,zz-.015),(x-.027,-.087,zz-.015),(x-.031,-.084,zz+.016)]
    self.tube('Spectacle frame',pts,[.00105]*5,self.Silver,'Head',8)
    self.tube('Slim temple',[(x+sg*.03,-.084,zz+.012),(sg*.085,.014,zz+.008)],[.0014]*2,self.Silver,'Head',8)
   self.tube('Glasses bridge',[(-.006,-.089,1.727),(0,-.094,1.730),(.006,-.089,1.727)],[.0016]*3,self.Silver,'Head',8)
 def pose(self,frame,vals,loc=None):
  sc=bpy.context.scene;sc.frame_set(frame)
  for pb in self.rig.pose.bones:
   pb.rotation_mode='QUATERNION';pb.rotation_quaternion=(1,0,0,0);pb.location=(0,0,0)
  axes=[V((1,0,0)),V((0,1,0)),V((0,0,1))]
  for n,R in vals.items():
   pb=self.rig.pose.bones.get(n)
   if not pb:continue
   q=Quaternion();m=pb.bone.matrix_local.to_3x3().inverted()
   for ax,ang in zip(axes,R):
    if ang:q=q@Quaternion(m@ax,math.radians(ang*(1.0 if n.startswith(('Thigh','Shin','Foot','Coat','Root')) else {'Veyran':.87,'Dorian-Vale':.78,'Sareth':1.16,'Odran':1.02,'Malken':.92}[self.name])))
   pb.rotation_quaternion=q
  if loc:
   root=self.rig.pose.bones['Root'];root.location=root.bone.matrix_local.to_3x3().inverted()@(V(loc)*self.s)
  for pb in self.rig.pose.bones:
   pb.keyframe_insert('rotation_quaternion',frame=frame,group=pb.name);pb.keyframe_insert('location',frame=frame,group=pb.name)
 def animations(self):
  # gestures, natural dialogue, sitting, anger, walking, pointing. Clips have independent limb poses.
  R=self.rig;sc=bpy.context.scene;sc.render.fps=24
  def pose(**x):return x
  def combine(*ds):
   d={}
   for t in ds:d.update(t)
   return d
  sit={'Thigh.L':(-84,0,0),'Thigh.R':(-84,0,0),'Shin.L':(84,0,0),'Shin.R':(84,0,0),'Foot.L':(0,0,0),'Foot.R':(0,0,0),'Coat.L':(-55,0,0),'Coat.R':(-55,0,0),'UpperArm.L':(10,0,-8),'UpperArm.R':(10,0,8),'Forearm.L':(-65,8,0),'Forearm.R':(-65,-8,0)}
  relax={'Chest':(1.5,0,0),'Head':(-1,0,2)}
  anger={'Chest':(10,0,0),'Head':(8,0,0),'UpperArm.L':(-18,10,-16),'UpperArm.R':(-18,-10,16),'Forearm.L':(-58,0,10),'Forearm.R':(-58,0,-10),'Hand.L':(9,0,0),'Hand.R':(9,0,0)}
  fist={('Finger%d_%d.%s'%(i,j,s)):(-57 if j==1 else -64,0,0) for i in range(4) for j in [1,2] for s in ['L','R']}
  talk1={'Head':(3,0,-5),'Jaw':(5,0,0),'UpperArm.R':(-20,-8,10),'Forearm.R':(-52,-3,3),'Hand.R':(-12,10,0),'Chest':(2,0,3)}
  talk2={'Head':(-4,0,6),'Jaw':(2,0,0),'UpperArm.L':(-14,4,-10),'Forearm.L':(-48,0,-9),'Hand.L':(9,0,0),'Chest':(-1,0,-4)}
  step1={'Thigh.L':(-26,0,0),'Thigh.R':(22,0,0),'Shin.L':(12,0,0),'Shin.R':(22,0,0),'Foot.R':(-8,0,0),'UpperArm.L':(14,0,0),'UpperArm.R':(-14,0,0),'Chest':(0,1,3),'Coat.L':(-19,0,0),'Coat.R':(13,0,0)}
  step2={'Thigh.R':(-26,0,0),'Thigh.L':(22,0,0),'Shin.R':(12,0,0),'Shin.L':(22,0,0),'Foot.L':(-8,0,0),'UpperArm.R':(14,0,0),'UpperArm.L':(-14,0,0),'Chest':(0,-1,-3),'Coat.R':(-19,0,0),'Coat.L':(13,0,0)}
  point={'Chest':(3,0,-8),'Head':(4,0,-10),'UpperArm.R':(-77,-8,12),'Forearm.R':(-12,-2,0),'Hand.R':(-4,0,0)}
  clips={
   'Idle_Breathe':[(0,{},None),(26,relax,None),(52,{},None)],
   'Idle_Look_Around':[(0,{},None),(22,{'Head':(-3,0,25),'Chest':(0,0,6)},None),(44,{'Head':(2,0,-24),'Chest':(0,0,-4)},None),(66,{},None)],
   'Walk':[(0,step1,None),(12,{'Thigh.L':(-6,0,0),'Thigh.R':(5,0,0),'Shin.R':(32,0,0)},(0,0,.015)),(24,step2,None),(36,{'Thigh.R':(-6,0,0),'Thigh.L':(5,0,0),'Shin.L':(32,0,0)},(0,0,.015)),(48,step1,None)],
   'Sit_Down':[(0,{},None),(24,combine(sit,{'Thigh.L':(-48,0,0),'Thigh.R':(-48,0,0),'Chest':(-15,0,0),'Shin.L':(46,0,0),'Shin.R':(46,0,0)}),(0,.03,-.19)),(48,sit,(0,.07,-.405))],
   'Seated_Idle':[(0,sit,(0,.07,-.405)),(30,combine(sit,relax),(0,.07,-.402)),(60,sit,(0,.07,-.405))],
   'Stand_Up':[(0,sit,(0,.07,-.405)),(22,combine(sit,{'Chest':(-20,0,0),'Thigh.L':(-42,0,0),'Thigh.R':(-42,0,0),'Shin.L':(43,0,0),'Shin.R':(43,0,0)}),(0,.02,-.20)),(44,{},None)],
   'Talk_Calm':[(0,{},None),(14,talk1,None),(29,talk2,None),(44,{'Head':(2,0,0),'Jaw':(4,0,0)},None),(60,{},None)],
   'Talk_Seated':[(0,sit,(0,.07,-.405)),(16,combine(sit,talk1),(0,.07,-.405)),(33,combine(sit,talk2),(0,.07,-.405)),(50,sit,(0,.07,-.405))],
   'Talk_Angry':[(0,{},None),(12,combine(anger,{'Jaw':(9,0,0)}),None),(25,combine(anger,point,{'Jaw':(3,0,0)}),None),(39,combine(anger,{'Head':(-8,0,10),'Jaw':(8,0,0)}),None),(56,{},None)],
   'Explain':[(0,{},None),(20,{'UpperArm.L':(-36,8,-20),'UpperArm.R':(-36,-8,20),'Forearm.L':(-48,0,0),'Forearm.R':(-48,0,0),'Head':(0,0,-6)},None),(42,talk2,None),(64,{},None)],
   'Point_Accuse':[(0,{},None),(17,point,None),(42,combine(point,{'Head':(7,0,-17),'Forearm.R':(-4,0,0)}),None),(59,{},None)],
   'Slam_Table':[(0,sit,(0,.07,-.405)),(12,combine(sit,fist,{'UpperArm.R':(-54,0,4),'Forearm.R':(-115,0,0),'Head':(3,0,0)}),(0,.07,-.405)),(20,combine(sit,fist,{'Chest':(14,0,0),'UpperArm.R':(-45,0,4),'Forearm.R':(-48,0,0),'Head':(10,0,0)}),(0,.04,-.405)),(48,sit,(0,.07,-.405))],
   'Rage':[(0,{},None),(16,combine(anger,fist),None),(31,combine(anger,fist,{'UpperArm.R':(-63,0,22),'UpperArm.L':(-55,0,-22),'Head':(-7,0,0)}),None),(50,combine(anger,fist),None),(70,{},None)],
   'Shock':[(0,{},None),(12,{'Head':(-13,0,-4),'Chest':(-7,0,0),'Jaw':(13,0,0),'UpperArm.L':(-15,0,-13),'UpperArm.R':(-15,0,13)},(0,.025,0)),(32,{'Head':(-6,0,8),'Jaw':(5,0,0)},None),(52,{},None)],
   'Disbelief':[(0,{},None),(19,{'Head':(5,0,-20),'UpperArm.L':(-25,0,-18),'Forearm.L':(-65,0,0)},None),(38,{'Head':(-4,0,20)},None),(60,{},None)],
   'Listen':[(0,{},None),(25,{'Head':(4,0,-13),'Neck':(0,0,-3),'Chest':(0,0,-2)},None),(48,{'Head':(-4,0,-12)},None),(68,{},None)],
   'Turn_Left':[(0,{},None),(24,{'Root':(0,0,45),'Head':(0,0,15),'Chest':(0,0,9)},None),(48,{'Root':(0,0,90)},None)],
   'Turn_Right':[(0,{},None),(24,{'Root':(0,0,-45),'Head':(0,0,-15),'Chest':(0,0,-9)},None),(48,{'Root':(0,0,-90)},None)],
   'Look_Earth':[(0,{},None),(25,{'Head':(-14,0,-18),'Chest':(-3,0,-9)},None),(56,{'Head':(-12,0,-24),'Chest':(-3,0,-10)},None),(78,{},None)],
   'Threaten':[(0,{},None),(26,combine(point,{'Jaw':(4,0,0),'Head':(7,0,-5)}),None),(52,combine(anger,fist),None),(72,{},None)]
  }
  for name,keys in clips.items():
   act=bpy.data.actions.new(name);R.animation_data_create();R.animation_data.action=act
   for f,v,l in keys:self.pose(f+1,v,l)
   R.animation_data.action=None;tr=R.animation_data.nla_tracks.new();tr.name=name;st=tr.strips.new(name,1,act)
   # release after using the clip; all tracks exported independently
   tr.mute=False
  sc.frame_set(1)
  return len(clips)
 def export(self):
  self.garments();self.face()
  bpy.ops.object.select_all(action='DESELECT')
  others=[o for o in self.parts if o!=self.morph]
  for o in others:o.select_set(True)
  bpy.context.view_layer.objects.active=others[0]
  bpy.ops.object.join()
  body=bpy.context.object;body.name=self.name+'_SkinnedBody'
  self.parts=[body,self.morph]
  count=self.animations()
  # Mesh normals outward, export selected skeleton and all skinned parts.
  for o in self.parts:
   me=o.data
   # Blender mesh polygon normals are corrected for consistently oriented closed parts in renderer.
   me.update()
  bpy.ops.object.select_all(action='DESELECT');self.rig.select_set(True)
  for o in self.parts:o.select_set(True)
  bpy.context.view_layer.objects.active=self.rig
  path=os.path.join(OUT,'WAGORA-Conseil-'+self.name+'-animated.glb')
  bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_frame_step=1,export_skins=True,export_morph=True,export_yup=True,export_optimize_animation_size=True)
  print('COUNCIL_EXPORT',self.name,os.path.getsize(path),len(self.rig.data.bones),count,flush=True)
  for tr in self.rig.animation_data.nla_tracks:tr.mute=True
  self.rig.animation_data.action=None
  for pb in self.rig.pose.bones:pb.rotation_quaternion=(1,0,0,0);pb.location=(0,0,0)
  bpy.context.view_layer.update()
  if os.environ.get('WAGORA_COUNCIL_RENDER','1')=='1':
   sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=32;sc.cycles.use_denoising=False;sc.render.resolution_x=640;sc.render.resolution_y=1024;sc.render.resolution_percentage=100;sc.world.color=(.12,.12,.12);sc.view_settings.view_transform='AgX';sc.view_settings.exposure=-.25
   bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.003));o=bpy.context.object;o.data.materials.append(C.mat('Studio',(.65,.65,.65),.9))
   target=V((0,0,self.p['height']*.51));bpy.ops.object.camera_add(location=(2.0,-7.0,2.1));cam=bpy.context.object;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=self.p['height']*1.12;sc.camera=cam
   for pos,en,sz,col in [((-3,-4,4),400,4,(1,.89,.76)),((3,-2,2),230,3,(.70,.83,1)),((0,3,4),500,3,(.82,.9,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos);o=bpy.context.object;o.data.energy=en;o.data.shape='DISK';o.data.size=sz;o.data.color=col;o.rotation_euler=(target-o.location).to_track_quat('-Z','Y').to_euler()
   sc.render.filepath=path.replace('-animated.glb','-preview.png');bpy.ops.render.render(write_still=True)
  return path
if __name__=='__main__':
 args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [str(i) for i in range(1,6)]
 for arg in args:Human(P[int(arg)-1]).export()
