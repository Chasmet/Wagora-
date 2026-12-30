extends SceneTree
var errors=0
var checks=0
var low=100.
func _initialize():call_deferred("go")
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():quit(2);return
 var g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 for pair in [[5,4],[5,5],[0,5],[9,7],[6,0],[4,2]]:
  g.start_game(1,{"chapter":pair[0],"sector":pair[1],"distance":3,"entry_speed":13.5,"events":[0,1],"collected":range(100)})
  var w=g.world
  for i in range(24,160):
   var d=i*.5
   for j in 17:
    var angle=j*TAU/16.
    w.camera_first=true;w.orbit=angle;w.tilt= -.19 if j%2==0 else .19
    w.update_scene(d,11.,.033,false,0.,0.,d,0.,false)
    var cam=w.camera.position
    var best=100.
    var closest=d
    for k in range(-28,29):
     var p=w.position_at(d+k*.25)
     var dist=Vector2(p.x-cam.x,p.z-cam.z).length()
     if dist<best:best=dist;closest=d+k*.25
    var margin=cam.y-w.position_at(closest).y
    low=minf(low,margin)
    if not w.camera.global_transform.is_finite() or margin<.3:
     errors+=1
     if errors<=4:print("Erreur ",pair,d," m ",angle," rad ",margin)
    checks+=1
  await process_frame
 for player in g.fixed_sounds.values():player.stop()
 await create_timer(.3).timeout
 g.queue_free();await process_frame;await process_frame
 print("CAMERA essais=",checks," marge=",low," erreurs=",errors)
 quit(1 if errors else 0)
