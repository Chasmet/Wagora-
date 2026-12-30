extends SceneTree
var g
var errors=0
func check(ok,msg):
 if not ok:
  errors+=1;push_error(msg)
func tick(n):
 for i in n:g._process(1.0/30)
func _initialize():call_deferred("go")
func go():
 if not "saves" in OS.get_user_data_dir() or not OS.get_cmdline_user_args().has("--test"):quit(2);return
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 g.start_game(1,{"coins":1500,"sector":0,"distance":57,"events":[0]})
 tick(30)
 check(g.claimed and g.bag.weapon!=0,"Coffre")
 var old=g.bag.weapon
 g.save_home();g.show_shop();g.purchase("power",95);g.purchase("paint",160);g.purchase("outfit",120)
 g.purchase("potions",30);g.purchase("shield",40);g.purchase("motor",90)
 var balance=g.coins
 g.close_modal();g.continue_game()
 check(g.coins==balance and g.bag.weapon==old and g.bag.power==1 and g.bag.outfit==1 and g.bag.motor==1,"Boutique")
 check(g.gear.accents[0].visible and g.gear.accents[2].visible,"Apparence")
 g.health=50;g.damage(16);check(g.health==50 and g.bag.shield==0,"Bouclier")
 g.damage(16);check(g.health==74 and g.bag.potions==0,"Potion")
 g.toggle_foot();tick(24)
 check(g.mode_foot,"Sortie")
 for i in 12:
  g.dash.stick=Vector2.RIGHT.rotated(i*TAU/12)
  g.orbit=i*TAU/12
  tick(45)
  check(g.world.wagon.position.distance_to(g.world.foot_model.position)<=6.0001,"Distance")
  check(g.world.camera.transform.is_finite(),"Caméra")
 g.attack();tick(2);check(g.gear.beam.visible,"Arme à pied")
 g.toggle_foot();tick(25)
 check(not g.mode_foot,"Retour")
 for i in 3:
  g.start_game(1,{"sector":7,"distance":9999,"events":[0,1],"boss_intro_seen":true,"gear":{"weapon":i},"coins":10})
  tick(110)
  check(g.health<100 and g.boss_hp>0,"Riposte")
  g.attack();tick(1)
  var hp=g.boss_hp
  g.save_home();g.continue_game()
  check(g.boss_hp==hp and g.bag.weapon==i,"Reprise combat")
  for j in 540:
   if g.cinematic:break
   g.attack();tick(1)
  check(g.boss_hp==0 and g.coins==70 and g.cinematic,"Victoire")
  g.finish_cut();g.show_shop();g.purchase("w1" if i!=1 else "w2",45 if i!=1 else 55)
  g.summary_screen();g.next_chapter()
  check(g.ch==1 and g.bag.weapon!=i,"Boutique entre chapitres")
  tick(100)
  check(g.tracks[0].playing and g.tracks[0].volume_db< -15.0,"Mixage")
  g.show_home()
 await create_timer(.5).timeout
 g.queue_free();await process_frame;await process_frame
 print("EQUIPMENT errors=",errors)
 quit(errors)
