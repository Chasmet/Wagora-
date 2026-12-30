extends Node3D
const SurfaceDetail=preload("res://game/SurfaceDetail.gd")
const Chapters=preload("res://game/Chapters.gd")
const FaunaLife=preload("res://game/FaunaLife.gd")
const Route=preload("res://game/Route.gd")
const Biome=preload("res://game/Biome.gd")
const Adventure=preload("res://game/Adventure.gd")
var adventure
const Junction=preload("res://game/Junction.gd")
var junction:Dictionary={}
var dynamic_camera=true
var boosting=false
var bank=0.0
var rail_gaps:Dictionary={}
var loop=preload("res://game/Loop.gd").new()
var biome
var sector=0
var mile_index:PackedInt32Array=[]
var next_cull=-100.0
var next_boss_move=""
var boss_stage=0
var nim_cast=0.0
var nim_intercept_d=-1.0
var nim_intercept_time=0.0
var nim_state="scout"
var safe_mobile=false
var trail_nodes:Array[MeshInstance3D]=[]
var spark_nodes:Array[MeshInstance3D]=[]
var spark_origin:Vector3
var pulse_beam:MeshInstance3D
var pulse_remaining=0.0
var trail_cadence=0.0
var trail_index=0
var nim_lead=4.0
var nim_lateral=2.2
var nim_height=1.6
var kovi_action=""
var kovi_action_time=0.0
var material_cache={}
var opened_signals:Array[Dictionary]=[]
var steering=0.0
var brake_fx=false
var shocks=0.0
var boss_time=0.0
var run_d=0.0
var world_events:Array[Dictionary]=[]
var arch:Node3D
var warp_ring:Node3D
var fork:Node3D
var fork_signs=[]
var intent=0
var lane_lights:Dictionary={}
var fauna
const HERO="res://assets/glb/characters/WAGORA-Kovi-animated.glb"
const WAGON="res://assets/glb/wagons/WAGORA-Sillage-animated.glb"
const NIM="res://assets/glb/creatures/WAGORA-Nim-animated.glb"
const PIECE="res://assets/glb/collectibles/WAGORA-Objet-01-Piece-des-Voies-animated.glb"
const GIFT="res://assets/glb/collectibles/WAGORA-Objet-02-Cadeau-du-Sillage-animated.glb"
const ARC=PI/4.0
const RADIUS=9.5
var chapter=0
var segments:Array[Dictionary]=[]
var total=0.0
var rng=RandomNumberGenerator.new()
var wagon:Node3D
var hero:Node3D
var nim:Node3D
var nim_light:OmniLight3D
var camera:Camera3D
var env:WorldEnvironment
var sun:DirectionalLight3D
var scenery:Node3D
var boss:Node3D
var enemies:Array[Dictionary]=[]
var items:Array[Dictionary]=[]
var gates:Array[Dictionary]=[]
var time=0.0
var wagon_model:Node3D
var kovi_model:Node3D
var nim_model:Node3D
var stage_names:Array[String]=[]
var camera_first=true
var graphic_profile=0
var land_material:StandardMaterial3D
var flash:OmniLight3D
var burst_timer=0.0
var branch_mesh:Node3D
var branch_offset=0.0
var branch_start=0.0
var foot_model:Node3D
var water_mesh:MeshInstance3D
var end_view=false

func material(color:Color, roughness:float=0.9, metal:float=0.0, emission:float=0.0)->StandardMaterial3D:
 var m=StandardMaterial3D.new()
 m.albedo_color=color;m.roughness=roughness;m.metallic=metal
 if emission>0:
  m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=emission
 return m

func spawn_asset(path:String,parent:Node3D,where:Vector3=Vector3.ZERO,angle:float=0.0,scale_value:Vector3=Vector3.ONE,animation:String="")->Node3D:
 if not ResourceLoader.exists(path):
  push_error("Asset absent: "+path);return null
 var scene=load(path)
 if not scene is PackedScene:
  push_error("Asset non importé: "+path);return null
 var obj=scene.instantiate() as Node3D
 parent.add_child(obj)
 _improve_texture_filter(obj)
 if graphic_profile<2 and (path==HERO or path==WAGON or path.begins_with("res://assets/glb/bosses/")):
  SurfaceDetail.dress(obj)
 obj.position=where;obj.rotation.y=angle;obj.scale=scale_value
 if animation!="": play_animation(obj,animation)
 return obj

func _improve_texture_filter(root:Node)->void:
 for mi in root.find_children("*","MeshInstance3D",true,false):
  if not mi.mesh:continue
  for i in mi.mesh.get_surface_count():
   var mat=mi.get_active_material(i)
   if mat is BaseMaterial3D and not material_cache.has(mat.get_instance_id()):
    material_cache[mat.get_instance_id()]=true
    # Imported GLB atlases may be authored without mipmaps. Linear sampling
    # avoids incomplete textures on Android Compatibility.
    if is_instance_valid(mat.albedo_texture):mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
func play_animation(root:Node,desired:String,loop:bool=true)->void:
 if not is_instance_valid(root):return
 var p=root.find_child("AnimationPlayer",true,false) as AnimationPlayer
 if not p:return
 if not p.has_animation(desired):
  var names=p.get_animation_list()
  if names.is_empty():return
  desired=names[0]
 if p.assigned_animation==desired and (p.is_playing() or not loop):return
 var mode=Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
 if p.get_animation(desired).loop_mode!=mode:p.get_animation(desired).loop_mode=mode
 p.play(desired,0.22)

