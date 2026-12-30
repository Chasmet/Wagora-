extends RefCounted

# La durée et les voix appartiennent à Main. Chaque coupe est exprimée
# sur la même échelle 0..1, y compris si l'on passe la scène immédiatement.
const Chapters=preload("res://game/Chapters.gd")
const THREATS=[
 "Clamp_Slam","Antler_Warn","Quartz_Crush","Furnace_Stomp","Tidal_Sweep",
 "Horn_Thrust","Rotor_Sweep","Reactor_Surge","Mist_Awakening","Renaissance_Phase"]
# Hauteurs des yeux ou du noyau après mise à l'échelle dans World.
const FOCUS=[2.52,3.21,2.29,2.80,2.92,2.80,2.15,3.06,3.87,2.20]
const SYMBOLS=[
 "05-Cle-de-Gare","07-Cristal-Echo","04-Prisme-Nim","06-Engrenage-Ancien",
 "04-Prisme-Nim","09-Carte-Fragmente","06-Engrenage-Ancien","09-Carte-Fragmente",
 "07-Cristal-Echo","10-Relique-Horizon"]
const FAWN="res://assets/glb/fauna/CH02-Foret-des-Geants/WAGORA-F02B-Branchecorne-animated.glb"
const UP=Vector3.UP
var w
var scene=""
var d=0.0
var ch=0
var reduced=false
var side=1.0
var anchor:Vector3
var ahead:Vector3
var across:Vector3
var target:Vector3
var hero_pose:Transform3D
var nim_pose:Transform3D
var guardian_pose:Transform3D
var guardian_visible=false
var gate_visible=false
var old_fov=59.0
var beat=-1
var effects:Node3D
var emblem:Node3D
var fawns:Array[Node3D]=[]
var motes:Array[MeshInstance3D]=[]
var ripples:Array[MeshInstance3D]=[]

func start(world,kind:String,distance:float,low_fx:bool=false)->void:
 stop()
 w=world
 scene=kind
 ch=w.chapter
 d=distance
 reduced=low_fx or not w.dynamic_camera
 side=1.0 if ch%2==0 else -1.0
 old_fov=w.camera.fov
 gate_visible=w.warp_ring.visible
 guardian_visible=is_instance_valid(w.boss) and w.boss.visible
 w.camera_first=true
 w.update_scene(d,0.0,0.0,false,0.0,0.0,d,2.0,true)
 w.warp_ring.hide()
 w.pulse_beam.hide()
 for spark in w.spark_nodes:spark.hide()
 hero_pose=w.hero.transform
 nim_pose=w.nim.transform
 anchor=w.position_at(d)
 ahead=Vector3.BACK.rotated(UP,w.heading_at(d))
 target=anchor+ahead*10.0+UP*.13
 if scene!="intro" and is_instance_valid(w.boss):
  guardian_pose=w.boss.transform
  target=w.boss.position
  # Même sur les derniers virages, garder le champ/contrechamp sur l'axe du duel.
  ahead=(target-anchor).slide(UP).normalized()
  w.boss.rotation.y=atan2(ahead.x,ahead.z)+PI
  w.boss.show()
 across=UP.cross(ahead)
 _prepare_light()
 sample(0.0,0.0)

func stop()->void:
 if is_instance_valid(effects):effects.free()
 emblem=null
 fawns.clear()
 motes.clear()
 ripples.clear()
 beat=-1
 if is_instance_valid(w) and w.is_inside_tree() and not w.is_queued_for_deletion():
  w.hero.transform=hero_pose
  w.nim.transform=nim_pose
  w.camera.fov=old_fov
  w.camera_first=true
  w.update_scene(d,0.0,0.0,false,0.0,0.0,d,2.0,true)
  w.warp_ring.visible=gate_visible
  if scene!="intro" and is_instance_valid(w.boss):
   w.boss.transform=guardian_pose
   w.boss.visible=scene!="victory" and guardian_visible
   w.play_animation(w.boss,"B%02d_Idle"%(ch+1))
  w.camera_first=true
 w=null

func sample(progress:float,dt:float)->void:
 if not is_instance_valid(w) or w.is_queued_for_deletion():return
 var p=clampf(progress,0.0,1.0)
 w.time+=dt
 w.biome.tick(dt,d)
 if is_instance_valid(w.fauna):w.fauna.tick(dt,anchor,d,w.graphic_profile)
 match scene:
  "intro":_arrival(p)
  "boss":_challenge(p)
  "victory":_release(p)

func _cue(index:int,kovi:String,nim:String,guardian:String="")->void:
 if index==beat:return
 beat=index
 w.play_animation(w.kovi_model,"Kovi_"+kovi,kovi.begins_with("Idle") or kovi=="Drive_Wagon")
 w.play_animation(w.nim_model,"Nim_"+nim)
 if guardian!="" and is_instance_valid(w.boss):
  w.play_animation(w.boss,"B%02d_%s"%[ch+1,guardian],guardian in ["Guard","Idle","Pacified"])

