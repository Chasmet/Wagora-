import bpy, math, sys, os, random
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi
OUT=Path(os.environ.get("WAGORA_ELYTRON_OUT",str(Path(__file__).resolve().parents[1])))
(OUT/'glb').mkdir(parents=True,exist_ok=True)
(OUT/'renders').mkdir(parents=True,exist_ok=True)
random.seed(72)
def reset():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 for m in list(bpy.data.materials):
  if not m.users:bpy.data.materials.remove(m)
 bpy.context.scene.render.fps=30
 bpy.context.scene.frame_start=1;bpy.context.scene.frame_end=240
def mat(n,c,metal=0,rough=.4,emis=0,alpha=1):
 m=bpy.data.materials.new(n);m.use_nodes=True;m.diffuse_color=(*c,alpha)
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
 if emis:p.inputs['Emission Color'].default_value=(*c,1);p.inputs['Emission Strength'].default_value=emis
 if alpha<1:p.inputs['Alpha'].default_value=alpha
 if alpha<1:
  m.surface_render_method='DITHERED'
 return m
def palette():
 global H,IV,D,B,AU,CY,TE,WH,AM,GL,CHAIR,FLOOR,HOLO,PAN
 H=mat('01 | graphite-blue armor',(.045,.075,.105),.82,.29);IV=mat('02 | ceramic ivory',(.51,.58,.60),.52,.32)
 D=mat('03 | deep structural charcoal',(.012,.019,.027),.55,.37);B=mat('04 | titanium',(.18,.23,.26),.8,.31)
 AU=mat('05 | aged champagne brass',(.43,.26,.095),.83,.24)
 CY=mat('06 | azure plasma',(.005,.45,.75),.18,.25,3.8);TE=mat('07 | turquoise status lights',(.01,.65,.47),.1,.3,2.4)
 WH=mat('08 | ivory navigation lights',(.64,.82,.95),.12,.28,2.0)
 AM=mat('09 | warm warning lights',(.85,.21,.035),.2,.35,2.7)
 GL=mat('10 | viewport dark glass',(.016,.09,.16),.45,.18)
 CHAIR=mat('11 | midnight woven cushion',(.033,.047,.061),.0,.62)
 FLOOR=mat('12 | satin ceramic deck',(.13,.19,.22),.35,.53)
 HOLO=mat('13 | hologram glass',(.025,.36,.53),.08,.28,2.0,.28)
 PAN=mat('14 | transparent orbital glazing',(.018,.055,.085),.02,.19,0,.12)
def empty(n,loc=(0,0,0),parent=None):
 o=bpy.data.objects.new(n,None);bpy.context.collection.objects.link(o);o.empty_display_type='PLAIN_AXES';o.location=loc
 if parent:o.parent=parent
 return o
def mesh(n,vs,fs,m,parent=None,smooth=False):
 me=bpy.data.meshes.new(n);me.from_pydata(vs,[],fs);me.update();o=bpy.data.objects.new(n,me);bpy.context.collection.objects.link(o);me.materials.append(m)
 if parent:o.parent=parent
 for p in me.polygons:p.use_smooth=smooth
 return o
def finish(o,n,m,parent=None,bev=0,segments=2,smooth=False):
 o.name=n;o.data.materials.append(m)
 if parent:o.parent=parent
 if smooth:
  for p in o.data.polygons:p.use_smooth=True
 if bev:
  bpy.context.view_layer.objects.active=o;o.select_set(True)
  mod=o.modifiers.new('Machined edges','BEVEL');mod.width=bev;mod.segments=segments
  mod.affect='EDGES'
  bpy.ops.object.modifier_apply(modifier=mod.name)
  mod=o.modifiers.new('Weighted normals','WEIGHTED_NORMAL');mod.keep_sharp=True
  try:bpy.ops.object.modifier_apply(modifier=mod.name)
  except:pass
  o.select_set(False)
 return o
def box(n,loc,dims,m,parent=None,bev=.1,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc,rotation=rot);o=bpy.context.object;o.scale=dims
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o=finish(o,n,m,parent,bev,2);o.select_set(False);return o
def cyl(n,loc,r,depth,m,parent=None,verts=32,rot=(0,0,0),bev=0):
 bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=r,depth=depth,location=loc,rotation=rot);o=bpy.context.object
 o=finish(o,n,m,parent,bev,2,True);o.select_set(False);return o