func create(ch:int,quality:int=0,zone:int=0,plan:Dictionary={})->void:
 chapter=ch;sector=zone;junction=plan if not plan.is_empty() else Junction.plan(Junction.DEFAULT_SEED,ch,zone);graphic_profile=quality;rng.seed=12371+ch*173+sector*501
 scenery=Node3D.new();scenery.name="Secteurs";add_child(scenery)
 setup_light();build_rails()
 biome=Biome.new();add_child(biome);biome.populate(self,chapter,sector,graphic_profile)
 spawn_entities()
 adventure=Adventure.new();adventure.name="AventureRail";add_child(adventure);adventure.prepare(self)
 fauna=FaunaLife.new();fauna.name="FauneVivante";add_child(fauna);fauna.populate(self,chapter,total,graphic_profile)
 camera=Camera3D.new();camera.fov=61;camera.near=0.09;camera.far=460
 add_child(camera);camera.current=true
 update_scene(3.0,0.0,0.0,false,0.0,0.0,3.0,0.0,true)

func setup_light()->void:
 env=WorldEnvironment.new();var e=Environment.new();var sky=Sky.new()
 var sm=ProceduralSkyMaterial.new();sm.sky_top_color=Chapters.SKIES[chapter].darkened(0.42)
 sm.sky_horizon_color=Chapters.SKIES[chapter].lightened(0.18)
 sm.ground_bottom_color=Chapters.GROUND[chapter].darkened(0.5);sm.ground_horizon_color=Chapters.SKIES[chapter]
 sm.sun_angle_max=8.0;sm.sun_curve=0.15;sky.sky_material=sm
 e.background_mode=Environment.BG_SKY;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 e.ambient_light_color=Chapters.SKIES[chapter];e.ambient_light_energy=0.46
 e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 e.glow_enabled=graphic_profile<2 and not safe_mobile;e.glow_intensity=0.65;e.glow_bloom=0.08
 e.fog_enabled=true;e.fog_light_color=Chapters.SKIES[chapter];e.fog_density=0.0038 if chapter!=8 else 0.010
 e.fog_sky_affect=0.10
 env.environment=e;add_child(env)
 sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-37,-34,0);sun.light_color=Chapters.LIGHT[chapter]
 sun.light_energy=1.35;sun.shadow_enabled=not safe_mobile and graphic_profile<3;sun.directional_shadow_max_distance=32 if safe_mobile else 75 if graphic_profile==0 else 40
 add_child(sun)
 flash=OmniLight3D.new();flash.light_color=Color("#ffb05e");flash.omni_range=7;flash.light_energy=0;add_child(flash)

func loop_clearance(d:float)->bool:
 return loop.index>=0 and absf(loop.mid-d)<20.0

func build_rails()->void:
 if junction.is_empty():junction=Junction.plan(Junction.DEFAULT_SEED,chapter,sector)
 segments=Route.layout(chapter,sector)
 total=float(segments[-1].start)+float(segments[-1].length)
 branch_start=Route.fork_at(chapter,sector,total)
 loop.prepare(segments,total,chapter,sector)
 # Une rupture de rail utilise son événement de saut, sans double obstacle.
 for event in Route.events(chapter,sector,total):
  if rail_gaps.size()>=1:break
  if event.kind!="jump" or chapter not in [0,2,4,5,8] or (chapter==0 and sector==0):continue
  if absf(event.d-branch_start)<38 or loop_clearance(event.d):continue
  for i in range(1,segments.size()-1):
   var seg:Dictionary=segments[i]
   if seg.curve!=0:continue
   if event.d-seg.start>=1.55 and seg.start+seg.length-event.d>=1.55:
    rail_gaps[i]=float(event.d);break
 mile_index.resize(ceili(total)+2)
 for i in segments.size():
  var seg=segments[i]
  for k in range(ceili(seg.start),ceili(seg.start+seg.length)):mile_index[k]=i
 _grade_mesh()
 loop.build(self)
 _build_switch()

# Rails et traverses suivent la même courbe que les roues, y compris au
# sommet. Les deux longerons rejoignent exactement l'écartement de l'aiguille.
func track_frame(d:float)->Basis:
 var lateral=right_at(d)
 var tangent=(position_at(d+.12)-position_at(d-.12)).normalized()
 var up=tangent.cross(lateral).normalized()
 return Basis(lateral,up,lateral.cross(up))

func rail_finish(mat:StandardMaterial3D,id:String)->StandardMaterial3D:
 if graphic_profile>=2:return mat
 return SurfaceDetail.finish(mat,id)

func _grade_mesh()->void:
 var steel:Array[Transform3D]=[]
 var ties:Array[Transform3D]=[]
 var edging:Array[Transform3D]=[]
 var lamps:Array[Transform3D]=[]
 var timber=Chapters.GROUND[chapter].lerp(Color("#955732"),.77)
 var base=BoxMesh.new();base.size=Vector3.ONE
 for i in segments.size():
  var seg=segments[i]
  if seg.start>=branch_start-.001 and seg.start<branch_start+Route.FORK_LENGTH-.001:continue
  if loop.index>=0 and absi(i-loop.index)<=1:continue
  var gap=float(rail_gaps.get(i,-10))
  var parts=ceili((loop.measured(seg.start+seg.length)-loop.measured(seg.start))/.52)
  for j in parts:
   var a:float=seg.start+seg.length*j/parts
   var b:float=seg.start+seg.length*(j+1)/parts
   var d=(a+b)*.5
   if absf(d-gap)<1.07:continue
   var v=position_at(a);var w=position_at(b)
   var frame=track_frame(d)
   var center=(v+w)*.5
   var front=(w-v).normalized()
   var high=absf(front.y)>.27
   for side in [-1,1]:
    var x:float=.55*side
    var u=v+right_at(a)*x;var end=w+right_at(b)*x
    var dir=(end-u).normalized()
    var rail_basis=Basis(frame.x,dir.cross(frame.x).normalized(),dir)
    var pos=(u+end)*.5+frame.y*.06
    steel.append(Transform3D(rail_basis.scaled_local(Vector3(.19,.2,u.distance_to(end)+.035)),pos))
    if high and j%2==0:
     edging.append(Transform3D(frame.scaled_local(Vector3(.09,.08,.28)),center+frame.x*side*.88+frame.y*.02))
    if absf(d-gap)<1.65:
     lamps.append(Transform3D(frame.scaled_local(Vector3(.23,.17,.22)),pos+frame.y*.12))
   ties.append(Transform3D(frame.scaled_local(Vector3(1.95,.22,.28)),center-frame.y*.13))
 multimesh(base,rail_finish(material(Color("#adb6b5"),.34,.62),"acier"),steel,false)
 multimesh(base,rail_finish(material(timber.lightened(.06) if graphic_profile<2 else timber,.75),"bois"),ties,false)
 if not edging.is_empty():multimesh(base,material(Chapters.SKIES[chapter].lightened(.28),.3,.15,.85),edging,false)
 if not lamps.is_empty():multimesh(base,material(Color("#ff9936"),.4,.15,1.3),lamps,false)

