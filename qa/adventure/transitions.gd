extends SceneTree
# Cold starts, skip, and recovery at the boundaries of the three shots.
const Saves=preload("res://game/SaveStore.gd")
const Route=preload("res://game/Route.gd")
var g
var errors=0
var checks=0
func verify(ok:bool,msg:String):
 checks+=1
 if not ok:
  errors+=1
  push_error(msg)
func _initialize():call_deferred("go")
func tick(n:int):
 for i in n:g._process(1.0/30)
func reload_game():
 verify(g.save_game(),"Save failed")
 g.show_home()
 verify(not g.voice.playing and not g.running,"Home leaked audio or gameplay")
 g.continue_game()
func scene(name:String):
 verify(g.cinematic and g.cut_kind==name and g.cut_panel.visible and not g.can_drive(),"Cut missing: "+name)
 var progress=g.d
 var health=g.health
 tick(25)
 g.do_jump();g.interact();g.attack();g.brake_tap()
 verify(g.d==progress and g.health==health and g.beat==0.0 and not g.beat_ok,"Input reached simulation: "+name)
 var elapsed=g.cut_time
 g._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
 tick(10)
 verify(is_equal_approx(g.cut_time,elapsed),"Background cut advanced: "+name)
 g._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
 tick(2)
 verify(g.cut_time>elapsed,"Frozen on focus regain: "+name)
func finish(ch:int,stage:int):
 var data={"chapter":ch,"sector":7,"distance":Route.START+Route.distance_of(ch,7),"phase":"drive","entry_speed":13.5,"boss_stage":stage,"coins":670,"health":91,"driving":114.0,"events":range(100),"collected":range(100)}
 g.start_game(1,data)
 tick(2)
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():quit(2);return
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 g.continue_game()
 scene("intro")
 reload_game()
 scene("intro")
 g.finish_cut();g.finish_cut()
 verify(g.can_drive() and not g.voice.playing and not g.cut_panel.visible,"Intro skipped twice")
 reload_game()
 verify(g.can_drive() and g.d==Route.START,"Intro should not replay")
 finish(0,0)
 scene("boss")
 reload_game()
 scene("boss")
 g.back()
 verify(g.can_drive() and g.boss_stage==0 and not g.voice.playing,"Back did not skip")
 reload_game()
 verify(g.at_finish() and g.can_drive() and g.boss_stage==0,"Duel replayed briefing")
 for chapter in [0,9]:
  g.settings.effects=chapter==9
  finish(chapter,2)
  verify(g.can_drive() and g.boss_stage==2,"Interrupted duel")
  tick(27)
  for i in 150:
   if g.cinematic:break
   if g.beat>3.0-.08*chapter:g.do_jump()
   g.attack();tick(1)
  verify(g.boss_stage==3 and g.coins==730+chapter*10 and g.health==91,"Boss did not end")
  scene("victory")
  verify(Saves.latest()==1,"Unseen victory not recoverable")
  reload_game()
  scene("victory")
  g.finish_cut()
  if chapter==0:
   verify(g.lock_modal and g.paused and not g.voice.playing,"Cannot confirm next chapter")
   reload_game()
   verify(g.phase=="pending" and g.lock_modal and not g.cinematic and g.coins==730+chapter*10,"Victory unexpectedly repeated")
   g.next_chapter();g.next_chapter()
   verify(g.ch==1 and g.coins==730+chapter*10,"Double chapter increment")
   scene("intro")
  else:
   verify(Saves.latest()==0 and g.finale and g.cut_kind=="council","Unfinished campaign")
   g.finish_cut()
   verify(not g.running and not g.voice.playing,"Council did not end")
   g._select(1,false)
   verify(g.finale and g.cut_kind=="council","Cannot replay council")
   g.finish_cut()
 # Earlier releases stored no cinematic flags. A victory already earned
 # must load as a summary, not as a new encounter.
 var old={"chapter":1,"sector":7,"phase":"pending","cleared":2,"distance":Route.START+Route.legacy_distance_of(1,7),"driving":500.0,"boss_stage":3,"coins":717,"health":82.0,"energy":100.0,"events":[],"collected":[]}
 verify(Saves.save(1,old),"Old summary invalid")
 g.continue_game()
 verify(g.ch==1 and g.lock_modal and g.at_finish() and not g.cinematic,"Migrated summary inaccessible")
 g.next_chapter()
 verify(g.ch==2 and g.coins==717 and g.cut_kind=="intro","Migrated summary cannot advance")
 g.show_home()
 for player in g.fixed_sounds.values():player.stop()
 await create_timer(.3).timeout
 g.queue_free()
 await process_frame
 await process_frame
 await create_timer(.2).timeout
 verify(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==0,"Orphan nodes")
 print("TRANSITIONS checks=",checks," errors=",errors)
 quit(0 if errors==0 else 1)
