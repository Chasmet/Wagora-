extends SceneTree
var g
var errors=0
func _initialize():
 call_deferred("go")
func verify(ok:bool,reason:String):
 if not ok:errors+=1;push_error(reason)
func go():
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 verify(g.safe_mobile,"Mobile profile not selected")
 verify(g.settings.graphics==2 and g.settings.fps==30,"Migration missing")
 verify(g.sub.msaa_3d==Viewport.MSAA_DISABLED,"MSAA still on")
 for h in [1600.0,2400.0,2800.0,5000.0]:
  var t:Vector2i=g.render_target_for(Vector2(540,h*.62*540/1260),1260)
  verify(t.x<=560 and t.x*t.y<=720000,"Render budget exceeded")
 g.continue_game()
 g.flag.set_process(false);g.flag._process(6.0);g.finish_cut();g.finish_cut()
 await process_frame
 var collisions=0
 var attacks=0
 var hit=false
 var last_health:float=g.health
 var count=0
 for i in range(260):
  g._process(.1)
  if g.health<last_health:collisions+=1
  last_health=g.health
  hit=hit or g.sequence._hit
  var e=g.first_event()
  if not e.is_empty() and e.kind=="attack" and e.d-g.d<22 and e.d-g.d>0 and collisions>0:
   g.attack();attacks+=1
  if not e.is_empty() and e.kind=="gate" and e.d-g.d<6:g.interact()
  # Real render each second tick; simulation is deliberately faster than wall time.
  if i%2==0:
   await process_frame
   await RenderingServer.frame_post_draw
   count+=1
  if i==90:
   var img=g.sub.get_texture().get_image()
   if img and not img.is_empty():img.save_png(OS.get_environment("QA_CAPTURE"))
 verify(hit,"Intro encounter never fired")
 verify(collisions>=1,"Missed jump not reproduced")
 verify(attacks>=1,"Attack after collision not tested")
 verify(g.running and g.ch==0,"Game stopped or skipped chapter")
 verify(g.world.spark_nodes.size()==12 and g.world.trail_nodes.size()==8,"Pools changed")
 verify(g.sub.size.x<=560 and g.sub.size.x*g.sub.size.y<=720000,"Actual render budget exceeded")
 print("QA_031_RENDER frames=",count," collision=",collisions," attack=",attacks," encounter=",hit," distance=",g.d," size=",g.sub.size," errors=",errors)
 quit(1 if errors else 0)
