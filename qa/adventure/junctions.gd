extends SceneTree
const J=preload("res://game/Junction.gd")
const Route=preload("res://game/Route.gd")
const Saves=preload("res://game/SaveStore.gd")
var g
var checks=0
var errors=0
func _initialize():call_deferred("go")
func check(ok:bool,msg:String):
 checks+=1
 if not ok:
  errors+=1
  if errors<24:push_error(msg)
func roll(at:float,jump:bool=false):
 for i in 200:
  if g.d>=at:return
  if jump and not g.world.adventure.gold_done and g.world.adventure.gold_d-g.d<5.7:g.do_jump()
  g._process(1.0/30)
 check(false,"Progression bloquée")
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():quit(2);return
 var total_plans=0
 var signatures={}
 for seed in range(1,51):
  for ch in 10:
   var left_count=0;var shapes={};var freebies=0;var signature=[];var previous=0;var streak=0
   for sec in 8:
    var p=J.plan(seed,ch,sec);total_plans+=1
    check(p==J.plan(seed,ch,sec),"Tirage non reproductible")
    check(not shapes.has(p.shape),"Forme répétée dans le chapitre");shapes[p.shape]=true
    if p.treasure==1:left_count+=1
    if p.challenge=="free":freebies+=1
    streak=streak+1 if previous==p.treasure else 1;previous=p.treasure
    check(streak<=2,"Trois trésors consécutifs du même côté")
    signature.append(p.treasure)
    for side in [1,-1]:
     check(J.offset(p,0,side,ch,sec)==0 and J.offset(p,1,side,ch,sec)==0,"Raccord non fermé")
     check(absf(J.offset(p,.001,side,ch,sec))<.001 and absf(J.offset(p,.999,side,ch,sec))<.001,"Raccord non tangent")
     for t in range(1,24):
      var x=J.offset(p,float(t)/24,side,ch,sec)
      check(x*side>0 and absf(x)<=4.01,"Voie traverse le centre ou la limite")
    var t=float(p.gold_at)/24
    check(J.offset(p,t,1,ch,sec)-J.offset(p,t,-1,ch,sec)>2.0,"Cadeau trop proche de l'autre voie")
   check(left_count==4 and shapes.size()==8 and freebies==2,"Distribution biaisée")
   signatures[str(signature)]=true
 check(signatures.size()>15,"Tirages trop similaires")
 print("PLANS ",total_plans," distributions=",signatures.size())
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 var seed=63015
 for sec in 8:
  var fork=Route.fork_at(0,sec,0)
  var p=J.plan(seed,0,sec)
  for choice in [int(p.treasure),-int(p.treasure)]:
   var gear={"shield":0,"potions":0}
   g.start_game(1,{"route_seed":seed,"chapter":0,"sector":sec,"distance":fork-5,"entry_speed":10.0,"coins":100,"health":40.0,"gear":gear,"events":range(100),"collected":range(100)})
   await process_frame
   check(g.world.junction==p and g.switch_open(),"Tirage incorrect en jeu")
   check(g.dash._data.left_reward==J.label(p,1,gear) and g.dash._data.right_reward==J.label(p,-1,gear),"Promesse incorrecte")
   check(g.dash._data.advice==J.advice(p,40,gear),"Conseil absent")
   g.choose_track(choice)
   g.save_home();g.continue_game()
   check(g.route_seed==seed and g.junction_choice==choice and g.world.junction==p,"Choix ou tirage changé avant le passage")
   roll(fork+4.0)
   check(g.fork_paid and g.junction_choice==choice,"Choix non appliqué")
   var old_hp:float=g.health
   var old_bag:Dictionary=g.bag.duplicate()
   if choice==p.treasure:check(g.coins==100+int(p.base) and g.health==40,"Prime incorrecte")
   else:
    check(g.coins==100,"Prime indue")
    match p.support:
     "shield":check(g.bag.shield==1,"Bouclier non attribué")
     "potion":check(g.bag.potions==1,"Potion non attribuée")
     _:check(g.health==40+int(p.repair),"Réparation incorrecte")
   var gold:Node3D=g.world.adventure.gold
   var gd:float=g.world.adventure.gold_d
   var off:float=(gold.position-g.world.position_at(gd)).dot(g.world.right_at(gd))
   check(is_equal_approx(off,g.world.bypass(gd,int(p.treasure))),"Cadeau mal placé")
   g.save_home();g.continue_game()
   check(g.world.junction==p and g.health==old_hp and g.bag==old_bag,"Reprise en aiguillage invalide")
   roll(fork+24.1,p.challenge=="jump" and choice==p.treasure)
   var expected=100+int(p.base)+int(p.bonus) if choice==p.treasure else 100
   check(g.coins==expected and g.world.adventure.gold_done,"Cadeau manqué ou dupliqué")
   g.save_home();g.continue_game()
   check(g.coins==expected and g.world.adventure.gold_done,"Récompense doublée au rechargement")
   g.show_home();await process_frame
 # Une partie de 0.6.2 enregistrée en pleine intersection garde ses repères.
 var fork=Route.fork_at(0,0,0)
 var old={"route_version":6,"chapter":0,"sector":0,"distance":fork+5.0,"coins":112,"health":100,"energy":100,"side":-1,"fork_paid":true,"phase":"drive","cleared":0,"driving":3.0,"boss_stage":0,"events":range(100),"collected":range(100),"gold_done":false}
 check(Saves.save(1,old),"Écriture ancienne sauvegarde")
 g.continue_game()
 check(g.world.junction.legacy and g.world.junction.treasure==-1 and g.world.adventure.gold_d==fork+12.0 and g.coins==112,"Migration phase active")
 var next_seed:int=g.route_seed
 g.advance_sector()
 check(g.route_seed==next_seed and not g.world.junction.legacy and g.world.junction==J.plan(next_seed,0,1),"Tirage du circuit suivant")
 for player in g.fixed_sounds.values():player.stop()
 await create_timer(.3).timeout
 g.queue_free();await process_frame;await process_frame
 print("JUNCTION checks=",checks," errors=",errors)
 quit(errors)