def sphere(n,loc,scale,m,parent=None,seg=32,rings=16):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,location=loc);o=bpy.context.object;o.scale=scale
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o=finish(o,n,m,parent,0,2,True);o.select_set(False);return o
def beam(n,a,b,w,h,m,parent=None,bev=.08):
 a,b=Vector(a),Vector(b);d=b-a
 o=box(n,(a+b)*.5,(w,h,d.length),m,parent,bev)
 o.rotation_euler=d.to_track_quat('Z','Y').to_euler();return o
def pipe(n,a,b,r,m,parent=None,verts=16):
 a,b=Vector(a),Vector(b);d=b-a;o=cyl(n,(a+b)*.5,r,d.length,m,parent,verts)
 o.rotation_euler=d.to_track_quat('Z','Y').to_euler();return o
def torus(n,loc,r,minr,m,parent=None,rot=(0,0,0),maj=80,minor=10):
 bpy.ops.mesh.primitive_torus_add(major_segments=maj,minor_segments=minor,location=loc,rotation=rot,major_radius=r,minor_radius=minr)
 o=finish(bpy.context.object,n,m,parent,0,2,True);o.select_set(False);return o
def sector(n,r0,r1,lo,hi,a0,a1,m,parent=None,plane='XY',steps=24):
 vs=[];fs=[]
 for i in range(steps+1):
  a=a0+(a1-a0)*i/steps
  for r,z in [(r0,lo),(r1,lo),(r1,hi),(r0,hi)]:
   vs.append((r*cos(a),r*sin(a),z) if plane=='XY' else (r*cos(a),z,r*sin(a)))
 for i in range(steps):
  for j in range(4):fs.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
 fs.extend([(0,3,2,1),tuple(steps*4+i for i in range(4))])
 o=mesh(n,vs,fs,m,parent)
 # fix face normals using mesh operator
 bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');o.select_set(False)
 return o
def hull(n,sections,m,parent=None,sides=12):
 vs=[];fs=[]
 for y,w,h,z in sections:
  for k in range(sides):
   a=2*pi*k/sides;vs.append((w*cos(a),y,z+h*sin(a)))
 for i in range(len(sections)-1):
  for j in range(sides):fs.append((i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j))
 fs.extend([tuple(range(sides-1,-1,-1)),tuple((len(sections)-1)*sides+j for j in range(sides))])
 o=mesh(n,vs,fs,m,parent)
 bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');o.select_set(False)
 return o
def text_mesh(n,label,loc,size,m,parent=None,rot=(0,0,0),extrude=.02):
 cu=bpy.data.curves.new(n,'FONT');cu.body=label;cu.size=size;cu.align_x='CENTER';cu.align_y='CENTER';cu.extrude=extrude
 o=bpy.data.objects.new(n,cu);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler=rot;cu.materials.append(m)
 if parent:o.parent=parent
 bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.convert(target='MESH');o.select_set(False);return o
def action(obj,clip,prop,keys,interp='LINEAR'):
 obj.animation_data_create()
 act=bpy.data.actions.new(clip+'__'+obj.name)
 obj.animation_data.action=act
 for frame,value in keys:
  setattr(obj,prop,value);obj.keyframe_insert(data_path=prop,frame=frame,group=clip)
 for f in act.fcurves:
  for k in f.keyframe_points:k.interpolation=interp
 obj.animation_data.action=None
 tr=obj.animation_data.nla_tracks.new();tr.name=clip;strip=tr.strips.new(clip,1,act);strip.name=clip
 # leave bind pose at first value
 setattr(obj,prop,keys[0][1])
def combine_static():
 # Batch geometry using material+parent; preserve empty hierarchy and animated object nodes.
 groups={}
 for o in list(bpy.context.scene.objects):
  if o.type!='MESH' or o.animation_data or not o.data.materials:continue
  # all geometry below hierarchy nodes is still independently animated by parent
  k=(o.parent.name if o.parent else '',o.data.materials[0].name)
  if len(o.data.materials)==1:groups.setdefault(k,[]).append(o)
 for (pn,mn),objs in groups.items():
  if len(objs)<2:continue
  bpy.ops.object.select_all(action='DESELECT')
  for o in objs:o.select_set(True)
  bpy.context.view_layer.objects.active=objs[0]
  bpy.ops.object.join();o=bpy.context.object;o.name=pn+' | '+mn
 bpy.ops.object.select_all(action='DESELECT')
def export(name):
 path=OUT/'glb'/name
 bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_apply=True,export_extras=True,export_yup=True,export_cameras=False,export_lights=False)
 print('EXPORTED',name,path.stat().st_size,flush=True)
