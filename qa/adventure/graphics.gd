extends SceneTree
# Budgets Android et adaptation de la résolution. Déclencher des fenêtres de
# cinq secondes avec des fréquences contrôlées, indépendantes du PC de test.
const NAMES=["Ultra","Élevée","Équilibrée","Performance"]
const WIDTH=[1080,864,640,416]
const PIXELS=[1800000,1100000,640000,400000]
var g
var errors=0
var checks=0

func _initialize():call_deferred("go")

func check(ok:bool,reason:String):
 checks+=1
 if not ok:
  errors+=1
  push_error(reason)

func budget(profile:int,logical:Vector2,physical_width:float,target:Vector2i,label:String):
 var aspect=logical.y/logical.x
 var cap=minf(physical_width,minf(float(WIDTH[profile]),sqrt(float(PIXELS[profile])/aspect)))
 var expected=Vector2(cap,cap*aspect)
 var tag="%s • %s • %s "%[label,NAMES[profile],target]
 check(target.x>0 and target.y>0 and target.x<=WIDTH[profile] and target.x*target.y<=PIXELS[profile],tag+"budget dépassé")
 check(target.x<=physical_width and target.y<=ceilf(physical_width*aspect),tag+"suréchantillonnage mobile")
 check(absf(float(target.x)*aspect-target.y)<=maxf(1,aspect)+.01,tag+"image déformée")
 check(absf(target.x-expected.x)<=1.01 and absf(target.y-expected.y)<=1.01,tag+"taille attendue proche de "+str(expected))

func frame(profile:int,label:String):
 # Le redimensionnement de la texture est différé par le jeu.
 await process_frame
 await process_frame
 budget(profile,g.game_view.size,root.size.x,g.sub.size,label)
 check(g.sub.scaling_3d_scale<=1.0 and g.sub.msaa_3d==Viewport.MSAA_DISABLED,label+" suréchantillonnage du rendu 3D")

func windows(fps:float,count:int):
 for i in count:g.adjust_mobile(fps)

func go():
 var args=OS.get_cmdline_user_args()
 if not args.has("--test") or not args.has("--android-safe-test") or not "saves" in OS.get_user_data_dir():
  push_error("Utiliser --test --android-safe-test et un répertoire saves isolé")
  quit(2);return
 root.size=Vector2i(1080,2400)
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 g.settings.adaptive=true
 g.start_game(1,{"chapter":0,"sector":0,"distance":3,"entry_speed":13.5})
 await process_frame
 await process_frame
 check(g.safe_mobile and root.size==Vector2i(1080,2400),"Simulation Android en portrait indisponible")
 var logical:Vector2=g.game_view.size
 var full:Vector2=g.stack.size
 var compact=Vector2(full.x,full.x*1.14)
 check(g.can_drive(),"Conduite indisponible")
 for i in 4:
  g.settings.graphics=i
  g.apply_settings()
  await frame(i,"Conduite")
  var target:Vector2i=g.render_target_for(full,1080)
  budget(i,full,1080,target,"Cinématique")
  budget(i,compact,1440,g.render_target_for(compact,1440),"Plafond de largeur")
  for width in [320,540,720,1440]:
   budget(i,logical,width,g.render_target_for(logical,width),"Écran de %d px"%width)
  print(NAMES[i]," conduite=",g.sub.size," cinématique=",target)
 if g.has_method("adjust_mobile"):
  g.settings.graphics=0
  g.apply_settings()
  windows(25,2)
  await frame(0,"Seuil de 25 i/s")
  windows(24,1)
  await frame(0,"Une baisse isolée")
  windows(24,1)
  await frame(1,"Deux fenêtres lentes")
  g.apply_settings()
  await frame(1,"Réglages inchangés")
  g.advance_sector()
  check(g.sector==1 and g.settings.graphics==0,"La transition modifie la préférence utilisateur")
  await frame(1,"Passage au circuit suivant")
  windows(22,2)
  await frame(2,"Deuxième baisse")
  windows(20,2)
  await frame(3,"Troisième baisse")
  windows(10,6)
  await frame(3,"Plancher de performance")
  windows(28,4)
  await frame(3,"Pas de remontée à 28 i/s")
  windows(29,3)
  await frame(3,"Trois fenêtres rapides")
  windows(29,1)
  await frame(2,"Quatre fenêtres rapides")
  windows(30,4)
  await frame(1,"Deuxième remontée")
  windows(30,4)
  await frame(0,"Retour à Ultra")
  g.settings.graphics=1
  g.apply_settings()
  windows(30,8)
  await frame(1,"Plafond choisi par le joueur")
  windows(22,2)
  await frame(2,"Adaptation depuis Élevée")
  g.settings.adaptive=false
  g.apply_settings()
  await frame(1,"Retour au réglage fixe")
  windows(12,6)
  await frame(1,"Adaptation désactivée")
  check(g.settings.graphics==1,"Le profil configuré a été écrasé")
 else:check(false,"Méthode adjust_mobile absente")
 g.show_home()
 for player in g.fixed_sounds.values():player.stop()
 await create_timer(.3).timeout
 g.queue_free()
 await process_frame
 await process_frame
 print("Graphismes Android contrôles=",checks," erreurs=",errors)
 quit(0 if errors==0 else 1)
