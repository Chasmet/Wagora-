extends Node3D
## Ambient living fauna. Bounded habitats along the spline; no quest dependency.
## Luminous species emit independently of the companion Nim.
const Catalog=preload("res://game/FaunaCatalog.gd")
var world
var chapter:int=0
var length_m:float=0.0
var rng=RandomNumberGenerator.new()
var creatures:Array[Dictionary]=[]
var profile:int=0
var clock:float=0.0
var visible_count:int=0

func populate(w,ch:int,path_length:float,quality:int=0)->void:
 world=w;chapter=ch+1;length_m=path_length;profile=quality
 rng.seed=87371+chapter*139+world.sector*501
 var entries=Catalog.SPECIES.filter(func(s):return int(s.chapter)==chapter)
 # 10 little habitats per chapter, two species each. Living populations are fixed
 # per chapter and never attached to the player or wagon.
 for k in range(10):
  var center=length_m*(0.055+float(k)*0.096)
  for i in range(entries.size()):
   var s:Dictionary=entries[i]
   var resource_path:String="res://"+str(s.repo_path)
   if not ResourceLoader.exists(resource_path):
    push_error("Fauna missing: "+resource_path);continue
   var pack=load(resource_path) as PackedScene
   if pack==null:
    push_error("Fauna invalid: "+resource_path);continue
   var actor=Node3D.new();actor.name="%s_%02d"%[s.id,k+1];add_child(actor)
   var model=pack.instantiate() as Node3D;actor.add_child(model)
   var size_scale=rng.randf_range(0.80,1.20)
   model.scale=Vector3.ONE*size_scale
   var air:bool=s.habitat=="air"
   var side_sign:float=1.0 if k%2==0 else -1.0
   var offset:float=side_sign*rng.randf_range(4.7,7.2)
   var d:float=clampf(center+(float(i)-0.5)*4.0+rng.randf_range(-1.5,1.5),5.0,length_m-5.0)
   var ap=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
   # Configure shared clips once, before playback. Switching state never edits a playing resource.
   if is_instance_valid(ap):
    ap.clear_cache_on_stop=false
    for clip in ["Idle","Move","Feed","Rest","Social","Flee","Alert"]:
     if ap.has_animation(clip):
      var anim=ap.get_animation(clip)
      if anim.loop_mode!=Animation.LOOP_LINEAR:anim.loop_mode=Animation.LOOP_LINEAR
   var lamp:OmniLight3D=null
   if bool(s.luminous):
    lamp=OmniLight3D.new();lamp.name="Bioluminescence";lamp.light_color=Color(str(s.accent))
    lamp.omni_range=2.3*size_scale;lamp.light_energy=0.65;lamp.shadow_enabled=false
    lamp.position.y=0.22;actor.add_child(lamp);lamp.visible=false
   var entry={"spec":s,"actor":actor,"model":model,"ap":ap,"lamp":lamp,"scale":size_scale,
    "home":d,"home_side":offset,"d":d,"side":offset,"target_d":d,"target_side":offset,
    "air":air,"height":rng.randf_range(1.25,2.1) if air else 0.0,
    "phase":rng.randf()*TAU,"state":"Idle","timer":rng.randf_range(1.0,5.0),"active":false,"yaw":rng.randf()*TAU}
   creatures.append(entry);_place(entry,0.0);_play(entry,"Idle")
   actor.visible=false
   if is_instance_valid(ap):ap.pause()
 # No uncontrolled spawns or NPC slots; all actors are disposed with their world.
func _play(e:Dictionary,name:String)->void:
 var ap:AnimationPlayer=e.ap
 if not is_instance_valid(ap) or not ap.has_animation(name):return
 if ap.current_animation==name and ap.is_playing():return
 ap.play(name,0.22)
 ap.speed_scale=0.85+float(e.scale)*0.15

func _choose(e:Dictionary,state:String="")->void:
 var s=state
 if s=="":
  var roll=rng.randf()
  s="Move" if roll<0.44 else "Feed" if roll<0.62 else "Rest" if roll<0.77 else "Social" if roll<0.89 else "Idle"
 e.state=s
 e.timer=rng.randf_range(3.0,8.0) if s=="Move" else rng.randf_range(2.0,5.0)
 if s=="Move" or s=="Flee" or s=="Social":
  e.target_d=clampf(float(e.home)+rng.randf_range(-9.0,9.0),3.0,length_m-3.0)
  var sign_side=signf(float(e.home_side))
  # No animals crossing the rails or the existing bypass junctions.
  e.target_side=sign_side*clampf(absf(float(e.home_side))+rng.randf_range(-1.0,1.5),4.6,9.0)
 if s=="Social":
  var best:float=12.0
  for other in creatures:
   if other.actor==e.actor or signf(float(other.side))!=signf(float(e.side)):continue
   var delta:float=absf(float(other.d)-float(e.d))
   if delta<best:
    best=delta
    e.target_d=clampf(float(other.d)+(2.0 if float(e.d)>float(other.d) else -2.0),float(e.home)-9.0,float(e.home)+9.0)
    e.target_side=signf(float(e.home_side))*clampf(absf(float(other.side))+0.55,4.6,9.0)
 if s=="Flee":e.timer=2.9
 if e.active:_play(e,s)