def exterior():
 reset();palette()
 root=empty('Elytron_Orbital_Observatory');root['asset_id']='WGR_ORBITAL_ELYTRON_EXTERIOR_001';root['scale_meters']=1.0;root['forward']='Godot -Z';root['role']='Observatoire orbital du Conseil des Cinq'
 body=empty('Hull_Static',parent=root)
 # long faceted main spine, angular ceremonial armor.
 hull('Main armored spindle',[(-86,4,3,0),(-77,12,8,0),(-59,14,9,0),(-34,13,9,0),(-10,16,11,0),(15,15,10,0),(36,12,8,0),(61,8,5,0),(83,2,1.8,0),(88,.45,.45,0)],H,body,16)
 hull('Dorsal nacelle',[(-65,4,3,8),(-35,6,4,9),(-5,7,5,11),(22,7,4,10),(43,4,2.8,8),(63,1.4,1.0,5)],IV,body,12)
 hull('Ventral armored fin',[(-72,3,2,-7),(-38,6,3,-9),(6,6,4,-10),(24,4,3,-8),(52,1,1,-5)],D,body,10)
 for y in [-68,-53,-38,-23,18,33,49,65]:
  # dorsal service covers, titanium heat sinks, precision grooves
  w=max(2.6,6.7-(max(0,y-18))*.085)
  box('Dorsal segmented panel',(0,y,11.4 if y<26 else 8.7-(y-30)*.055),(w*1.6,8.2,1.1),B,body,.3)
  for s in [-1,1]:
   box('Top panel gold strip',(s*w*.57,y,12 if y<26 else 9.3-(y-30)*.055),(.32,7.3,.24),AU,body,.07)
 for s in [-1,1]:
  # stepped side wings and external armored blade.
  hull('Lateral armored pod', [(-75,2,2,0),(-66,5.5,4,0),(-44,7,5,0),(-20,6.4,4.2,0),(6,4.7,3.2,0),(34,3,2.3,0),(55,.7,.5,0)],IV,body,12).location.x=s*13
  beam('Long keel stripe',(s*16,-65,3.9),(s*11,45,2.0),.55,.48,AU,body,.06)
  for y in range(-65,45,6):
   wid=16.5 if y<3 else 16-(y-3)*.10
   box('Observation slit',(s*wid,y,3.0),(.38,2.25,.78),GL,body,.08)
   box('Window light',(s*(wid+.22),y,3.05),(.18,1.52,.34),CY,body,.03)
   if y%12:box('Secondary light',(s*(wid+.05),y,-1.7),(.2,1.25,.22),WH,body,.025)
  # dock pylons and docking bay on two shoulders
  for y in [-38,-30,-22]:
   beam('Shoulder support',(s*12,y,2),(s*29,y,1),2.6,2.9,B,body,.28)
  box('Docking mantle',(s*30,-30,0),(10,22,10),H,body,1.0)
  box('Dock aperture dark',(s*35.2,-30,0),(.7,12.6,5.7),D,body,.22)
  for z in [-3.6,3.6]:box('Dock guide rail',(s*35.45,-30,z),(.6,15,.36),TE,body,.05)
  # animated hangar shutters slide fore/aft
  for ds in [-1,1]:
   dr=empty('Port_Shutter' if s<0 and ds<0 else 'Dock_Shutter_%s_%s'%(s,ds),parent=root)
   box('Hangar shutter',(s*35.6,-30+ds*3.1,0),(.68,6.1,5.45),IV,dr,.15)
   for z in [-1.6,0,1.6]:box('Gate armor seam',(s*36.0,-30+ds*3.1,z),(.24,5.3,.22),AU,dr,.03)
   action(dr,'Docking_Gates','location',[(1,(0,0,0)),(32,(0,0,0)),(112,(0,ds*6.4,0)),(184,(0,ds*6.4,0)),(240,(0,0,0))],'BEZIER')
  # Raked solar heat radiator in six panels.
  for i in range(5):
   x=s*(23+i*3.0);y=-70+i*2.7
   box('Radiator support',(x,y,-3.3),(2.65,14.4,.75),D,body,.1,rot=(0,s*.14,s*.18))
   for j in range(5):
    box('Radiator tile',(x,y-5.3+j*2.65,-2.83),(2.42,2.45,.16),B,body,.035,rot=(0,s*.14,s*.18))
    box('Heat sink vein',(x,y-5.3+j*2.65,-2.72),(2.26,.12,.08),AU,body,.012,rot=(0,s*.14,s*.18))
  beam('Foil trim',(s*19,-78,-2.85),(s*37,-57,-2.85),.48,.5,IV,body,.06)
 # forward command deck / window band
 hull('Command crown',[(28,4,2.2,9),(38,8,3.2,9.5),(48,7.5,3.4,9.2),(59,4.8,2.6,7.4),(67,2.4,1.7,5.7)],B,body,12)
 for s in [-1,1]:
  for i in range(7):
   y=39+i*2.65;x=s*(7.4-i*.38)
   box('Bridge panoramic glass',(x,y,11-i*.28),(.42,2.25,1.72),GL,body,.08)
   box('Bridge interior light',(x+s*.24,y,10.55-i*.28),(.16,1.86,.24),CY,body,.03)
 for i in range(-3,4):
  box('Forward viewport pane',(i*1.28,56,9.7),(1.04,.55,1.5),CY,body,.11,rot=(math.radians(-18),0,0))
 # ceremonial brass prow accents and long blue spine.
 beam('Dorsal azure spine',(0,18,15.2),(0,56,11.1),.42,.37,CY,body,.04)
 for s in [-1,1]:
  beam('Nose armor rail',(s*7,33,6.8),(s*.9,84,1.15),.9,.65,AU,body,.08)
 # stern four engines with detailed nested chambers and emissive rings along -Y.
 for s in [-1,1]:
  for t in [-1,1]:
   x,z=s*9,t*4.5
   cyl('Engine casing',(x,-75,z),4.4,13,B,body,40,(pi/2,0,0),.24)
   cyl('Heat shroud',(x,-82,z),4.85,3.2,D,body,40,(pi/2,0,0),.2)
   torus('Engine brass rim',(x,-84.1,z),4.0,.46,AU,body,(pi/2,0,0),48,10)
   cyl('Combustion chamber',(x,-84.0,z),3.7,.7,D,body,40,(pi/2,0,0))
   torus('Blue exhaust halo',(x,-84.45,z),3.25,.42,CY,body,(pi/2,0,0),48,10)
   cyl('Engine luminous core',(x,-84.55,z),2.6,.65,CY,body,32,(pi/2,0,0))
   for i in range(8):
    a=2*pi*i/8
    beam('Engine vane',(x+2.9*cos(a),-84.8,z+2.9*sin(a)),(x+3.9*cos(a),-84.8,z+3.9*sin(a)),.3,.4,B,body,.05)
   pulse=empty('Drive_Plasma_%s_%s'%(s,t),(x,-85,z),root)
   sphere('Ion bloom',(0,-.8,0),(2.25,2.0,2.25),CY,pulse,24,12)
   action(pulse,'Drive_Pulse','scale',[(1,(.83,.68,.83)),(35,(1,1.18,1)),(70,(.83,.68,.83))],'BEZIER')
 # five-lobed rotating habitat ring, normal along longitudinal Y.
 rings=empty('Fivefold_Gravity_Ring',(0,-3,0),root)
 for i in range(20):
  a=2*pi*i/20;gap=.023
  sector('Ring armored arc',41.2,48.5,-4.7,4.7,a+gap,a+2*pi/20-gap,IV,rings,'XZ',10)
  sector('Graphite inset',42.3,47.25,-5.05,-4.65,a+.055,a+2*pi/20-.055,H,rings,'XZ',10)
  sector('Graphite inset',42.3,47.25,4.65,5.05,a+.055,a+2*pi/20-.055,H,rings,'XZ',10)
  sector('Gold outer trim',48.5,48.95,-3.65,3.65,a+gap,a+2*pi/20-gap,AU,rings,'XZ',10)
  sector('Cyan inner seam',40.75,41.25,-2.7,2.7,a+.033,a+2*pi/20-.033,CY,rings,'XZ',10)
  for j in range(3):
   ac=a+(j+.5)*2*pi/60;rr=45.4
   for side in [-1,1]:
    box('Habitat window',(rr*cos(ac),side*5.25,rr*sin(ac)),(2.05,.36,.84),GL,rings,.09,rot=(0,-ac,0))
    box('Cyan cabin glow',(rr*cos(ac),side*5.46,rr*sin(ac)),(1.48,.12,.25),WH,rings,.025,rot=(0,-ac,0))
 for i in range(5):
  a=2*pi*i/5+pi/2;c,s=cos(a),sin(a);x,z=44*c,44*s
  # five reinforced spoke structures and segmented resident modules
  for yy in [-2.7,2.7]:
   beam('Fivefold spoke',(13*c,yy,13*s),(41*c,yy,41*s),3.4,2.8,B,rings,.35)
   beam('Golden spoke trim',(14*c,yy*1.38,14*s),(39*c,yy*1.38,39*s),.42,.44,AU,rings,.05)
  for rr in [19,28,37]:
   box('Spoke collar',(rr*c,0,rr*s),(5.7,7.2,4.1),D,rings,.3,rot=(0,-a,0))
  module=empty('Doyen_Habitat_%02d'%(i+1),(x,0,z),rings);module.rotation_euler=(0,-a,0)
  box('Fivefold pod',(0,0,0),(11,14,11),H,module,.9)
  box('Pod face ivory',(1.0,0,0),(10,11,10),IV,module,.7)
  box('Doyen module gold cap',(6.1,0,0),(.55,10,8.4),AU,module,.15)
  box('Pod luminous insignia',(6.48,0,0),(.18,4,4),CY,module,.3)
  for yy in [-5.4,5.4]:
   box('Pod viewport',(1.7,yy,0),(5.9,.38,4.0),GL,module,.34)
   for zz in [-1.2,0,1.2]:box('Pod suite glow',(1.7,yy*1.04,zz),(4.5,.16,.3),CY,module,.025)
 # integrated bearing and slip rings fixed to core
 for y in [-9,3]:
  cyl('Gravity bearing',(0,y,0),17.0,3.8,D,body,48,(pi/2,0,0),.3)
  torus('Bearing luminous rail',(0,y,0),16.6,.42,CY,body,(pi/2,0,0),64,9)
 # high-gain star-tracking antenna rotating on top
 radar=empty('Tracking_Dish',(0,7,17.2),root)
 cyl('Radar pedestal',(0,0,1.5),2,3.0,B,radar,24,bev=.1)
 sphere('Antenna dish',(0,0,3.3),(5.9,5.9,1.2),IV,radar,40,16)
 torus('Dish rim',(0,0,3.6),5.5,.18,AU,radar,maj=48)
 pipe('Antenna mast',(0,0,3.3),(0,0,7.0),.31,B,radar)
 sphere('Tracking receiver',(0,0,7.25),(.7,.7,.65),TE,radar,20,10)
 for i in range(3):
  a=i*2*pi/3;pipe('Dish strut',(4.8*cos(a),4.8*sin(a),3.4),(0,0,6.8),.12,B,radar,12)
 action(rings,'Gravity_Ring_Rotation','rotation_euler',[(1,(0,0,0)),(240,(0,2*pi,0))])
 action(radar,'Sensor_Sweep','rotation_euler',[(1,(0,0,-.7)),(120,(.03,.22,.7)),(240,(0,0,-.7))],'BEZIER')
 # navigation beacons and named hardpoints
 for pos in [(0,88,0),(35,-30,5),(-35,-30,5),(0,-86,10)]:sphere('Navigation beacon',pos,(.45,.45,.45),AM,body,16,8)
 for n,p in [('Socket_Interior_Centre',(0,48,9.0)),('Socket_Docking_Port',(-36,-30,0)),('Socket_Docking_Starboard',(36,-30,0)),('Socket_Camera_Exterior',(112,120,67)),('Socket_Camera_Approach',(0,140,18)),('Socket_Engine_Audio',(0,-86,0))]:empty(n,p,root)
 combine_static();export('WAGORA-Elytron-Exterieur-animated.glb')
 render_exterior()
