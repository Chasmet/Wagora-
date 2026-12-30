extends Node3D
const Route=preload("res://game/Route.gd")
## Bounded meshes, no physics-body churn, no emitters or new sound streams.
const BOOST_SPEED=75.0/3.6
const BOOST_DURATION=4.0
const NAMES=[["Tronc basculant","Rochers roulants"],["Racines géantes","Liane mobile"],["Wagonnet des mines","Cristaux mobiles"],["Geyser de braise","Dalle brûlante"],["Passerelle de verre","Éclats de verre"],["Avalanche de glace","Bloc de givre"],["Plateforme mobile","Barrière d’Azur"],["Piston mobile","Engrenage"],["Traverses fantômes","Faille de brume"],["Onde orbitale","Cristal instable"]]
const PALETTES=["a36b40","7b9b52","bda6f2","ff7841","80e5e9","b2d8ec","f7ce75","d59859","8a7aca","6ee6ff"]
const Biome=preload("res://game/Biome.gd")
var world
var pads:Array[Dictionary]=[]
var landmark:Node3D
var landmark_d:float=-1000.0
var gold:Node3D
var gold_d:float=0.0
var gold_done=false
var gold_armed=false
var _gold_warning=false

static func paint(w,color:String,glow:float=0.0)->Material:
 return w.material(Color("#"+color),.55,.18,glow)
static func block(w,p:Node3D,size:Vector3,pos:Vector3,mat:Material,roll:float=0.0)->MeshInstance3D:
 var a:MeshInstance3D=w.box_mesh(size,mat)
 a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 p.add_child(a);a.position=pos;a.rotation.z=roll;return a
static func orb(p:Node3D,pos:Vector3,size:Vector3,mat:Material,facets:int=7)->MeshInstance3D:
 var m=SphereMesh.new();m.radius=.5;m.height=1.0;m.radial_segments=facets;m.rings=4
 var a=MeshInstance3D.new();a.mesh=m;a.material_override=mat;a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 p.add_child(a);a.position=pos;a.scale=size;return a
static func cylinder(p:Node3D,pos:Vector3,r:float,h:float,mat:Material)->MeshInstance3D:
 var m=CylinderMesh.new();m.top_radius=r*.87;m.bottom_radius=r;m.height=h;m.radial_segments=8;m.rings=1
 var a=MeshInstance3D.new();a.mesh=m;a.material_override=mat;a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;p.add_child(a);a.position=pos;return a
static func arrow(w,p:Node3D,z:float,mat:Material)->void:
 for side in [-1,1]:
  var part=block(w,p,Vector3(.15,.06,.86),Vector3(side*.29,.25,z),mat)
  part.rotation.y=-side*.70
