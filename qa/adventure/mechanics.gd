extends SceneTree
const Saves=preload("res://game/SaveStore.gd")
const Route=preload("res://game/Route.gd")
var g
var errors=0
var checks=0
func _initialize():call_deferred("go")
func verify(ok:bool,msg:String):
 checks+=1
 if not ok:
  errors+=1
  push_error(msg)
func tick(n:int):
 for i in n:
  g._process(1.0/30)
func setup(c:int,s:int,d:float,mods:Dictionary={}):
 var data={"legacy_junction":true,"route_seed":63015,"chapter":c,"sector":s,"distance":d,"coins":640,"health":100,"entry_speed":13.5,"events":range(100),"collected":range(100)}
 data.merge(mods,true)
 g.start_game(1,data)
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():quit(2);return
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 # Existing schema 2 file, with neither upgrades nor the new feature fields.
 var legacy={"chapter":1,"sector":0,"phase":"drive","distance":101.10,"driving":8.0,"cleared":1,"boss_stage":0,"health":88.0,"energy":92.0,"coins":656,"side":0,"fork_paid":false,"events":[],"collected":[]}
 # Captured chapter 2 progress. The first obstacle and nine coins
 # are behind the wagon on the original 0.3/0.4 course.
 legacy.events=[0];legacy.collected=range(9)
 var expected=Route.migrate_save(legacy.duplicate(true).merged({"schema":2}))
 verify(Saves.save(1,legacy),"Legacy save write")
 g.show_home();g.continue_game()
 verify(g.ch==1 and g.sector==0 and g.coins==656 and absf(g.d-expected.distance)<.01 and g.d>Route.START and g.d<101.1,"Progress lost")
 verify(g.health==88 and g.energy==92 and g.upgrades=={"hull":0,"boost":0,"nim":0},"Legacy stats")
 verify(Saves.load_slot(1).collected.map(func(v):return int(v))==expected.collected and Saves.load_slot(1).events.map(func(v):return int(v))==expected.events,"IDs not remapped")
 verify(Saves.load_slot(1).route_version==Route.ROUTE_VERSION,"Missing route version")
 g.save_home();g.continue_game()
 verify(is_equal_approx(g.d,expected.distance) and g.coins==656,"Second migration on reload")
 # Optional workshop purchase, persist and preserve on sector/chapter.
 g.show_pause();g.show_workshop()
 g.buy_upgrade("hull");g.buy_upgrade("boost");g.buy_upgrade("nim")
 verify(g.coins==521 and g.upgrades=={"hull":1,"boost":1,"nim":1},"Workshop")
 verify(int(Saves.load_slot(1).upgrades.hull)==1 and int(Saves.load_slot(1).upgrades.boost)==1 and int(Saves.load_slot(1).upgrades.nim)==1,"Purchase not saved")
 for i in 2:g.buy_upgrade("hull")
 verify(g.upgrades.hull==3 and g.coins==306,"Upgrade costs")
 g.buy_upgrade("hull");verify(g.coins==306,"Excess purchase")
 g.close_modal();g.health=100;g.damage(20)
 verify(g.health==86,"Hull effect")
 g.energy=0;g._process(.1);verify(absf(g.energy-1.0)<.01,"Nim regeneration")
 g.save_game();g.show_home();g.continue_game()
 verify(g.upgrades.hull==3 and g.upgrades.nim==1 and g.coins==306,"Reload workshop")
 g.advance_sector();verify(g.upgrades.hull==3 and g.upgrades.boost==1,"Sector upgrade persistence")
 # Deterministic accelerator, first pad in an otherwise cleared sector.
 setup(0,0,3.0)
 var pad:Dictionary=g.world.adventure.pads[0];var at:float=pad.d
 setup(0,0,at-2.0,{"upgrades":{"boost":1}})
 tick(7)
 verify(g.world.adventure.pads[0].done and g.boost_time>4.0,"Boost activated")
 var peak=0.0
 for i in 11:
  g._process(1.0/30)
  peak=maxf(peak,g.speed)
 verify(peak>20.7 and peak<=75.0/3.6+.0001,"Boost speed")
 var before:float=g.boost_time
 g.show_pause();tick(20)
 verify(is_equal_approx(g.boost_time,before),"Paused boost")
 g.close_modal()
 g.dash.braking=true;tick(1);g.dash.braking=false
 verify(before>0 and g.boost_time==0.0,"Brake cancels boost")
 verify(Saves.load_slot(1).boost_pads.map(func(v):return int(v)).has(0),"Pad consumed")
 g.save_game();g.show_home();g.continue_game()
 verify(g.world.adventure.pads[0].done and g.boost_time==0.0,"Pad repeated on reload")
 # Golden bypass success and one-time bonus.
 setup(0,1,3.0)
 var branch:float=g.world.branch_start
 setup(0,1,branch-4.0)
 g.dash.stick=Vector2.RIGHT
 var old_coins:int=g.coins
 for i in 95:
  if g.world.adventure.gold_d-g.d<6.0 and not g.world.adventure.gold_done:g.do_jump()
  g._process(1.0/30)
  if g.world.adventure.gold_done:break
 verify(g.junction_choice==-1 and g.world.adventure.gold_done,"Gold route")
 verify(g.coins==old_coins+30,"Gold bonus")
 verify(g.health==100,"Gold collision on successful jump")
 g.save_game();g.show_home();g.continue_game()
 verify(g.world.adventure.gold_done and g.coins==old_coins+30,"Duplicated treasure")
 # Green route needs an explicit choice.
 setup(0,1,branch-4,{"health":50.0})
 tick(90)
 verify(g.d<branch and g.speed==0 and g.junction_choice==0 and g.health==50,"Forced choice")
 g.dash.stick=Vector2.LEFT
 tick(90)
 verify(g.junction_choice==1 and g.health==78 and g.world.adventure.gold_done,"Safe route")
 # Check jump and collision at the adjusted location.
 setup(0,1,3.0)
 var event:Dictionary={}
 for e in g.world.world_events:
  if e.kind=="jump":
   event=e;break
 var old_event_d:float=event.d
 var event_id:int=g.world.world_events.find(event)
 var done=[]
 for i in event_id:done.append(i)
 setup(0,1,old_event_d-7.0,{"events":done})
 event=g.first_event()
 verify(event.d==old_event_d and event.kind=="jump" and event.has("obstacle_name"),"Legacy event mapping")
 g.do_jump();tick(40)
 verify(event.done and g.health==100,"New obstacle jump")
 # Same passage without jump incurs original collision damage.
 setup(0,1,old_event_d-7.0,{"events":done})
 event=g.first_event();tick(40)
 verify(event.done and g.health==83,"New obstacle damage")
 event={};pad={};g.show_home()
 # Give the audio mixer time to finish stop requests before destroying players.
 for player in g.fixed_sounds.values():player.stop()
 await create_timer(0.35).timeout
 g.queue_free();await process_frame;await process_frame
 await create_timer(0.15).timeout
 verify(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==0,"Orphan nodes")
 print("MECHANICS checks=",checks," errors=",errors," speed=",peak*3.6)
 quit(errors)