def room():
 reset();palette()
 root=empty('Elytron_Council_Chamber');root['asset_id']='WGR_ORBITAL_ELYTRON_COUNCIL_ROOM_001';root['scale_meters']=1.0
 st=empty('Architectural_Static',parent=root)
 # circular 19 m room, three stepped levels, wide Earth-view window (front +Y).
 cyl('Main circular slab',(0,0,-.23),9.5,.46,FLOOR,st,96,bev=.10)
 cyl('Council dais',(0,.0,.10),5.65,.20,H,st,96,bev=.05)
 torus('Dais brass rim',(0,0,.205),5.45,.045,AU,st,maj=96)
 torus('Dais luminous perimeter',(0,0,.219),5.25,.032,TE,st,maj=96)
 # floor large sector panels with visible joints
 for i in range(20):
  a=2*pi*i/20
  sector('Floor rim segment',5.65,9.39,.005,.035,a+.008,a+2*pi/20-.008,D if i%2 else B,st,'XY',8)
  sector('Inlaid metal strip',8.55,8.62,.038,.057,a+.016,a+2*pi/20-.016,AU,st,'XY',8)
 # wrap curved wall, tall viewport across 120 degrees
 for i in range(30):
  a=2*pi*i/30;mid=a+pi/30
  if pi/6 < mid < 5*pi/6:
   # real window frame open glazing; view to Earth supplied by game environment.
   sector('Panorama lower bulkhead',9.18,9.52,0,1.12,a+.007,a+2*pi/30-.007,H,st,'XY',6)
   sector('Panorama overhead header',9.16,9.52,4.42,5.15,a+.007,a+2*pi/30-.007,IV,st,'XY',6)
   sector('Panoramic window glass',9.34,9.40,1.12,4.42,a+.007,a+2*pi/30-.007,PAN,st,'XY',6)
   sector('Viewport luminous sill',9.10,9.2,1.11,1.18,a+.007,a+2*pi/30-.007,CY,st,'XY',6)
  elif 1.35*pi < mid < 1.65*pi:
   # rear entrance 3.2 m wide; omit arc overlapping doorway, fill flanks with actual corridor.
   if abs(mid-1.5*pi)>.17:sector('Entrance flanking wall',9.15,9.55,0,5.15,a+.007,a+2*pi/30-.007,H,st,'XY',6)
   else:sector('Door top header',9.15,9.55,3.25,5.15,a+.007,a+2*pi/30-.007,IV,st,'XY',6)
  else:
   sector('Wall graphite panel',9.18,9.54,.02,5.15,a+.009,a+2*pi/30-.009,H,st,'XY',6)
   sector('Wall inner ceramic plate',9.10,9.18,1.0,3.85,a+.033,a+2*pi/30-.033,IV if i%3==0 else B,st,'XY',6)
   sector('Wall ambient slit',9.07,9.15,3.9,4.0,a+.035,a+2*pi/30-.035,CY,st,'XY',6)
  x,y=9.09*cos(a),9.09*sin(a)
  if abs(a-1.5*pi)>.19:
   box('Structural wall mullion',(x,y,2.63),(.25,.36,5.14),D,st,.06,rot=(0,0,a-pi/2))
   box('Gold mullion trim',(8.91*cos(a),8.91*sin(a),2.57),(.07,.16,4.7),AU,st,.015,rot=(0,0,a-pi/2))
 # ceiling support ring, unobstructed center for top shots
 for i in range(24):
  a=2*pi*i/24
  sector('Crown ceiling rim',7.9,9.55,5.12,5.43,a+.009,a+2*pi/24-.009,IV,st,'XY',8)
  sector('Crown light ring',7.85,8.03,5.11,5.19,a+.012,a+2*pi/24-.012,WH,st,'XY',8)
 # Enclosed ceiling: the upper viewport remains sealed, with a fivefold inset.
 cyl('Ceiling central shell',(0,0,5.38),8.08,.28,D,st,96,bev=.05)
 for i in range(5):
  a=2*pi*i/5;sector('Ceiling inset plates',.7,7.88,5.22,5.245,a+.018,a+2*pi/5-.018,H,st,'XY',20)
 # central chandelier five-pointed crown
 torus('Suspended conference halo',(0,0,4.95),3.95,.11,B,st,maj=72)
 torus('Halo interior light',(0,0,4.89),3.95,.045,CY,st,maj=72)
 for i in range(5):
  a=2*pi*i/5+pi/2
  beam('Ceiling spoke',(4*cos(a),4*sin(a),4.95),(8.2*cos(a),8.2*sin(a),5.23),.19,.25,AU,st,.03)
 # center table has 5 distinct angular stations.
 cyl('Council table plinth',(0,0,.63),1.32,.82,D,st,5,bev=.10)
 cyl('Table ceramic top',(0,0,1.07),2.65,.22,H,st,10,bev=.12)
 cyl('Table gold inlay',(0,0,1.192),2.38,.023,AU,st,10)
 cyl('Obsidian center glass',(0,0,1.215),1.7,.03,GL,st,48)
 torus('Projection light source',(0,0,1.24),1.38,.035,CY,st,maj=64)
 # original hologram globe, equator meridians, five nodes.
 holo=empty('Hologram_Renaissance',(0,0,2.14),root)
 sphere('Hologram globe',(0,0,0),(.68,.68,.68),HOLO,holo,32,16)
 for i in range(4):
  torus('Globe meridian',(0,0,0),.695,.012,CY,holo,(0,pi/2,i*pi/4),48,6)
 for z in [-.42,0,.42]:
  torus('Globe latitude',(0,0,z),math.sqrt(.695**2-z*z),.009,CY,holo,maj=48,minor=6)
 for i in range(5):
  a=2*pi*i/5;sphere('Holographic council node',(.9*cos(a),.9*sin(a),.15),(.075,.075,.075),TE,holo,12,8)
 action(holo,'Renaissance_Hologram','rotation_euler',[(1,(0,0,0)),(240,(0,0,2*pi))])
 # five distinct high-backed chairs, inward-facing. Their designer colors match doyens.
 roles=['Veyran','Dorian_Vale','Sareth','Odran','Malken']
 angs=[pi/2,pi/2+2*pi/5,pi/2+4*pi/5,pi/2+6*pi/5,pi/2+8*pi/5]
 for i,(n,a) in enumerate(zip(roles,angs)):
  x,y=3.78*cos(a),3.78*sin(a);chair=empty('Chair_'+n,(x,y,.21),root);chair.rotation_euler=(0,0,a-pi/2)
  # local +Y is the chair back; front points toward -Y, toward center
  cyl('Seat support',(0,0,.21),.34,.4,B,chair,16,bev=.05)
  box('Chair foot',(0,0,.08),(.93,.88,.16),D,chair,.10)
  box('Seat armor',(0,0,.46),(1.02,.92,.17),H,chair,.13)
  box('Seat cushion',(0,-.03,.58),(.82,.77,.15),CHAIR,chair,.09)
  box('Chair back frame',(0,.43,1.03),(1.04,.22,1.30),IV,chair,.15,rot=(math.radians(-8),0,0))
  box('Chair back cushion',(0,.31,1.06),(.79,.18,1.14),CHAIR,chair,.10,rot=(math.radians(-8),0,0))
  box('Head crest',(0,.43,1.68),(.66,.24,.25),AU,chair,.07)
  for sg in [-1,1]:
   box('Armrest post',(sg*.47,-.02,.77),(.13,.15,.37),B,chair,.045)
   box('Armrest',(sg*.47,-.03,.94),(.19,.62,.12),H,chair,.045)
   box('Armrest light',(sg*.47,-.16,1.01),(.11,.29,.025),TE if i==1 else CY,chair,.01)
  # feet-on-floor and seat markers orient -Z toward center after glTF conversion
  marker=empty('Socket_Doyen_'+n,((3.78-.71)*cos(a),(3.78-.71)*sin(a),.21),root);marker.rotation_euler=(0,0,a-pi/2)
  empty('Socket_Seat_'+n,(x,y,.21+.58),root).rotation_euler=(0,0,a-pi/2)
  px,py=2.18*cos(a),2.18*sin(a)
  console=empty('Table_Console_'+n,(px,py,1.24),root);console.rotation_euler=(0,0,a-pi/2)
  box('Inset console',(0,0,.055),(.93,.55,.11),D,console,.06)
  box('Control display',(0,0,.119),(.73,.38,.025),GL,console,.03)
  for j in range(3):box('Status lit control',(-.25+j*.25,0,.14),(.12,.22,.025),TE if i==1 else CY,console,.01)
 # perimeter cabinets and screens with restrained engraved lines
 for a in [0,.28,pi-.28,pi,pi+.55,2*pi-.55]:
  cabinet=empty('Service_Console',(7.6*cos(a),7.6*sin(a),.15),root);cabinet.rotation_euler=(0,0,a-pi/2)
  box('Desk support',(0,0,.7),(1.9,.7,1.4),H,cabinet,.12)
  box('Console top',(0,-.1,1.42),(2.05,.95,.15),IV,cabinet,.09)
  box('Display housing',(0,.16,1.78),(1.65,.20,.63),D,cabinet,.06,rot=(.10,0,0))
  box('Display glass',(0,.035,1.78),(1.44,.05,.47),GL,cabinet,.04)
  for j in range(5):box('Display glyph',(-.55+j*.27,.001,1.79),(.16,.018,.13+.04*(j%3)),CY,cabinet,.006)
 # rear sliding door, animated as pair
 for sg in [-1,1]:
  door=empty('Chamber_Door_'+('L' if sg<0 else 'R'),(sg*.93,-9.20,0),root)
  box('Panel',(0,0,1.58),(1.82,.32,3.16),IV,door,.12)
  box('Door vertical insert',(0,.19,1.58),(1.4,.12,2.7),H,door,.1)
  box('Door gold edge',(sg*-.77,.26,1.56),(.10,.06,2.75),AU,door,.015)
  box('Door status rail',(sg*.46,.26,1.55),(.12,.07,1.02),TE,door,.03)
  action(door,'Chamber_Doors','location',[(1,(sg*.93,-9.2,0)),(75,(sg*2.85,-9.2,0)),(150,(sg*2.85,-9.2,0)),(240,(sg*.93,-9.2,0))],'BEZIER')
 box('Rear corridor floor',(0,-10.65,-.13),(3.8,3.2,.26),FLOOR,st,.06)
 for sg in [-1,1]:
  box('Rear corridor wall',(sg*2.0,-10.65,1.6),(.23,3.4,3.2),H,st,.05)
 box('Entrance top lintel',(0,-9.08,3.34),(4.27,.45,.38),AU,st,.06)
 # readable engraved signs in geometry, facing into room
 text_mesh('Elytron name plaque','E L Y T R O N',(0,-8.8,4.12),.38,AU,st,(pi/2,0,pi),.015)
 text_mesh('Council plaque','CONSEIL  DES  CINQ',(0,2.75,1.16),.16,WH,st,(0,0,pi),.006)
 for n,p in [('Socket_Camera_Establish',(0,-7.0,3.5)),('Socket_Camera_Panorama',(0,2.9,2.26)),('Socket_Camera_Veyran',(0,1.0,1.7)),('Socket_Earth_View',(0,14,2.8)),('Socket_Exit',(0,-11.6,.1))]:empty(n,p,root)
 combine_static();export('WAGORA-Elytron-Salle-du-Conseil-animated.glb')
 render_room()
