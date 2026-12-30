extends SceneTree
# Simule de vrais appuis sur le cockpit, jusque dans les images où deux
# doigts commandent l'aiguillage avant le prochain calcul de la conduite.
const Route=preload("res://game/Route.gd")
var g
var errors=0
var checks=0
var context=""

func _initialize():call_deferred("go")

func check(ok:bool,reason:String):
 checks+=1
 if not ok:
  errors+=1
  push_error(context+" "+reason)

func touch(pos:Vector2,index:int,pressed:bool):
 var t=InputEventScreenTouch.new()
 t.index=index;t.position=pos;t.pressed=pressed
 root.push_input(t,true)

func tap(pos:Vector2):
 touch(pos,1,true)
 touch(pos,1,false)

func button(side:int)->Vector2:
 var area:Rect2=g.dash.LEFT_AREA if side==1 else g.dash.RIGHT_AREA
 return g.dash.get_global_transform_with_canvas()*(g.dash._origin+area.get_center()*g.dash._s)

func stick(side:int)->Vector2:
 return g.dash.get_stick_center()+Vector2(-side*g.dash._s*g.dash._pad_r*.6,0)

func roll(target:float,dt:float):
 for i in 300:
  if g.d>=target:return
  g._process(dt)
 check(false,"Le wagon reste bloqué avant %.2f m"%target)

func verify_position(side:int):
 var w=g.world
 var off:float=(w.wagon.position-w.position_at(g.d)).dot(w.right_at(g.d))
 check(off*side>1.5 and absf(off-w.bypass(g.d,side))<.01,"Le wagon quitte la voie sélectionnée")
 check(w.intent==side and g.junction_choice==side,"Mauvaise voie active")
 check(w.lane_lights[side].emission_energy_multiplier>w.lane_lights[-side].emission_energy_multiplier,"Mauvaise voie éclairée")

func replay(side:int,dt:float):
 var fork=Route.fork_at(0,5,0)
 g.start_game(1,{"legacy_junction":true,"route_seed":63015,"chapter":0,"sector":5,"distance":fork-36,"entry_speed":13.5,"health":40,"coins":100,"events":[0,1],"collected":range(100)})
 await process_frame
 check(not g.switch_open() and not g.dash._data.junction,"Choix prématuré")
 tap(button(-side))
 check(g.junction_choice==0,"Appui hors aiguillage accepté")
 roll(fork-30,dt)
 check(g.dash._data.junction and g.switch_open(),"Boutons absents à l’approche")
 check(g.dash.get_global_rect().has_point(button(side)) and button(1).x<button(-1).x,"Bouton hors du cockpit ou inversé")
 if side==1:
  # Modifier le choix à pleine vitesse, sans attendre une image entre les appuis.
  tap(button(-side))
  check(g.junction_choice==-side and g.dash._data.choice==-side,"Premier appui ignoré")
  tap(button(side))
  check(g.junction_choice==side and g.dash._data.choice==side,"Changement d’avis ignoré")
  g.save_home();g.continue_game()
  check(not g.fork_paid and g.switch_open() and g.junction_choice==side,"Choix perdu à la reprise de l’approche")
 else:
  for i in ceili(5.0/dt):g._process(dt)
  check(absf(g.d-(fork-3))<.01 and g.speed==0 and g.junction_choice==0 and g.switch_open(),"Départ forcé sans décision")
  var mid=fork+12.0
  var w=g.world
  var left:Vector3=w.position_at(mid)+w.right_at(mid)*w.bypass(mid,1)
  var right:Vector3=w.position_at(mid)+w.right_at(mid)*w.bypass(mid,-1)
  check(w.camera.unproject_position(left).x<w.camera.unproject_position(right).x,"Voies inversées dans la caméra")
  tap(stick(side))
  check(g.dash.stick==Vector2.ZERO and g.junction_choice==side,"Geste bref du joystick perdu")
  touch(stick(-side),0,true)
  check(g.junction_choice==-side,"Joystick maintenu ignoré")
  tap(button(side))
  g._process(dt)
  check(g.junction_choice==side,"Le joystick maintenu annule le dernier appui")
  touch(stick(-side),0,false)
 check(not g.paused and not g.fork_paid and g.health==40 and g.coins==100,"Pause ou gain avant l’entrée")
 roll(fork+9.0,dt)
 check(g.fork_paid and not g.dash._data.junction and not g.switch_open(),"Aiguillage non verrouillé")
 verify_position(side)
 var hp=68 if side==1 else 40
 var coins=100 if side==1 else 112
 check(g.health==hp and g.coins==coins,"Mauvaise récompense à l’entrée")
 var saved:float=g.d
 g.save_home();g.continue_game()
 check(g.saved_ok and g.fork_paid and absf(g.d-saved)<.01 and g.sector==5,"Reprise en cours d’aiguillage impossible")
 verify_position(side)
 tap(button(-side));tap(stick(-side))
 check(g.junction_choice==side and not g.paused,"Changement de rail interdit après engagement")
 roll(fork+24.1,dt)
 # La barre dorée a été volontairement manquée. Seule la prime fixe est due.
 check(g.coins==coins and (side==-1 or g.health==hp),"Récompense perdue ou doublée après reprise")
 check(g.world.bypass(g.d,side)==0 and not g.dash._data.junction,"Raccord incomplet")
 g.show_home()
 await process_frame

func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():quit(2);return
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 for size in [Vector2i(540,960),Vector2i(1080,2400),Vector2i(720,1640)]:
  root.size=size
  await process_frame
  for side in [1,-1]:
   context=str(size)+" "+("gauche" if side==1 else "droite")
   await replay(side,.1 if size.x==720 else 1.0/30)
 for player in g.fixed_sounds.values():player.stop()
 await create_timer(.3).timeout
 g.queue_free()
 await process_frame
 await process_frame
 await create_timer(.2).timeout
 print("Aiguillages contrôles=",checks," erreurs=",errors)
 quit(0 if errors==0 else 1)
