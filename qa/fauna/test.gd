extends SceneTree
func _initialize()->void:
 call_deferred("_run")
func _run()->void:
 var catalog=load("res://game/FaunaCatalog.gd")
 var fauna=load("res://game/FaunaLife.gd")
 var actual_world=load("res://game/World.gd")
 var checked:int=0
 var emissive:int=0
 for s in catalog.SPECIES:
  var pack=load("res://"+s.repo_path) as PackedScene
  assert(pack!=null,"Missing "+s.id)
  var model=pack.instantiate()
  root.add_child(model)
  var ap=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
  assert(ap!=null,s.id)
  for anim in ["Idle","Move","Feed","Rest","Alert","Flee","Social"]:
   assert(ap.has_animation(anim),s.id+" "+anim)
   assert(ap.get_animation(anim).get_track_count()>0)
   ap.play(anim);ap.advance(0.15);checked+=1
  if s.luminous:
   var has_emission=false
   for mesh in model.find_children("*","MeshInstance3D",true,false):
    for k in range(mesh.mesh.get_surface_count()):
     var material=mesh.mesh.surface_get_material(k)
     if material is StandardMaterial3D and material.emission_enabled:
      has_emission=true
   assert(has_emission,s.id+" light material absent");emissive+=1
  model.free()
 var moved:int=0;var state_changed:int=0
 for ch in range(10):
  var world=actual_world.new();root.add_child(world)
  world.total=420.0
  world.segments.append({"start":0.0,"length":420.0,"p":Vector3.ZERO,"angle":0.0,"curve":0,"slope":0.0})
  # Real World functions assume 8-m sections. Build 53 real straight segment records.
  world.segments.clear()
  for k in range(53):world.segments.append({"start":float(k)*8.0,"length":8.0,"p":Vector3(0,0,float(k)*8.0),"angle":0.0,"curve":0,"slope":0.0})
  var f=fauna.new();world.add_child(f);f.populate(world,ch,420.0,0)
  assert(f.creatures.size()==20)
  var before:Array=[]
  for e in f.creatures:before.append(Vector2(e.d,e.side))
  for step in range(240):
   var player_d:float=140.0+step*0.1
   f.tick(0.07,world.position_at(player_d),player_d,0)
   assert(f.visible_count<=12)
   var lamps:int=0
   for e in f.creatures:
    if is_instance_valid(e.lamp) and e.lamp.visible:lamps+=1
   assert(lamps<=3)
  for i in range(f.creatures.size()):
   var e=f.creatures[i]
   assert(absf(e.side)>=4.6)
   if Vector2(e.d,e.side).distance_to(before[i])>0.1:moved+=1
   if e.state!="Idle":state_changed+=1
  world.free()
 assert(moved>100 and state_changed>100 and emissive==10)
 print("WAGORA_FAUNA_PASS species=20 clips=",checked," chapters=10 populations=200 moved=",moved," active_routines=",state_changed," emissive=",emissive," real_world_geometry=OK")
 quit()
