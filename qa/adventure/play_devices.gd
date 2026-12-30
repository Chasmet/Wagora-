extends SceneTree
var g
var checks=0
var errors=0
func _initialize():call_deferred("go")
func verify(ok:bool,desc:String):
 checks+=1
 if not ok:
  errors+=1
  push_error(desc)
func key(code:int,pressed:bool):
 var ev=InputEventKey.new();ev.keycode=code;ev.pressed=pressed
 root.push_input(ev)
func joy(code:int,pressed:bool):
 var ev=InputEventJoypadButton.new();ev.button_index=code;ev.pressed=pressed
 root.push_input(ev)
func axis(i:int,value:float):
 var ev=InputEventJoypadMotion.new();ev.axis=i;ev.axis_value=value
 root.push_input(ev)
func frames():
 await process_frame;await process_frame
func go():
 if not "saves" in OS.get_user_data_dir():quit(2);return
 g=load("res://game/Main.tscn").instantiate()
 root.add_child(g);g.set_process(false)
 await frames()
 verify(g.PLAY_STORE and g.VERSION=="0.7.0","Distribution")
 verify(g.tv_mode,"TV simulated")
 var sizes=[Vector2i(540,960),Vector2i(800,1280),Vector2i(1280,800),Vector2i(1920,1080),Vector2i(1280,720)]
 for s in sizes:
  root.size=s
  await frames()
  g.show_home()
  await frames()
  verify(g.home_panel.get_global_rect().end.x<=g.stack.size.x+1,"Accueil largeur "+str(s))
  verify(g.home_panel.get_global_rect().end.y<=g.stack.size.y+1,"Accueil hauteur "+str(s))
  verify(root.gui_get_focus_owner()!=null and root.gui_get_focus_owner().is_visible_in_tree(),"Focus accueil")
  g.show_settings()
  await frames()
  verify(root.gui_get_focus_owner()!=null and root.gui_get_focus_owner().is_visible_in_tree(),"Focus réglages")
  var texts=[]
  for l in g.modal.find_children("*","Label",true,false):texts.append(l.text)
  verify("Les mises à jour sont gérées exclusivement par Google Play." in texts,"Canal Play")
  g.check_update();verify(not g.update_check_busy and g.latest_url=="","Pas de sideload")
  g.close_modal()
  g.start_game(1,{"chapter":0,"sector":0,"route_seed":63015,"distance":52.0,"entry_speed":10.0,"events":range(100),"collected":range(100)})
  await frames()
  var d=g.dash
  verify(g.game_view.get_global_rect().end.y<=d.get_global_rect().position.y+1,"HUD sur scène")
  verify(d._wide==(s.x>s.y),"Mode paysage "+str(s))
  for i in 4:
   verify(d.get_global_rect().has_point(d.get_button_center(i)),"Action hors écran")
  joy(JOY_BUTTON_A,true);verify(g.jump_timer>0.0,"Saut A");joy(JOY_BUTTON_A,false)
  joy(JOY_BUTTON_B,true);verify(d.braking,"Frein B");joy(JOY_BUTTON_B,false);verify(not d.braking,"Relâche B")
  joy(JOY_BUTTON_X,true);verify(d._pressed[2],"Attaque X maintenue");joy(JOY_BUTTON_X,false)
  axis(JOY_AXIS_LEFT_X,-.85);verify(d.stick.x<-.8,"Stick gauche");axis(JOY_AXIS_LEFT_X,0)
  joy(JOY_BUTTON_START,true);joy(JOY_BUTTON_START,false);await frames();verify(g.paused and root.gui_get_focus_owner()!=null,"Pause Start")
  joy(JOY_BUTTON_B,true);joy(JOY_BUTTON_B,false);verify(not g.paused,"Retour B")
  g.show_home()
  await frames()
 g.start_game(1,{"chapter":0,"sector":0,"route_seed":63015,"distance":g.Route.fork_at(0,0,0)-5,"entry_speed":0,"events":range(100),"collected":range(100)})
 await frames()
 verify(g.switch_open(),"Aiguillage")
 joy(JOY_BUTTON_DPAD_RIGHT,true);joy(JOY_BUTTON_DPAD_RIGHT,false);verify(g.junction_choice==-1,"Voie droite")
 key(KEY_LEFT,true);key(KEY_LEFT,false);verify(g.junction_choice==1,"Télécommande gauche")
 g.choose_track(1);key(KEY_ENTER,true);key(KEY_ENTER,false);verify(g.junction_choice==g.Junction.advice(g.world.junction,g.health,g.bag),"OK conseil")
 for player in g.fixed_sounds.values():player.stop()
 await create_timer(.25).timeout
 g.queue_free();await process_frame
 print("PLAY_DEVICES checks=",checks," errors=",errors)
 quit(errors)