func _build_switch()->void:
 branch_mesh=Node3D.new();branch_mesh.name="Aiguillage";scenery.add_child(branch_mesh)
 var cube=BoxMesh.new();cube.size=Vector3.ONE
 var rails:Array[Transform3D]=[]
 var ties:Array[Transform3D]=[]
 for side in [1,-1]:
  var lights:Array[Transform3D]=[]
  var tint=Color("#ffb63e") if side==int(junction.treasure) else Color("#4deabe")
  for i in 48:
   var d=branch_start+float(i)*.5
   var a=position_at(d)+right_at(d)*bypass(d,side)
   var b=position_at(d+.5)+right_at(d+.5)*bypass(d+.5,side)
   var forward=(b-a).normalized()
   var lateral=Vector3(forward.z,0,-forward.x)
   var basis=Basis(lateral,Vector3.UP,forward)
   var p=(a+b)*.5
   var length=a.distance_to(b)+.03
   for x in [-.55,.55]:
    rails.append(Transform3D(basis.scaled_local(Vector3(.21,.20,length)),p+lateral*x+Vector3.UP*.06))
   ties.append(Transform3D(basis.scaled_local(Vector3(1.92,.21,.3)),p-Vector3.UP*.13))
   if i>=3 and i<45:
    var edge=p+lateral*side*.88
    lights.append(Transform3D(basis.scaled_local(Vector3(.085,.075,length)),edge+Vector3.UP*.08))
    if i%4==0:lights.append(Transform3D(basis.scaled_local(Vector3(.2,.13,.24)),edge+Vector3.UP*.12))
  var mat=material(tint,.32,.18,.65)
  lane_lights[side]=mat
  _branch_batch(cube,mat,lights)
 _branch_batch(cube,rail_finish(material(Color("#a2acae"),.34,.62),"acier"),rails)
 _branch_batch(cube,rail_finish(material(Color("#74513b")),"bois"),ties)

func update_junction_signs(inventory:Dictionary)->void:
 for i in fork_signs.size():
  var stem:Node3D=fork_signs[i]
  var sign_label:Label3D=stem.get_child(0)
  var value=Junction.sign(junction,1 if i==0 else -1,inventory)
  if sign_label.text!=value:sign_label.text=value

func select_track(choice:int)->void:
 intent=choice
 for side in lane_lights:
  var selected=choice==side
  var mat:StandardMaterial3D=lane_lights[side]
  mat.emission_energy_multiplier=1.65 if selected else (.65 if choice==0 else .06)
  if fork_signs.size()==2:
   var sign_node:Node3D=fork_signs[0 if side==1 else 1]
   sign_node.visible=choice==0 or selected

func _branch_batch(mesh:Mesh,mat:Material,transforms:Array[Transform3D])->void:
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh
 mm.instance_count=transforms.size()
 for i in mm.instance_count:mm.set_instance_transform(i,transforms[i])
 var node=MultiMeshInstance3D.new();node.multimesh=mm;node.material_override=mat
 if safe_mobile:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 branch_mesh.add_child(node)
func segment_point(s:Dictionary,t:float)->Vector3:
 var c=float(s.curve);var local=Vector3(0,float(s.slope)*t,8*t)
 if c!=0.0:local=Vector3(c*RADIUS*(1.0-cos(ARC*t)),0,RADIUS*sin(ARC*t))
 local.y=loop.relief.sample(float(s.start)+s.length*t)
 var o:Vector3=s.p
 o.y=0
 return o+local.rotated(Vector3.UP,float(s.angle))
func segment_at(d:float)->Dictionary:
 var n=clampf(d,0,total-0.002)
 var i=mile_index[int(n)]
 if i+1<segments.size() and n>=float(segments[i+1].start):i+=1
 return segments[i]
func position_at(d:float)->Vector3:
 var s=segment_at(d);return segment_point(s,clampf((d-float(s.start))/float(s.length),0.0,1.0))
func heading_at(d:float)->float:
 var s=segment_at(d);return float(s.angle)+float(s.curve)*ARC*clampf((d-float(s.start))/float(s.length),0,1)
func right_at(d:float)->Vector3:return Vector3.RIGHT.rotated(Vector3.UP,heading_at(d))
func bypass(d:float,side:int)->float:
 if side==0 or d<=branch_start or d>=branch_start+Route.FORK_LENGTH:return 0.0
 return Junction.offset(junction,(d-branch_start)/Route.FORK_LENGTH,side,chapter,sector)
func ground_y(d:float,x:float)->float:
 if is_instance_valid(biome):return biome.terrain_height(self,d,x)
 return position_at(d).y-0.43
