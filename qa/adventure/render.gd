extends SceneTree
var g
var output=OS.get_environment("QA_CAPTURE_DIR")
const Route=preload("res://game/Route.gd")
var errors=0
func _initialize():call_deferred("go")
func shoot(name:String):
 await process_frame
 await RenderingServer.frame_post_draw
 await process_frame
 await RenderingServer.frame_post_draw
 if root.get_texture().get_image().save_png(output+"/"+name+".png")!=OK:
  push_error("Could not save "+name);errors+=1
func start(c:int,s:int,d:float):
 g.start_game(1,{"chapter":c,"sector":s,"distance":d,"coins":656,"health":92.0,"entry_speed":13.5,"events":range(100),"collected":range(100)})
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():quit(2);return
 if output.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(output)!=OK:
  push_error("Set QA_CAPTURE_DIR and use a graphics display");quit(2);return
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 start(0,0,3.0)
 var at:float=g.world.adventure.pads[0].d
 start(0,0,at-8.)
 await shoot("01-accelerateur")
 print("split ",g.game_view.size," hud ",g.dash.size," render ",g.sub.size," aspect ",g.play_fraction)
 for i in 24:
  g._process(1.0/30)
  await process_frame
  await RenderingServer.frame_post_draw
 await shoot("02-boost")
 print("boost speed ",g.speed*3.6," remaining ",g.boost_time)
 start(0,0,3.0)
 var ev:Dictionary={}
 for e in g.world.world_events:
  if e.kind=="jump":
   ev=e;break
 var distance:float=ev.d
 var id:int=g.world.world_events.find(ev)
 g.start_game(1,{"chapter":0,"sector":0,"distance":distance-11.0,"coins":656,"events":range(id),"collected":range(100)})
 g._process(1.0/30)
 await shoot("03-obstacle")
 start(0,1,3)
 var branch:float=g.world.branch_start
 start(0,1,branch-9.)
 g.dash.stick=Vector2.RIGHT;g._process(.03)
 await shoot("04-bifurcation")
 start(2,1,3.0)
 var lm:float=g.world.adventure.landmark_d
 if lm>0:
  start(2,1,lm-10.0);g._process(.03);await shoot("05-decor")
 g.show_pause();g.show_workshop()
 await shoot("06-atelier")
 g.show_home()
 g.start_game(1,{},true)
 for i in 25:g._process(1.0/30)
 await shoot("07-arrivee")
 for i in 115:g._process(1.0/30)
 await shoot("08-reponse")
 g.finish_cut()
 start(0,7,Route.START+Route.distance_of(0,7))
 for i in 43:g._process(1.0/30)
 await shoot("09-gardien")
 g.finish_cut()
 g.start_game(1,{"chapter":0,"sector":7,"distance":Route.START+Route.distance_of(0,7),"events":range(100),"collected":range(100),"boss_stage":2})
 for i in 29:g._process(1.0/30)
 for i in 150:
  if g.cinematic:break
  g.attack();g._process(1.0/30)
 for i in 180:g._process(1.0/30)
 await shoot("10-victoire")
 g.show_home();g.queue_free();await process_frame;await process_frame
 print("RENDER DONE")
 quit(errors)