def light(name,typ,loc,energy,color=(1,1,1),size=10,target=(0,0,0)):
 d=bpy.data.lights.new(name,typ);d.energy=energy;d.color=color
 if typ=='AREA':d.shape='DISK';d.size=size
 o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();return o
def setup_render(resx,resy,bg=(.025,.035,.06)):
 sc=bpy.context.scene
 sc.render.engine='CYCLES';sc.cycles.samples=48;sc.cycles.use_denoising=False
 sc.world.color=bg;sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
 sc.render.resolution_x=resx;sc.render.resolution_y=resy;sc.render.resolution_percentage=100;sc.render.image_settings.file_format='PNG'
 sc.render.film_transparent=False;sc.frame_set(1)
 return sc
def shot(sc,n,loc,target,ortho=None,lens=40):
 d=bpy.data.cameras.new(n);o=bpy.data.objects.new(n,d);sc.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();d.clip_end=3000
 if ortho:d.type='ORTHO';d.ortho_scale=ortho
 else:d.lens=lens
 sc.camera=o;sc.render.filepath=str(OUT/'renders'/n);bpy.ops.render.render(write_still=True)
def render_exterior():
 sc=setup_render(1050,760,(.018,.025,.035))
 light('Key Star','SUN',(100,80,150),2.5,(.88,.94,1))
 light('Warm rim','SUN',(-150,-100,50),1.7,(1,.68,.38))
 light('Soft fill','AREA',(0,150,-30),450000,(.36,.62,1),130)
 shot(sc,'Elytron-exterior-3-4.png',(165,205,127),(0,0,0),ortho=213)
 shot(sc,'Elytron-exterior-arriere.png',(142,-188,103),(0,-3,0),ortho=213)
def render_room():
 sc=setup_render(1050,760,(.015,.026,.045))
 # orbital light from the panoramic observation windows and soft warm ceiling panels
 light('Panoramic blue','AREA',(0,8.55,3.0),1700,(.38,.68,1),8,(0,0,1.4))
 light('Ceiling ambient','AREA',(0,0,4.65),1200,(.93,.89,.77),6,(0,0,0))
 light('Front fill','AREA',(0,-6,3.7),750,(.75,.86,1),5,(0,0,1.0))
 light('Side accent','AREA',(-5,0,3.6),480,(.36,.7,1),4,(0,0,1.0))
 shot(sc,'Elytron-salle-du-conseil.png',(0,-7.85,3.6),(0,.75,1.7),lens=24)
 shot(sc,'Elytron-salle-vue-haute.png',(5.5,-5.7,4.6),(0,0,1.2),lens=22)
if __name__=='__main__':
 arg=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
 if not arg or 'exterior' in arg:exterior()
 if not arg or 'room' in arg:room()