func box_mesh(size:Vector3,mat:Material)->MeshInstance3D:
 var m=BoxMesh.new();m.size=size
 var o=MeshInstance3D.new();o.mesh=m;o.material_override=mat;return o
func beam(parent:Node3D,a:Vector3,b:Vector3,width:float,mat:Material)->void:
 var obj=box_mesh(Vector3(width,width,a.distance_to(b)),mat);parent.add_child(obj);obj.position=(a+b)*0.5;obj.look_at(b,Vector3.UP)
func multimesh(mesh:Mesh,mat:Material,transforms:Array[Transform3D],shadow:bool=true)->void:
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=transforms.size()
 for i in range(transforms.size()):mm.set_instance_transform(i,transforms[i])
 var node=MultiMeshInstance3D.new();node.multimesh=mm;node.material_override=mat
 if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 scenery.add_child(node)
func mesh_bounds(root:Node3D)->AABB:
 var result=AABB();var first=true
 var meshes=root.find_children("*","MeshInstance3D",true,false)
 if root is MeshInstance3D:meshes.append(root)
 for child in meshes:
  var mi=child as MeshInstance3D
  if not mi.mesh:continue
  var local_xform=root.global_transform.affine_inverse()*mi.global_transform
  var transformed=local_xform*mi.get_aabb()
  result=transformed if first else result.merge(transformed);first=false
 return result
func spawn_entities()->void:
 wagon=Node3D.new();wagon.name="Sillage";add_child(wagon)
 wagon_model=spawn_asset(WAGON,wagon,Vector3.ZERO,0,Vector3.ONE*2.0,"Sillage_Idle")
 hero=Node3D.new();hero.name="Kovi";wagon.add_child(hero);hero.position=Vector3(0,0.43,-0.14)
 kovi_model=spawn_asset(HERO,hero,Vector3.ZERO,0,Vector3.ONE*1.40,"Kovi_Drive_Wagon")
 foot_model=Node3D.new();foot_model.name="Kovi_A_Pied";add_child(foot_model)
 spawn_asset(HERO,foot_model,Vector3.ZERO,0,Vector3.ONE*1.5,"Kovi_Idle_Breathe");foot_model.visible=false
 nim=Node3D.new();nim.name="Nim";add_child(nim)
 nim_model=spawn_asset(NIM,nim,Vector3.ZERO,0,Vector3.ONE*2.6,"Nim_Idle_Hover")
 var gl=SphereMesh.new();gl.radius=0.31;gl.height=0.62
 var halo=MeshInstance3D.new();halo.mesh=gl
 var hm=material(Color(0.63,0.38,1.0,0.095),0.2,0,1.6);hm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;hm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 halo.material_override=hm;nim.add_child(halo);halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 nim_light=OmniLight3D.new();nim_light.light_color=Color("#bea2ff");nim_light.omni_range=3.0;nim_light.light_energy=1.8;nim.add_child(nim_light)
 # Reusable emissive geometry: no runtime particle allocation, frees or GPU emitters.
 var sparkle=SphereMesh.new();sparkle.radius=.045;sparkle.height=.09;sparkle.radial_segments=6;sparkle.rings=4
 sparkle.material=material(Color("#eac5ff"),0.27,0.0,2.1)
 for i in range(8):
  var bead=MeshInstance3D.new();bead.mesh=sparkle;bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(bead);bead.hide();trail_nodes.append(bead)
 var ember=SphereMesh.new();ember.radius=.075;ember.height=.15;ember.radial_segments=5;ember.rings=3
 ember.material=material(Color("#ffbe6e"),0.5,0,1.5)
 for i in range(12):
  var spark=MeshInstance3D.new();spark.mesh=ember;spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(spark);spark.hide();spark_nodes.append(spark)
 pulse_beam=box_mesh(Vector3.ONE,material(Color("#ebbcff"),0.4,0,2.75));add_child(pulse_beam)
 pulse_beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;pulse_beam.hide()
 # Bunches of coins describe the curve rather than filling the vanishing point.
 var gifts=[GIFT,PIECE]
 var sizes=[0.0,0.0]
 var centers=[Vector3.ZERO,Vector3.ZERO]
 var coin_positions=Route.coin_positions(chapter,sector,total)
 for i in coin_positions.size():
  var at=coin_positions[i]
  var side=0.0
  var k=0 if (i%15==int(junction.gift_shift)) else 1
  var holder=Node3D.new();holder.name="Objet_%02d"%i;scenery.add_child(holder);holder.position=position_at(at)+Vector3.UP*0.61
  var item=spawn_asset(gifts[k],holder,Vector3.ZERO,heading_at(at),Vector3.ONE,"" if safe_mobile else "Idle")
  if safe_mobile and is_instance_valid(item):item.process_mode=Node.PROCESS_MODE_DISABLED
  if item:
   if sizes[k]==0.0:
    var bounds=mesh_bounds(item)
    sizes[k]=(0.54 if k==0 else 0.39)/maxf(0.01,bounds.size[bounds.size.max_axis_index()])
    centers[k]=bounds.get_center()
   item.position=-(centers[k] as Vector3).rotated(Vector3.UP,heading_at(at))*float(sizes[k]);item.scale=Vector3.ONE*float(sizes[k])
   items.append({"d":at,"side":side,"node":holder,"value":6 if k==0 else 1,"done":false})
 world_events=Route.events(chapter,sector,total)
 for e in world_events:
  if not bool(junction.legacy):
   e.variant=(int(e.variant)+int(junction.hazard_flip))%2
   e.side=int(e.side)*int(junction.hazard_side)
  var mark=Node3D.new();scenery.add_child(mark);mark.position=position_at(e.d);mark.basis=track_frame(e.d);e.node=mark
  match e.kind:
   "attack":
    var foe=spawn_asset(Chapters.enemy_path(chapter),mark,Vector3.UP*0.18,PI,Vector3.ONE,"Alert")
    if foe:
     var bb=mesh_bounds(foe);foe.scale=Vector3.ONE*clampf(1.48/maxf(0.1,bb.size.x),0.38,1.8)
     e.actor=foe
    beacon(mark,"!",Color("#ff6460"),2.32)
   "jump":
    if float(e.d) in rail_gaps.values():
     e["obstacle_name"]="Rail brisé"
     beacon(mark,"▲",Color("#ffb864"),1.50)
    else:Adventure.make_obstacle(self,mark,e,chapter,sector)
   "brake":
    signal_posts(mark,Color("#ff864b"));beacon(mark,"15",Color("#ff9757"),2.48)
   "gate":
    signal_posts(mark,Color("#ffd477"));beacon(mark,"◆",Color("#ffda69"),2.37)
    var rod=box_mesh(Vector3(2.64,0.18,0.2),material(Color("#e49f50"),0.4,0.4,0.25));mark.add_child(rod);rod.position.y=0.68;e["bar"]=rod
    if e.type=="rescue":
     var bag=spawn_asset(GIFT,mark,Vector3(e.side*2.7,0.35,0),0,Vector3.ONE,"Idle")
     if bag:bag.scale=Vector3.ONE*0.7
 fork=Node3D.new();scenery.add_child(fork);fork.position=position_at(branch_start+2);fork.rotation.y=heading_at(branch_start+2)
 for sign_dir in [1,-1]:
  var stem=Node3D.new();fork.add_child(stem);stem.position=Vector3(sign_dir*2.2,0,0)
  beacon(stem,Junction.sign(junction,sign_dir),Color("#ffca4f") if sign_dir==int(junction.treasure) else Color("#59f3bf"),2.5)
  fork_signs.append(stem)
 arch=Node3D.new();scenery.add_child(arch)
 arch.position=position_at(total-16);arch.rotation.y=heading_at(total-16)
 if sector<7:
  signal_posts(arch,Color("#54fad9"))
  warp_ring=ring(arch,1.99,0.045,Color("#5fffd7"));warp_ring.position.y=1.62
  beacon(arch,"► %d/8"%(sector+2) if sector<6 else "BOSS",Color("#64ffcf") if sector<6 else Color("#ffbb68"),3.65)
 else:
  var bd=total-9.0
  boss=spawn_asset(Chapters.boss_path(chapter),scenery,position_at(bd)+Vector3.UP*0.13,heading_at(bd)+PI,Vector3.ONE,"B%02d_Idle"%(chapter+1))
  if boss:
   var bb=mesh_bounds(boss);boss.scale=Vector3.ONE*clampf(4.5/maxf(0.01,bb.size.y),0.34,1.5)
  warp_ring=ring(arch,1.84,0.062,Color("#ff7041"));warp_ring.position.y=1.55;warp_ring.hide()

