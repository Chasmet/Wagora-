extends SceneTree
# Régression de logique à 30 pas/s. --realtime pour un pas par trame, sinon simulation accélérée.
const S=preload("res://game/SaveStore.gd")
const STEP=1.0/30.0
var g
var errors=0
var checked=0
var loads=0
var realtime=false
func _initialize():call_deferred("go")
func verify(ok:bool,msg:String):
 checked+=1
 if not ok:
  errors+=1
  push_error("%s (secteur %d d=%.3f pièces=%d hp=%.1f)"%[msg,g.sector+1,g.d,g.coins,g.health])
func stamp(tag:String):
 print("%s sec=%d d=%.3f coins=%d hp=%.1f t_drive=%.3f"%[tag,g.sector+1,g.d,g.coins,g.health,g.driving])
func tick():
 g._process(STEP)
 if realtime:await process_frame
func check_restore():
 var prev=S.load_slot(1)
 verify(not prev.is_empty() and g.saved_ok,"Écriture impossible")
 g.show_home()
 await process_frame
 g.continue_game()
 await process_frame
 var now=S.load_slot(1)
 verify(g.can_drive() and prev.chapter==g.ch and prev.sector==g.sector,"Progression perdue")
 verify(absf(prev.distance-g.d)<0.001 and g.coins==prev.coins and g.health==prev.health,"État du joueur perdu")
 verify(now.events==prev.events and now.collected==prev.collected and now.fork_paid==prev.fork_paid,"Événements ou récompenses perdus")
 loads+=1
 stamp("RELOAD")
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():
  push_error("Only use isolated XDG_DATA_HOME under test/saves with -- --test");quit(2);return
 realtime=OS.get_cmdline_user_args().has("--realtime")
 if S.latest()!=0:
  push_error("Use an empty test directory");quit(2);return
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 g.start_game(1,{"chapter":0,"sector":0,"distance":575.21,"coins":69,"entry_speed":13.5,"fork_paid":true,"side":1,"events":range(20),"collected":range(60)})
 await process_frame
 print("VERSION ",g.VERSION," realtime=",realtime)
 # La sauvegarde du secteur 1 a déjà payé son embranchement.
 for i in range(500):
  if g.sector!=0:break
  await tick()
 verify(g.sector==1 and g.coins==69 and g.saved_ok,"Transition vers le secteur 2")
 stamp("ENTER")
 var attack=false
 var first_point=false
 var gate218=false
 var damage267=false
 var second_point=false
 var gate374=false
 var crossed=false
 var checkpoint=false
 var samples=[[17.5,70],[20.,71],[22.5,72],[56.9,73],[59.5,74],[62.1,78],[72.25,78],[217.3,101],[219.9,102],[254.3,103],[256.9,104],[259.6,105],[270.9,105],[294.16,106],[296.51,107],[299.19,113],[310.44,113],[324.39,113],[336.1,114],[337.89,114]]
 for i in range(4000):
  if g.sector!=1:break
  var e=g.first_event()
  if not e.is_empty():
   var gap=e.d-g.d
   match e.kind:
    "attack":
     if e.d==71.0 and g.d>=61.5:
      verify(g.coins==74,"Pièces avant attaque")
      g.attack();attack=true
      verify(e.done and g.pulse>0 and g.coins==77,"Attaque de Nim à 61,5 m")
      stamp("NIM")
     elif e.d!=71.0 and gap<15:g.attack()
    "brake":
     # Les journaux n’observent pas le tronçon 72-216. Un freinage raté reconstitue le solde de 100.
     if e.d!=119.0 and gap<20 and not g.brake_latch:g.brake_tap()
    "gate":
     if e.d==218.0 and g.d>=215.99:
      g.interact();gate218=true
      verify(e.done and g.coins==100 and absf(g.d-216)<0.01,"Porte 218")
      await check_restore()
     elif e.d!=218.0 and gap<6:
      g.interact()
      verify(e.done,"Commande Agir")
      if e.d==374.0:
       gate374=true
       stamp("GATE374")
    "jump":
     if e.d!=267.0 and gap<6:g.do_jump()
  g.dash.stick=Vector2.LEFT if g.d>280 and g.d<305 else Vector2.ZERO
  var before=g.health
  var old_d=g.d
  await tick()
  if g.sector!=1:break
  if old_d<266.8 and g.d>=266.8:
   verify(absf(before-g.health-17)<0.01,"Impact à 267 m")
   damage267=true
   stamp("HIT")
  while not samples.is_empty() and g.d>=samples[0][0]:
   var expected=samples.pop_front()
   verify(g.coins==expected[1],"Solde observé à %.2f = %d"%[expected[0],expected[1]])
  if not first_point and g.d>=72.25:
   first_point=true;stamp("REPLAY_033")
  if not second_point and g.d>=337.89:
   second_point=true;stamp("REPLAY_034")
  if not crossed and g.d>374.5:
   crossed=true;stamp("CROSSED374")
  if not checkpoint and g.d>390:
   checkpoint=true;verify(g.save_game(),"Sauvegarde après porte")
   await check_restore()
   verify(g.first_event().d==423.0,"Porte réapparue")
  if i%150==0 and not realtime:await process_frame
 verify(attack and first_point and gate218 and damage267 and second_point and gate374 and crossed and checkpoint and samples.is_empty(),"Points de passage incomplets")
 verify(g.sector==2 and g.saved_ok and S.load_slot(1).sector==2,"Transition vers le secteur 3")
 stamp("ENTER")
 await check_restore()
 for i in 80:await tick()
 verify(g.d>20 and g.sector==2 and g.can_drive(),"Départ secteur 3")
 verify(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==0,"Nœuds orphelins")
 print("QA_REPLAY checks=",checked," reloads=",loads," errors=",errors)
 g.show_home();g.queue_free();await process_frame;await process_frame;quit(1 if errors else 0)