static func make_obstacle(w,mark:Node3D,e:Dictionary,ch:int,sector:int)->void:
 var variant=int(e.get("variant",(sector+int(e.d))%2))
 e["obstacle_name"]=NAMES[ch][variant]
 var rig=Node3D.new();mark.add_child(rig);e["obstacle_rig"]=rig;e["variant"]=variant
 var color=PALETTES[ch]
 var body=paint(w,color);var dark=paint(w,"333b42");var bright=paint(w,color,1.35);var warn=paint(w,"ffc36b",1.0)
 # Permanent warnings on both sides, low enough to preserve visibility.
 for s in [-1,1]:
  block(w,mark,Vector3(.22,.14,1.35),Vector3(s*.99,.23,0.0),warn)
 match ch:
  0,1:
   if variant==0 or ch==1:
    var log=cylinder(rig,Vector3(0,.40,0),.34,2.50,body);log.rotation.z=PI*.5
    for s in [-1,1]:
     cylinder(rig,Vector3(s*.95,.48,.03),.17,.82,dark).rotation.z=s*.7
    if ch==1:
     for s in [-1,1]:
      var vine=cylinder(rig,Vector3(s*.56,.52,.06),.11,.84,bright);vine.rotation.z=s*.65
   else:
    for s in [-1,0,1]:orb(rig,Vector3(s*.67,.37,0),Vector3(.85,.76,.76),body if s else dark,5)
  2:
   if variant==0:
    block(w,rig,Vector3(1.70,.47,.86),Vector3(0,.48,0),dark)
    block(w,rig,Vector3(1.45,.25,.7),Vector3(0,.80,0),body)
    for s in [-1,1]:orb(rig,Vector3(s*.64,.22,.02),Vector3(.45,.45,.45),dark)
   else:
    for s in [-1,0,1]:
     var c=cylinder(rig,Vector3(s*.65,.47,0),.32,.90,body);c.rotation.z=s*.38
     orb(rig,Vector3(s*.65,.8,0),Vector3(.42,.52,.42),bright,5)
  3:
   for s in [-1,0,1]:
    cylinder(rig,Vector3(s*.58,.40,0),.26,.66,body)
    orb(rig,Vector3(s*.58,.78,0),Vector3(.38,.76,.39),bright,6)
  4,6,8:
   var slab=block(w,rig,Vector3(2.42,.19,1.03),Vector3(0,.38,0),body)
   slab.rotation.x=.22
   for s in [-1,1]:
    block(w,rig,Vector3(.19,.28,1.03),Vector3(s*.71,.51,0),bright,s*.23)
   block(w,rig,Vector3(.14,.41,.19),Vector3(0,.47,.08),warn,.38)
  5:
   for s in [-1,0,1]:orb(rig,Vector3(s*.69,.42,0),Vector3(.82,.92,.78),body if s else bright,5)
  7:
   block(w,rig,Vector3(2.4,.51,.73),Vector3(0,.42,0),dark)
   block(w,rig,Vector3(2.26,.18,.81),Vector3(0,.68,0),bright)
   for s in [-1,1]:cylinder(rig,Vector3(s*.92,.29,0),.19,.54,body)
  9:
   for s in [-1,0,1]:
    var shard=orb(rig,Vector3(s*.67,.47,0),Vector3(.62,.90,.63),bright,5);shard.rotation.z=s*.3
 w.beacon(mark,"▲",Color("#ffdb79"),1.70)

static func animate_obstacle(e:Dictionary,rel:float,ch:int)->void:
 if not e.has("obstacle_rig") or not is_instance_valid(e.obstacle_rig):return
 var rig:Node3D=e.obstacle_rig
 # Track-distance animation makes the arrival predictable at all frame rates.
 # By eight metres, the obstacle has settled across the track.
 var moving:float=1.0-smoothstep(8.0,33.0,rel)
 var incoming:float=1.0-moving
 match ch:
  0,2,5:rig.position.x=float(e.side)*2.65*incoming;rig.rotation.z=float(e.side)*incoming*.75
  1:rig.rotation.z=float(e.side)*incoming*.9
  3:rig.position.y=-.83*incoming
  4,6,8:rig.rotation.x=incoming*1.12-.13
  7:rig.position.y=-.71*incoming
  9:rig.position.x=float(e.side)*1.6*incoming;rig.rotation.y=incoming*1.4
 if int(e.variant)==1 and ch not in [3,7]:
  rig.position.y=sin(rel*.20)*.05 if rel>8.0 else 0.0

func _point(d:float,offset:float=0.0)->Vector3:
 return world.position_at(d)+world.right_at(d)*offset
func _anchor(d:float,offset:float=0.0)->Node3D:
 var a=Node3D.new();add_child(a);a.position=_point(d,offset);a.rotation.y=world.heading_at(d);return a

func plan_pads()->Array[float]:
 return Route.pad_positions(world.total,world.branch_start)