func ring(parent:Node3D,radius:float,width:float,col:Color)->MeshInstance3D:
 var tor=TorusMesh.new();tor.inner_radius=radius-width;tor.outer_radius=radius+width;tor.rings=32;tor.ring_segments=7
 var o=MeshInstance3D.new();o.mesh=tor;o.rotation.x=PI/2;parent.add_child(o)
 o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;o.material_override=material(col,0.42,0.2,1.35)
 return o
func signal_posts(anchor:Node3D,color:Color)->void:
 var iron=material(Color("#204456"),0.45,0.56)
 var brass=material(Color("#cd9147"),0.32,0.6)
 for side in [-1,1]:
  for part in [[0.38,0.45,0.2,iron],[0.2,2.1,1.1,iron],[0.32,0.12,1.88,brass],[0.29,0.4,2.14,material(color,0.34,0.2,1.25)],[0.39,0.11,2.39,brass]]:
   var m=box_mesh(Vector3(part[0],part[1],part[0]),part[3]);anchor.add_child(m);m.position=Vector3(1.48*side,part[2],0)
func beacon(anchor:Node3D,icon:String,color:Color,y:float)->void:
 var l=Label3D.new();anchor.add_child(l);l.text=icon;l.position.y=y;l.pixel_size=0.011;l.font_size=64;l.modulate=color;l.outline_size=13;l.outline_modulate=Color("#101a28");l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.shaded=false;l.double_sided=true
func open_signal(e:Dictionary)->void:
 if not is_instance_valid(e.node):return
 opened_signals.append({"node":e.node,"until":time+2.6})
 if e.has("bar") and is_instance_valid(e.bar):
  var rod:Node3D=e.bar
  var tw=create_tween().set_parallel(true)
  tw.tween_property(rod,"position",Vector3(-1.28,1.97,0),0.38).set_trans(Tween.TRANS_CUBIC)
  tw.tween_property(rod,"rotation:z",PI*.5,0.38).set_trans(Tween.TRANS_CUBIC)
 kovi_action="Kovi_Interact";kovi_action_time=1.2
func nim_intercept(target_d:float)->void:
 nim_intercept_d=target_d;nim_intercept_time=1.85
func fire_at(target:Vector3)->void:
 nim_cast=0.65
 play_animation(nim_model,"Nim_Defensive_Attack",false)
 var from=nim.position
 if from.distance_to(target)<0.2:return
 if not is_instance_valid(pulse_beam):return
 pulse_beam.scale=Vector3.ONE
 pulse_beam.position=(from+target)*0.5
 var up=Vector3.UP if absf((target-from).normalized().dot(Vector3.UP))<0.98 else Vector3.RIGHT
 pulse_beam.look_at(target,up)
 pulse_beam.scale=Vector3(.062,.062,from.distance_to(target))
 pulse_beam.show();pulse_remaining=.16