func _at(x:float,y:float,z:float)->Vector3:
 return anchor+across*x*side+UP*y+ahead*z

func _frame(eye:Vector3,aim:Vector3,fov:float)->void:
 var camera:Camera3D=w.camera
 camera.position=eye
 camera.look_at(w.to_global(aim),UP)
 # Les marges verticales restent disponibles pour le bandeau et les dialogues.
 # Sur les écrans très étroits, préserver aussi la largeur du contrechamp.
 var size=camera.get_viewport().get_visible_rect().size
 var width=maxf(.36,size.x/maxf(1.0,size.y))
 camera.fov=rad_to_deg(2.0*atan(tan(deg_to_rad(fov*.5))*maxf(1.0,.45/width)))

func _actors(p:float,close:float,fly:float=0.0)->void:
 # Nim se rapproche pour écouter la radio, Kovi le suit du regard.
 var bob=sin(p*22.0)*.055
 var yaw=atan2(ahead.x,ahead.z)
 var lateral=lerpf(1.15,.63,close)+.06*cos(15.0*p)
 if scene=="boss":lateral+=.48*close
 w.nim.position=_at(lateral,lerpf(1.30,.99,close)+bob,lerpf(1.85,-.06,close)+fly)
 w.nim.rotation=Vector3(.06*sin(p*16.0),yaw-side*(.42+.18*close),side*.11*cos(p*22.0))
 w.hero.rotation.y=wrapf(yaw-w.wagon.rotation.y,-PI,PI)+side*close*.36
 w.hero.rotation.x=.038*sin(p*24.0)-(.14 if scene=="boss" else .035)
 w.hero.rotation.z=side*.035*sin(p*19.0)

func _portrait(t:float,solo:bool=false)->void:
 var slide=0.0 if reduced else t-.5
 if solo:
  _frame(_at(.22+.35*slide,1.50-.13*slide,1.96-.38*slide),_at(.03,1.10,.01),50.0)
 else:
  _frame(_at(.86-.96*slide,1.60-.23*slide,3.12-.45*slide),_at(.32,1.10,.0),55.0)

func _arrival(p:float)->void:
 _actors(p,smoothstep(.04,.40,p)*(1.0-smoothstep(.70,.99,p)),smoothstep(.76,1.0,p)*1.8)
 if p<.44:
  _cue(0,"Idle_Look_Around","Fly_Backward")
  var t=.67 if reduced else smoothstep(0.0,.53,p)
  var height=3.35+float(ch%3)*.49
  var drift=1.50+.33*float(ch%4)
  _frame(_at(lerpf(drift,.45,t),lerpf(height,2.3,t),-6.1+2.9*t),_at(0.0,1.45-.57*t,3.0-2.7*t),64.0-6.0*t)
 elif p<.78:
  _cue(1,"Interact","Curious")
  _portrait(smoothstep(.44,.78,p))
 else:
  _cue(2,"Drive_Wagon","Fly_Forward")
  var t=1.0 if reduced else smoothstep(.78,1.0,p)
  _frame(_at(-1.3*(1.0-t),2.02+.5*t,-3.0-1.85*t),_at(.12*(1.0-t),.94,1.0+2.15*t),59.0)

func _challenge(p:float)->void:
 _actors(p,smoothstep(.22,.51,p)*(1.0-smoothstep(.68,.95,p)))
 var core=target+UP*FOCUS[ch]
 if p<.21:
  _cue(0,"Drive_Wagon","Warn","Alert")
  var t=.4 if reduced else smoothstep(0.0,.27,p)
  _frame(_at(-.63+.55*t,1.70-.5*t,-2.97+.54*t),target+UP*1.52,63.0-4.0*t)
 elif p<.49:
  _cue(1,"Idle_Look_Around","Recoil",THREATS[ch])
  var t=.48 if reduced else smoothstep(.21,.56,p)
  _frame(target-ahead*(8.1-2.05*t)+across*side*(1.1-1.9*t)+UP*(1.35+.32*t),core-UP*.38,61.0-5.0*t)
 elif p<.76:
  _cue(2,"Interact","Light_Pulse","Guard")
  _portrait(smoothstep(.49,.76,p),true)
 else:
  _cue(3,"Drive_Wagon","Defensive_Attack","Guard")
  var t=1.0 if reduced else smoothstep(.76,1.0,p)
  _frame(_at(1.0-t,1.88+.64*t,-2.3-2.55*t),_at(0.0,1.63,6.0-2.85*t),59.0)

