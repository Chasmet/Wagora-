extends RefCounted
const NAMES=["Pistolet solaire","Épée des vents","Canon de givre"]
const COLORS=[Color("#ffb746"),Color("#57ffbe"),Color("#6edaff")]
const RATE=[.35,.59,.78]
const POWER=[7,13,17]
var weapon:Node3D
var foot:Node3D
var chest:Node3D
var chest_at=0.0
var accents=[]
var beam:MeshInstance3D
var strike=0.0
var arc:Node3D
var w
func part(parent:Node3D,pos:Vector3,size:Vector3,color:Color,glow:float=0.0):
 var mesh=w.box_mesh(size,w.material(color,.4,.35,glow))
 parent.add_child(mesh);mesh.position=pos
 return mesh
func setup(world,bag,claimed,saved):
 w=world;accents.clear();strike=0
 chest_at=clampf(w.total*.43-18,59,68)+randf_range(-2.0,2.0)
 if saved>=57 and saved<=70:chest_at=saved
 chest=Node3D.new();w.add_child(chest)
 chest.position=w.position_at(chest_at)+Vector3.UP*.62
 chest.rotation.y=w.heading_at(chest_at)
 chest.visible=not claimed and w.sector in [0,2,4,6]
 var brass=Color("#ffc86e")
 part(chest,Vector3.ZERO,Vector3(1.15,.62,.75),Color("#613639"))
 for x in [-.43,.43]:part(chest,Vector3(x,0,0),Vector3(.1,.68,.8),brass)
 part(chest,Vector3(0,.1,0),Vector3(1.19,.06,.81),brass,.8)
 part(chest,Vector3(0,.04,-.43),Vector3(.22,.24,.08),brass,.45)
 part(chest,Vector3(0,.77,0),Vector3.ONE*.29,Color("#8affdf"),1.4).rotation.z=PI*.25
 for side in [-1,1]:
  accents.append(part(w.wagon,Vector3(side*.53,.38,0),Vector3(.1,.14,1.28),Color("#23d6ab"),.25))
 for actor in [w.hero,w.foot_model]:
  accents.append(part(actor,Vector3(0,.39,-.06),Vector3(.47,.095,.35),Color("#ed6755")))
  accents.append(part(actor,Vector3(.1,.28,-.225),Vector3(.13,.25,.045),Color("#ed6755")))
  accents.append(part(actor,Vector3(-.12,.71,0),Vector3(.31,.09,.32),brass))
 beam=part(w,Vector3.ZERO,Vector3.ONE,brass,1.0);beam.hide()
 arc=w.ring(w,.94,.055,Color("#ff6542"));arc.hide()
 weapon=null;foot=null
 equip(bag)
func equip(bag):
 if is_instance_valid(weapon):weapon.free()
 if is_instance_valid(foot):foot.free()
 weapon=make_weapon(w.hero,bag.weapon)
 foot=make_weapon(w.foot_model,bag.weapon)
 for i in accents.size():
  accents[i].visible=bag.paint>0 if i<2 else bag.outfit>0 if (i-2)%3!=2 else bag.outfit>1
 beam.material_override=w.material(COLORS[bag.weapon],.3,0,1.3)
func make_weapon(parent,id):
 var n=Node3D.new();parent.add_child(n);n.position=Vector3(-.33,.33,.14)
 var steel=Color("#283649")
 var gold=Color("#ffb34e")
 part(n,Vector3.ZERO,Vector3(.10,.24,.11),steel)
 if id==1:
  part(n,Vector3(0,.13,0),Vector3(.42,.075,.09),gold)
  part(n,Vector3(0,.55,0),Vector3(.11,.84,.06),COLORS[id],.85)
  part(n,Vector3(0,.98,0),Vector3(.078,.078,.05),COLORS[id],.85).rotation.z=PI/4
  n.rotation.z=.45
 else:
  var r=.13 if id==0 else .22
  part(n,Vector3(0,.12,.17),Vector3(r,r,.5),steel)
  for z in [.0,.28,.42]:part(n,Vector3(0,.12,z),Vector3(r+.04,r+.04,.063),gold if z==0 else COLORS[id],.65)
 return n
func shoot(target:Vector3,id:int):
 strike=.24
 var gun=foot if w.foot_model.visible else weapon
 var origin=gun.global_position+Vector3.UP*.15
 var length=origin.distance_to(target)
 if length<.1:return
 beam.position=(origin+target)*.5
 beam.look_at(target,Vector3.UP)
 var width=[.075,.18,.24][id]
 beam.scale=Vector3(width,width,length);beam.show()
 w.kovi_action="Kovi_Tool_Strike";w.kovi_action_time=.32
func tick(dt,id):
 strike=maxf(0,strike-dt)
 if strike<.105:beam.hide()
 var t=sin(PI*strike/.24)
 for node in [weapon,foot]:
  node.rotation.x=1.94*t if id==1 else -.25*t
  node.rotation.z=.45-t*1.25 if id==1 else 0.0
 if chest.visible:
  chest.position.y=w.position_at(chest_at).y+.67+.1*sin(w.time*4)