func impact(kick:float)->void:
 shocks=kick
 kovi_action="Kovi_Hit_Reaction";kovi_action_time=0.72
func cull(d:float)->void:
 if absf(next_cull-d)<3.0:return
 next_cull=d
 for ev in world_events:
  var distance=float(ev.d)-d
  var opening=false
  for record in opened_signals:
   if record.node==ev.node and time<record.until:opening=true;break
  var on=(not ev.done or opening) and distance>=-7.5 and distance<86
  ev.node.visible=on
  ev.node.process_mode=Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
 for it in items:
  it.node.process_mode=Node.PROCESS_MODE_INHERIT if absf(float(it.d)-d)<64 and not it.done else Node.PROCESS_MODE_DISABLED
 branch_mesh.visible=absf(d-branch_start)<109
 fork.visible=absf(d-branch_start)<69 and d<branch_start+1
 arch.visible=total-d<124.0
 if is_instance_valid(boss):
  boss.visible=total-d<130.0
  boss.process_mode=Node.PROCESS_MODE_INHERIT if boss.visible else Node.PROCESS_MODE_DISABLED
func burst(at:Vector3,enabled:bool)->void:
 if not enabled or safe_mobile:return
 spark_origin=at;flash.position=at+Vector3.UP*0.7
 flash.light_energy=0.0 if safe_mobile else 2.0
 burst_timer=.65
 for spark in spark_nodes:spark.position=at;spark.scale=Vector3.ONE;spark.show()