func prepare(w)->void:
 world=w
 var blue=paint(w,"42e9fb",1.85);var navy=paint(w,"16496b");var amber=paint(w,"f3c76d",.6)
 for at in plan_pads():
  var a=_anchor(at)
  a.basis=w.track_frame(at)
  for z in [-1.25,0.0,1.25]:
   block(w,a,Vector3(1.79,.10,.80),Vector3(0,.18,z),navy)
   arrow(w,a,z,blue)
  for s in [-1,1]:
   block(w,a,Vector3(.18,.15,3.8),Vector3(s*.94,.22,0),blue)
  w.beacon(a,"»»",Color("#73f4ff"),1.45)
  pads.append({"d":at,"node":a,"done":false,"id":pads.size()})
 var p:Dictionary=w.junction
 gold_d=w.branch_start+float(p.gold_at)
 gold=_anchor(gold_d,w.bypass(gold_d,int(p.treasure)))
 if p.challenge=="jump":
  block(w,gold,Vector3(1.75,.34,.60),Vector3(0,.34,0),amber)
  for side in [-1,1]:
   block(w,gold,Vector3(.18,.70,.24),Vector3(side*.92,.39,0),navy)
 # Une vraie caisse visible devant l'arrivée, avec un repère de saut si nécessaire.
 var gift_y=1.1 if p.challenge=="jump" else .62
 block(w,gold,Vector3(.63,.53,.53),Vector3(0,gift_y,0),amber)
 var ribbon=paint(w,"ffd970",.8)
 block(w,gold,Vector3(.13,.56,.56),Vector3(0,gift_y,0),navy)
 block(w,gold,Vector3(.67,.13,.56),Vector3(0,gift_y,0),navy)
 block(w,gold,Vector3(.73,.12,.58),Vector3(0,gift_y+.28,0),ribbon)
 w.beacon(gold,("▲ " if p.challenge=="jump" else "")+"+"+str(p.bonus),Color("#ffda71"),1.95)
 _build_landmark()

func restore(data:Dictionary,d:float)->void:
 var consumed:Array=data.get("boost_pads",[]).map(func(v):return int(v))
 for pad in pads:
  pad.done=pad.id in consumed or pad.d<=d
  pad.node.visible=not pad.done
 gold_done=bool(data.get("gold_done",false)) or d>gold_d+.3
 gold_armed=bool(data.get("gold_armed",false)) and not gold_done
 gold.visible=not gold_done

func nearest_pad(d:float)->Dictionary:
 for pad in pads:
  if not pad.done and pad.d>=d-.3:return pad
 return {}

func tick(d:float)->void:
 for pad in pads:
  pad.node.visible=not pad.done and pad.d-d>=-4.0 and pad.d-d<86.0
 if is_instance_valid(gold):gold.visible=not gold_done and absf(d-gold_d)<55
 if is_instance_valid(landmark):landmark.visible=absf(d-landmark_d)<96

func _build_landmark()->void:
 # Une seule arche, réservée aux gares, ou une source au bord de l'eau.
 # Le repère est fixé à la hauteur du rail, même sur une forte déclivité.
 if world.biome.place not in [Biome.DEPOT,Biome.WATER]:return
 landmark_d=33.0
 landmark=_anchor(landmark_d)
 var stone=paint(world,PALETTES[world.chapter]);var trim=paint(world,"344a58");var light=paint(world,"83e9e9",1.0)
 if world.biome.place==Biome.DEPOT:
  for s in [-1,1]:
   var col=block(world,landmark,Vector3(.75,5.2,.9),Vector3(s*2.85,1.8,0),stone);col.rotation.z=s*.12
   orb(landmark,Vector3(s*2.55,3.8,0),Vector3(.69,.75,.9),light,6)
  block(world,landmark,Vector3(5.3,.55,.95),Vector3(0,4.62,0),trim)
 else:
  for i in 3:
   var p=Vector3(4.5+i*.35,2.55,-1.7+i*1.45)
   orb(landmark,p+Vector3(1.0,.12,0),Vector3(2.9,6.4,2.0),trim,5)
   block(world,landmark,Vector3(.23,5.3,1.1),p,light,.10)
   orb(landmark,p+Vector3(0,-2.5,0),Vector3(1.8,.26,1.3),paint(world,"55bdca",.25),8)