func _place(e:Dictionary,dt:float)->void:
 var actor:Node3D=e.actor
 var d:float=e.d;var x:float=e.side
 if absf(d-world.branch_start-12.)<14.:x=signf(x)*maxf(6.,absf(x))
 var pos:Vector3=world.position_at(d)+world.right_at(d)*x
 var floor_y:float=world.ground_y(d,x)
 var floor_offset:float=maxf(0.0,-float(e.spec.min_y))*float(e.scale)
 if e.air:
  var target_h:float=e.height+0.20*sin(clock*1.45+float(e.phase))
  if e.state=="Rest":target_h=0.85
  if e.state=="Feed":target_h=1.05
  if e.state=="Flee":target_h+=0.70
  pos.y=floor_y+maxf(floor_offset+0.12,target_h)
 else:
  pos.y=floor_y+floor_offset+0.025
 if dt<=0.0:actor.position=pos
 else:
  var old:Vector3=actor.position
  actor.position=actor.position.lerp(pos,1.0-exp(-dt*7.0))
  var move_vec:Vector3=actor.position-old;move_vec.y=0
  if move_vec.length_squared()>0.000015:
   # GLB creatures face -Z.
   e.yaw=atan2(-move_vec.x,-move_vec.z)
  actor.rotation.y=lerp_angle(actor.rotation.y,float(e.yaw),minf(1.0,dt*5.5))

func tick(dt:float,focus:Vector3,player_d:float,quality:int)->void:
 if dt<=0.0:return
 dt=minf(dt,0.15);clock+=dt;profile=quality;visible_count=0
 var max_visible:int=12 if profile<=1 else 8 if profile==2 else 5
 var max_dist:float=48.0 if profile<=1 else 32.0 if profile==2 else 24.0
 var nearest:Array[Dictionary]=[]
 for e in creatures:
  var actor:Node3D=e.actor
  var near_route:bool=absf(float(e.d)-player_d)<max_dist
  var active:bool=near_route and visible_count<max_visible
  if active:visible_count+=1
  if active!=e.active:
   e.active=active;actor.visible=active
   if active:_play(e,str(e.state))
   elif is_instance_valid(e.ap):e.ap.pause()
  var local_dist:float=actor.position.distance_to(focus)
  e.timer=float(e.timer)-dt
  # Each animal has its own routine and reacts only to nearby motion/player.
  if active and local_dist<2.8 and e.spec.temperament=="shy" and e.state!="Flee":
   _choose(e,"Flee")
   e.target_d=clampf(float(e.d)+(5.0 if float(e.d)>=player_d else -5.0),3.0,length_m-3.0)
  elif active and local_dist<4.2 and e.spec.temperament=="curious" and e.state not in ["Alert","Flee"] and float(e.timer)<1.0:
   _choose(e,"Alert")
  elif float(e.timer)<=0.0:_choose(e)
  if e.state in ["Move","Flee","Social"]:
   var speed:float=2.4 if e.state=="Flee" else 0.95 if e.air else 0.70
   e.d=move_toward(float(e.d),float(e.target_d),dt*speed)
   e.side=move_toward(float(e.side),float(e.target_side),dt*speed*0.42)
   if absf(float(e.d)-float(e.target_d))<0.10 and absf(float(e.side)-float(e.target_side))<0.10:
    _choose(e,"Feed" if e.state=="Move" else "Idle")
  if active:_place(e,dt)
  else:_place(e,0.0)
  if is_instance_valid(e.lamp):
   e.lamp.visible=false
   if active:nearest.append({"light":e.lamp,"dist":local_dist,"phase":float(e.phase)})
 # Mobile lighting budget: only nearest 3/2/1 shadowless lights; emissive meshes
 # remain visible on every luminous animal even when real lights are disabled.
 nearest.sort_custom(func(a,b):return float(a.dist)<float(b.dist))
 var budget:int=0 if world.safe_mobile else 3 if profile==0 else 2 if profile==1 else 1 if profile==2 else 0
 for i in range(mini(budget,nearest.size())):
  var data=nearest[i];data.light.visible=true
  data.light.light_energy=0.61+0.18*sin(clock*2.7+float(data.phase))