func _release(p:float)->void:
 _actors(p,smoothstep(.05,.35,p)*(1.0-smoothstep(.54,.91,p)),3.1*smoothstep(.62,1.0,p))
 var vanishing=smoothstep(.54,.77,p)
 var core=target+UP*(2.15+1.5*vanishing)
 if ch==1:
  _reunion(p)
 elif is_instance_valid(w.boss):
  w.boss.visible=p<.77
  w.boss.scale=guardian_pose.basis.get_scale()*maxf(.01,1.0-vanishing)
  w.boss.position=target+UP*3.65*vanishing
 if p<.23:
  _cue(0,"Idle_Look_Around","Light_Pulse","Calm_Down" if ch==1 else "Stagger")
  var t=.5 if reduced else smoothstep(0.0,.27,p)
  _frame(target-ahead*(6.9+1.95*t)+across*side*(.4-1.50*t)+UP*2.35,core-UP*.34,60.0)
 elif p<.49:
  _cue(1,"Celebrate","Happy","Pacified" if ch==1 else "Defeat")
  _portrait(1.0-smoothstep(.23,.49,p))
 else:
  _cue(2,"Idle_Look_Around","Fly_Fast")
  var t=.55 if reduced else smoothstep(.50,1.0,p)
  _frame(_at(-.75+1.35*t,1.84+.60*t,-4.65+.65*t),target+UP*(1.5+1.82*t),58.0+4.0*t)
 _light(p,core,vanishing)

func _reunion(p:float)->void:
 # À Soran le Cerf reste auprès des deux petits. Seul le signal s'envole.
 for i in fawns.size():
  var u=smoothstep(.02+i*.06,.48+i*.09,p)
  var s=1.0 if i==0 else -1.0
  var child=fawns[i]
  child.position=target+across*s*lerpf(2.85,1.08,u)-ahead*(1.60-.52*u)-UP*.11
  child.rotation.y=atan2(ahead.x,ahead.z)+s*(1.65+.76*u)
  if u>=1.0 and not child.has_meta("arrived"):
   child.set_meta("arrived",true)
   w.play_animation(child,"Social")

func _prepare_light()->void:
 if scene!="victory":return
 effects=Node3D.new()
 effects.name="LumiereDuRelais"
 w.add_child(effects)
 var path="res://assets/glb/collectibles/WAGORA-Objet-%s-animated.glb"%SYMBOLS[ch]
 if ResourceLoader.exists(path):
  emblem=w.spawn_asset(path,effects)
  if is_instance_valid(emblem):emblem.hide()
 if ch==1 and ResourceLoader.exists(FAWN):
  for i in 2:
   var child=w.spawn_asset(FAWN,effects,Vector3.ZERO,0,Vector3.ONE*(.64+.07*i),"Move")
   if is_instance_valid(child):fawns.append(child)
 var color:Color=Chapters.LIGHT[ch]
 # Anneaux et étincelles bornés, sans émetteur GPU ni création par image.
 var ember=SphereMesh.new()
 ember.radius=.085
 ember.height=.21
 ember.radial_segments=6
 ember.rings=3
 ember.material=w.material(color,.3,0,2.6)
 for i in range(6 if reduced else 18):
  var m=MeshInstance3D.new()
  m.mesh=ember
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  effects.add_child(m)
  motes.append(m)
 if reduced:return
 for tint in [Color("#56efcc"),color]:
  var r=w.ring(effects,1.0,.014,tint)
  r.rotation.y=atan2(ahead.x,ahead.z)
  ripples.append(r)

func _light(p:float,core:Vector3,vanishing:float)->void:
 var flight=smoothstep(.70,1.0,p)
 var source=core-ahead*1.65*(1.0-vanishing)+UP*3.1*flight
 if is_instance_valid(emblem):
  var reveal=smoothstep(.68,.81,p)
  emblem.visible=reveal>0
  var size=maxf(.01,2.0*reveal)
  emblem.position=source-UP*size*.48-ahead*(.60+1.75*flight)
  emblem.scale=Vector3.ONE*size
  emblem.rotation=Vector3(.1,atan2(ahead.x,ahead.z)+PI+side*(flight-.65)*1.25,side*.09)
 for i in motes.size():
  var angle=i*2.39996+p*(2.0 if reduced else 8.0)
  var span=(.76+.18*(i%4))*(1.0-vanishing)+flight*(1.8+.35*(i%5))+.15
  var m=motes[i]
  m.position=source+(across*cos(angle)+UP*sin(angle))*span+ahead*(sin(i*1.7)*span*.57+flight*(i%3-1))
  m.scale=Vector3.ONE*(.45+.4*sin(i+p*18.0)+vanishing*.62)
 for i in ripples.size():
  var t=clampf((p-.64-.10*i)/.25,0.0,1.0)
  var r=ripples[i]
  r.visible=t>0.0 and t<1.0
  r.position=target+UP*3.6+ahead*(1.3+3.0*t)
  r.scale=Vector3.ONE*(.12+9.0*t*t)