var orbit=0.0
var tilt=0.0
var board=0.0
var returning=false
var walk=Vector2.ZERO
var entry_pos=Vector2.ZERO
var walking=false
var walk_yaw=0.0
func update_scene(d:float,v:float,dt:float,on_foot:bool,offset:float,jump:float,foot_d:float,foot_side:float,reduced:bool=false)->void:
 time+=dt
 if not is_instance_valid(wagon):return
 var base=position_at(d);var heading=heading_at(d)
 wagon.position=base+right_at(d)*offset+Vector3.UP*(0.16+(0.0 if on_foot else jump)+sin(time*8.0)*minf(v*0.002,0.025))
 var ahead=position_at(d+1.25)-position_at(d-1.25)
 if absf(offset)>0.01:
  ahead+=right_at(d)*(bypass(d+1.25,signi(roundi(offset*200)))-bypass(d-1.25,signi(roundi(offset*200))))
 wagon.rotation=Vector3(-atan2(ahead.y,Vector2(ahead.x,ahead.z).length()),atan2(ahead.x,ahead.z),0.0)
 var lean:float=clampf(-wrapf(heading_at(d+3.0)-heading_at(d-3.0),-PI,PI)*v*.017,-.22,.22)
 bank=lerpf(bank,lean,minf(dt*5,1.0))
 wagon.rotation.z=bank+sin(time*2.4)*minf(v*.0015,.025)
 var inverted=loop.contains(d)
 if inverted:
  wagon.basis=loop.frame(d)
  wagon.position=loop.point(d)+wagon.basis.y*0.16
 hero.visible=not on_foot;foot_model.visible=on_foot
 if on_foot:
  var offset2=walk
  var h=0.0
  if board>0:
   var t=smoothstep(0,.65,board)
   if not returning:t=1-t
   offset2=entry_pos*t
   h=.57*(1-t)+sin(PI*t)*.55
  var fp=position_at(d+offset2.y)+right_at(d+offset2.y)*offset2.x
  fp.y=maxf(ground_y(foot_d,foot_side)+.04,position_at(foot_d).y-.05)+jump+h
  foot_model.position=wagon.position+(fp-wagon.position).limit_length(6.0)
  foot_model.rotation.y=lerp_angle(foot_model.rotation.y,heading+walk_yaw,minf(1,dt*11))
  var motion_name="Kovi_Run" if walking else "Kovi_Idle_Breathe"
  if jump>0:motion_name="Kovi_Jump"
  if kovi_action_time>0:motion_name=kovi_action;kovi_action_time-=dt
  if board>0:motion_name="Kovi_Enter_Wagon" if returning else "Kovi_Exit_Wagon"
  play_animation(foot_model,motion_name,board<=0)
 else:
  kovi_action_time=maxf(0,kovi_action_time-dt)
  var slope_lean:float=clampf(-wagon.rotation.x*.37,-.17,.17)
  var curve_lean:float=clampf(wrapf(heading_at(d+3)-heading_at(d-3),-PI,PI)*.40,-.23,.23)
  hero.rotation.x=lerpf(hero.rotation.x,slope_lean-jump*.065+sin(time*3.1)*.025,minf(1,dt*6))
  hero.rotation.z=lerpf(hero.rotation.z,-curve_lean+sin(time*5.7)*minf(.035,v*.004),minf(1,dt*7))
  hero.position.y=.43+sin(time*6.8)*minf(.026,v*.0028)
  var pose:String="Kovi_Drive_Wagon" if v>0.6 else "Kovi_Idle_Look_Around" if fmod(time,11.0)>6.5 else "Kovi_Idle_Breathe"
  if jump>.18:pose="Kovi_Jump"
  elif kovi_action_time>0:pose=kovi_action
  elif brake_fx and v>1:pose="Kovi_Roll_Defense"
  elif v>1 and fmod(time,17.0)>14.2:pose="Kovi_Sit_Wagon"
  play_animation(kovi_model,pose,pose not in ["Kovi_Interact","Kovi_Hit_Reaction","Kovi_Jump","Kovi_Roll_Defense"])
 play_animation(wagon_model,"Sillage_Brake" if brake_fx and v>0.5 else "Sillage_Roll_Fast" if v>10 else "Sillage_Roll_Cruise" if v>1.0 else "Sillage_Idle")
 var focus=foot_model.position if on_foot else wagon.position
 if is_instance_valid(fauna):fauna.tick(dt,focus,foot_d if on_foot else d,graphic_profile)
 # Independent companion: intent-driven scouting, threat response, flanking,
 # falling back and resting. Route-relative offsets prevent solver drift.
 var phase=fmod(time+float(sector*7+chapter*3),38.0)
 var lead:float=0;var lateral:float=2.3;var hover:float=1.65
 var anim="Nim_Idle_Hover"
 var threat:Dictionary={}
 for e in world_events:
  if not e.done and e.kind=="attack" and e.d>d and e.d-d<26:
   threat=e;break
 nim_intercept_time=maxf(0,nim_intercept_time-dt)
 if nim_intercept_time>0:
  nim_state="defense";lead=clampf(nim_intercept_d-d-1.6,-4.0,12.0);lateral=-2.2;hover=1.75;anim="Nim_Defensive_Attack"
 elif not threat.is_empty() and v>0.4:
  nim_state="investigate";lead=clampf(float(threat.d)-d-4.0,3.8,11.5);lateral=2.2;hover=2.15;anim="Nim_Inspect"
 elif phase<10.0:
  nim_state="scout";lead=7.6 if v>1 else 3.2;lateral=1.5+sin(time*.61)*1.1;hover=2.05;anim="Nim_Fly_Fast" if v>8 else "Nim_Fly_Forward"
 elif phase<16.0:
  nim_state="explore_left";lead=3.0;lateral=-3.6;hover=1.9;anim="Nim_Fly_Left"
 elif phase<24.0:
  nim_state="trail";lead=-4.5 if v>1 else -2.5;lateral=-1.7;hover=1.5;anim="Nim_Fly_Backward"
 elif phase<31.5:
  nim_state="explore_right";lead=2.5;lateral=3.4;hover=2.2;anim="Nim_Curious"
 elif phase<35.5 and not on_foot:
  nim_state="rest";lead=-0.16;lateral=.22;hover=.72;anim="Nim_Rest"
 else:
  nim_state="return";lead=1.3;lateral=1.75;hover=1.75;anim="Nim_Fly_Right"
 if on_foot:lead=clampf(lead,-3.0,3.0)
 if v<.4:lead=clampf(lead,-3.5,4.0)
 nim_lead=lerpf(nim_lead,lead,minf(1,dt*1.65));nim_lateral=lerpf(nim_lateral,lateral,minf(1,dt*2.35));nim_height=lerpf(nim_height,hover,minf(1,dt*2.8))
 var anchor_d:float=clampf((foot_d if on_foot else d)+nim_lead,1.0,total-4.0)
 var target:Vector3=position_at(anchor_d)+right_at(anchor_d)*nim_lateral+Vector3.UP*(nim_height+.17*sin(time*2.6))
 if not on_foot:
  target+=right_at(anchor_d)*offset*(1.0-clampf(absf(nim_lead)/6.0,0,1))
 if on_foot:target=focus+Vector3(1.15+.42*sin(time*1.9),1.4+.22*cos(time*2.7),.65).rotated(Vector3.UP,heading)
 elif nim_state=="rest":target=wagon.position+wagon.basis*Vector3(.22,.72,-.16)
 elif not inverted:
  target.y=maxf(target.y,ground_y(anchor_d,nim_lateral)+0.75)
 if inverted:
  target=focus+wagon.basis*Vector3(1.35,1.45+sin(time*2.0)*.14,.90)
  nim.basis=wagon.basis
 elif camera_first:nim.position=target
 if inverted:nim.position=target
 else:
  var motion:Vector3=target-nim.position
  nim.position=nim.position.lerp(target,1.0-exp(-dt*(5.2 if v>8 else 3.8)))
  var aim_yaw:float=heading_at(anchor_d)
  if motion.length_squared()>.06:aim_yaw=atan2(motion.x,motion.z)
  nim.rotation=Vector3(0,lerp_angle(nim.rotation.y,aim_yaw,1-exp(-dt*5.5)),sin(time*2.1)*.09)
 nim_light.light_energy=0.0 if safe_mobile else 1.5+sin(time*2.6)*.38+nim_cast*2.0
 trail_cadence+=dt
 if reduced or graphic_profile>=3 or nim_state=="rest":
  for bead in trail_nodes:bead.hide()
 elif trail_cadence>=.075 and trail_nodes.size()>0:
  trail_cadence=0.0
  var bead=trail_nodes[trail_index];bead.position=nim.position+Vector3.UP*.07
  bead.scale=Vector3.ONE;bead.show();trail_index=(trail_index+1)%trail_nodes.size()
 for bead in trail_nodes:
  if bead.visible:
   bead.scale*=exp(-dt*3.5)
   if bead.scale.x<.18:bead.hide()
 if pulse_remaining>0:
  pulse_remaining=maxf(0,pulse_remaining-dt)
  if pulse_remaining<=0:pulse_beam.hide()
 nim_cast=maxf(0.0,nim_cast-dt)
 if nim_cast==0.0:play_animation(nim_model,anim,anim!="Nim_Defensive_Attack")

 var vd=foot_d if on_foot else d
 cull(vd);biome.tick(dt,vd)
 if is_instance_valid(adventure):adventure.tick(vd)
 for obstacle in world_events:
  if obstacle.kind=="jump" and not obstacle.done and obstacle.node.visible:Adventure.animate_obstacle(obstacle,float(obstacle.d)-vd,chapter)
 for en in world_events:
  if en.done or not en.node.visible or not en.has("actor"):continue
  var ed=float(en.d)-vd
  var foe:Node3D=en.actor
  foe.position.x=float(en.side)*2.5*smoothstep(8.0,31.0,ed)+sin(time*2.1+en.d)*clampf((ed-2)/18.0,0.0,1.0)*.36
  foe.position.z=sin(time*1.6)*0.25
  play_animation(foe,"Attack" if ed<7 else "Alert" if ed<24 else "Patrol")
 for it in items:
  if it.done:continue
  var rel=float(it.d)-vd
  it.node.visible=rel>-0.56 and rel<59.0
  if it.node.visible:it.node.rotation.y=sin(it.d*3+time)*0.28
 var target_yaw=heading_at(vd+1.4)
 if not on_foot and not inverted and absf(offset)>.001:
  # Conserver les deux sorties dans le champ et accompagner le virage.
  target_yaw+=.63*wrapf(wagon.rotation.y-heading_at(d),-PI,PI)
 var direct=Vector3(0,0,1).rotated(Vector3.UP,target_yaw)
 # Le regard passe par-dessus la crête avant le wagon, sans perdre
 # la voie à l'écran. Dans la pente, placer la caméra dans le repère du rail.
 var slope=(position_at(vd+3.0).y-position_at(vd-3.0).y)/6.0
 var plunge=clampf((position_at(vd).y-position_at(vd+10.0).y)/9.0,0.0,1.0)
 var pitch=atan(slope)
 var axis=direct*cos(pitch)+Vector3.UP*sin(pitch)
 var normal=Vector3.UP*cos(pitch)-direct*sin(pitch)
 var stable=focus-Vector3.UP*(jump*0.64)
 var desired=stable-axis*(4.85+v*.032)+normal*(2.36+.5*plunge)
 # Garder le dégagement de la tête du convoi à la sortie d'un creux.
 var rear=position_at(vd-5.3*cos(pitch))
 desired.y=maxf(desired.y,rear.y+1.85)
 if on_foot:desired=stable-axis*3.4+normal*1.98
 if not inverted and (absf(orbit)>.001 or absf(tilt)>.001):
  var radius=4.2 if on_foot else 5.7
  var tangent=axis*cos(orbit)+right_at(vd)*sin(orbit)
  var rotated=stable-tangent*radius*cos(tilt)+normal*(2.15+sin(tilt)*radius)
  desired=desired.lerp(rotated,smoothstep(0,.35,absf(orbit)+absf(tilt)))
 if camera_first:camera.position=desired;camera_first=false
 else:camera.position=camera.position.lerp(desired,1.0-exp(-dt*9.5))
 if not inverted:
  # Projeter la position lissée près du rail et vérifier le dégagement
  # après rotation, même lorsque la caméra se trouve en amont du wagon.
  var along=vd
  for k in 5:
   var local_delta=camera.position-position_at(along)
   along=clampf(along+local_delta.dot(Vector3.BACK.rotated(Vector3.UP,heading_at(along))),0,total)
  var across=(camera.position-position_at(along)).dot(right_at(along))
  camera.position.y=maxf(camera.position.y,maxf(position_at(along).y,ground_y(along,across))+1.20)
 var aim=stable+axis*3.15+normal*(.78-.38*plunge)
 if on_foot:aim=stable+direct*2.35+Vector3.UP*.90
 if is_instance_valid(boss) and total-d<38:aim.y+=(1.0-smoothstep(19.0,38.0,total-d))*0.69
 if not inverted:aim=aim.lerp(stable+Vector3.UP*.95,smoothstep(0,.68,absf(orbit)+absf(tilt)))
 camera.look_at(aim,Vector3.UP)
 if inverted:
  # Le repère local reste continu aux deux tangentes verticales.
  var frame=wagon.basis
  camera.position=focus+frame*Vector3(0,2.52,-5.24)
  camera.look_at(focus+frame*Vector3(0,0.89,2.1),frame.y)
 if dynamic_camera and not inverted and not on_foot and not reduced:
  camera.rotate_object_local(Vector3(0,0,1),bank*.20)
 var target_fov=65.0 if inverted else 59.0+v*.32+((5.0*float(boosting)+4.0*plunge) if dynamic_camera and not reduced else 0.0)
 camera.fov=lerpf(camera.fov,target_fov,minf(1,dt*3))
 for i in range(opened_signals.size()-1,-1,-1):
  if time>opened_signals[i].until:
   if is_instance_valid(opened_signals[i].node):opened_signals[i].node.hide()
   opened_signals.remove_at(i)
 shocks=maxf(0.0,shocks-dt*2.4)
 camera.h_offset=0 if reduced else shocks*0.095*sin(time*59.0)
 camera.v_offset=0 if reduced else shocks*0.081*cos(time*68.2)
 if burst_timer>0:
  burst_timer=maxf(0,burst_timer-dt);flash.light_energy=0.0 if safe_mobile else burst_timer*3.0
  var age:float=.65-burst_timer
  for i in spark_nodes.size():
   var spark=spark_nodes[i];var angle:float=float(i)*TAU/float(spark_nodes.size())
   spark.position=spark_origin+Vector3(cos(angle)*age*2.4,maxf(-.25,age*(1.1+float(i%3)*.65)-2.5*age*age),sin(angle)*age*2.4)
   spark.scale=Vector3.ONE*maxf(.08,burst_timer/.65)
 else:
  flash.light_energy=0
  for spark in spark_nodes:spark.hide()

func set_graphics(profile:int)->void:
 graphic_profile=profile
 if is_instance_valid(sun):sun.shadow_enabled=not safe_mobile and profile<3;sun.directional_shadow_max_distance=32 if safe_mobile else 75 if profile==0 else 38
 if is_instance_valid(env):env.environment.glow_enabled=profile<2 and not safe_mobile

