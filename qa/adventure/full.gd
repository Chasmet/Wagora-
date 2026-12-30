extends SceneTree
# Test isolé sous Godot, jamais exporté dans l’application.
const S=preload("res://game/SaveStore.gd")
const R=preload("res://game/Route.gd")
var g
const STEP=1.0/30.0
var scenes=[]
var voiced=0
var starts={}
var totals=[]
var current_drive=0.0
var loops=0
var specials=0
var flipped_save=false
var errors=0
var max_speed=0.0
var pads_total=0
var boosts=0
var gold_success=0
var landmarks=0
var broken=0
var gates_single=0
var brakes_single=0
var auto_sectors=0
var nim_states={}
var boss_km_checks=0
func _initialize():
 call_deferred("go")
func check(ok:bool,reason:String):
 if not ok:
  errors+=1
  push_error(reason)
func touch(p:Vector2,index:int,down:bool):
 var t=InputEventScreenTouch.new()
 t.index=index;t.position=p;t.pressed=down
 root.push_input(t,true)
func press(idx:int):
 touch(g.dash.get_button_center(idx),1,true)
 touch(g.dash.get_button_center(idx),1,false)
# Elapsed simulation time, including every shot, rather than media playback
# or time taken by the host machine to evaluate the test in headless mode.
func watch(kind:String)->float:
 var tag="%02d/%s"%[g.ch+1,kind]
 check(g.cinematic and g.cut_kind==kind and not g.can_drive(),"Cut missing "+tag)
 if not g.cinematic or g.cut_kind!=kind:return 0.0
 scenes.append(tag)
 var cam=g.council_cam if kind=="council" else g.world.camera
 var start:Vector3=cam.global_position
 var moved=false
 var lines={}
 var from_distance:float=g.d
 var from_driving:float=g.driving
 var initial_beat:float=g.beat
 var from_health:float=g.health
 var from_stage:int=g.boss_stage
 var speech=g.voice.stream
 if speech!=null:
  var resource=speech.get_instance_id()
  check(not starts.has(resource),"Duplicate voice stream "+tag)
  starts[resource]=true
  check(speech.get_length()>1.0 and not speech.loop,"Invalid voice stream "+tag)
  check(absf(speech.get_length()-g.cut_data.duration)<.08,"Sound length "+tag)
  voiced+=1
 elif OS.get_cmdline_user_args().has("--require-voices"):
  check(false,"No voice stream "+tag)
 var elapsed=0.0
 while g.cinematic and g.cut_kind==kind and elapsed<20.0:
  if not g.cut_label.text.is_empty():lines[g.cut_label.text]=true
  var cue=g.cut_data.lines[int(g.cut_time>=g.cut_data.split)]
  if g.cut_label.text!=cue[1] or g.cut_name.text!=cue[0].to_upper():
   check(false,"Voice/subtitle mismatch "+tag);break
  moved=moved or start.distance_to(cam.global_position)>.05
  if not cam.global_transform.is_finite() or not g.cut_panel.visible or g.dash.visible:
   check(false,"Presentation "+tag);break
  if g.d!=from_distance or g.driving!=from_driving or g.beat!=initial_beat or g.health!=from_health or g.boss_stage!=from_stage:
   check(false,"Gameplay advanced during "+tag);break
  g._process(STEP)
  elapsed+=STEP
 check(moved,"No camera motion "+tag)
 check(lines.size()>=2,"Missing dialogue "+tag)
 check(elapsed>=3.0 and elapsed<20.0,"Duration "+tag)
 if g.cinematic and g.cut_kind==kind:
  check(false,"Cinematic stuck "+tag);g.finish_cut()
 return elapsed
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():
  push_error("Use an isolated XDG_DATA_HOME under a test/saves directory and -- --test");quit(2);return
 var f=FileAccess.open(S.OLD+"1.json",FileAccess.WRITE)
 f.store_string('{"chapter":9,"schema":1,"boss_hp":0,"saved_at":10000000000}');f.close()
 check(S.latest()==0,"Legacy picked")
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 if OS.get_cmdline_user_args().has("--test-ultra"):g.settings.graphics=0;g.apply_settings()
 g.continue_game()
 for chapter in 10:
  check(g.ch==chapter and g.sector==0 and g.driving==0,"Start error")
  var film_time=watch("intro")
  current_drive=0.0
  check(g.d==3.0 and g.driving==0.0,"Intro control")
  g.finish_cut()
  check(g.can_drive(),"No interactivity")
  await process_frame
  if chapter==0:
   touch(g.dash.get_stick_center()+Vector2(0,-54),0,true)
   for step in 30:g._process(STEP)
   current_drive+=1.0
   check(g.speed>5,"Accelerate")
   press(0);check(g.jump_timer>0.8,"Jump")
   touch(g.dash.get_button_center(1),1,true)
   g._process(STEP);current_drive+=STEP
   check(g.dash.braking and g.dash.stick.y<0,"Multi-touch")
   touch(g.dash.get_button_center(1),1,false)
   touch(g.dash.get_stick_center(),0,false)
   touch(Vector2(50,90),0,true);touch(Vector2(50,90),0,false)
   var t=g.driving
   g._process(1)
   check(g.paused and not g.dash.braking and g.dash.stick==Vector2.ZERO and t==g.driving,"Pause")
   g.close_modal()
  var places={}
  for sec in 8:
   check(g.sector==sec and g.ch==chapter and g.phase=="drive","Wrong sector")
   check(not places.has(g.world.biome.place),"Décor répété")
   places[g.world.biome.place]=true
   pads_total+=g.world.adventure.pads.size()
   check(g.world.adventure.pads.size()==2,"Missing accelerator")
   if is_instance_valid(g.world.adventure.landmark):landmarks+=1
   broken+=g.world.rail_gaps.size()
   var inverted=false
   var count=0
   var old_remaining:float=g.boss_remaining()
   var had_special=false
   while g.sector==sec and not g.at_finish() and count<2200:
    g.dash.stick=Vector2(-int(g.world.junction.treasure)*(1 if sec%2==1 else -1),0) if g.d>g.world.branch_start-27 and g.d<g.world.branch_start else Vector2.ZERO
    if sec%2==1 and g.junction_choice==int(g.world.junction.treasure) and g.world.adventure.gold_d-g.d<6 and not g.world.adventure.gold_done:g.do_jump()
    g.dash.braking=false
    var prev_boost:float=g.boost_time
    var prev_gold:bool=g.world.adventure.gold_done
    var adv=g.world.adventure
    var e=g.first_event()
    if not e.is_empty():
     var gap=e.d-g.d
     if e.kind=="gate" and gap<6:
      press(3)
      check(e.done,"Single Agir failed")
      gates_single+=1
     elif e.kind=="attack" and gap<22:
      if chapter==0 and sec==0:press(2)
      else:g.attack()
     elif e.kind=="jump" and gap<6:g.do_jump()
     elif e.kind=="brake" and gap<20 and not g.brake_latch:
      press(1);brakes_single+=1
    had_special=had_special or g.sequence._hit
    g._process(STEP);current_drive+=STEP
    nim_states[g.world.nim_state]=true
    if g.sector!=sec:break
    if prev_boost<=0 and g.boost_time>0:boosts+=1
    if not prev_gold and adv.gold_done and g.junction_choice==int(g.world.junction.treasure) and adv.gold_armed:gold_success+=1
    var rem:float=g.boss_remaining()
    check(rem<=old_remaining+0.001,"Boss distance increased")
    old_remaining=rem;boss_km_checks+=1
    if g.world.loop.contains(g.d) and g.world.wagon.basis.y.y<-.93:
     inverted=true
     if not flipped_save:
      var dep=g.d
      g.save_home()
      g.continue_game()
      check(absf(g.d-dep)<0.001 and g.world.wagon.basis.y.y<-.93,"Inversion perdue à la reprise")
      flipped_save=true
     check(g.world.camera.basis.y.y<-.60,"camera")
    max_speed=maxf(max_speed,g.speed)
    if count==240 and sec==2:
     var dist=g.d
     var dur=g.driving
     g.save_home();g.continue_game()
     check(g.phase=="drive" and g.ch==chapter and g.sector==sec and is_equal_approx(g.d,dist) and abs(g.driving-dur)<0.001,"Reload")
    count+=1
    if count%90==0:await process_frame
   if count>=2200:
    print("Blocked ",chapter,sec," ",g.d,g.dash._data);quit(2);return
   if inverted:loops+=1
   if had_special:specials+=1
   check(g.saved_ok,"Save error")
   if sec<7:
    check(g.sector==sec+1 and g.speed>0,"Auto sector without interaction")
    auto_sectors+=1
    await process_frame
   else:
    var timer=g.driving
    film_time+=watch("boss")
    check(g.can_drive() and g.at_finish() and g.beat==0.0 and g.boss_stage==0,"Duel start")
    var duel=0.0
    var weapon=g.bag.weapon
    var prev_coins=g.coins
    touch(g.dash.get_button_center(2),2,true)
    for i in 600:
     if g.beat>3.0-.08*chapter:g.do_jump()
     g._process(STEP);duel+=STEP
     if g.cinematic or g.phase!="drive":break
    touch(g.dash.get_button_center(2),2,false)
    check(g.bag.weapon==weapon and g.coins==prev_coins+60+chapter*10,"Equipment and reward")
    check(g.driving==timer and g.boss_stage==3 and g.cinematic and g.saved_ok,"Boss "+str(chapter))
    film_time+=watch("victory")
    if chapter==9:
     check(g.finale and S.latest()==0,"Completed save offered")
     film_time+=watch("council")
    var total=film_time+duel+current_drive
    totals.append(total)
    print("CH%02d 8/8 conduite=%.2fs combat=%.2fs films=%.2fs total=%.2fs pv=%s"%[chapter+1,current_drive,duel,film_time,total,g.health])
    check(total<=180.0,"Chapter over 3 min: "+str(chapter+1))
    if chapter<9:
     for step in 30:g._process(0.1)
     check(g.ch==chapter and g.paused and g.lock_modal and not g.can_drive(),"Auto advance")
     g.save_home();g.continue_game()
     check(g.ch==chapter and g.phase=="pending" and g.lock_modal,"Lost pending")
     g.next_chapter();g.next_chapter()
    else:
     if g.cinematic:g.finish_cut()
     g.continue_game()
     check(g.ch==0 and g.slot==2 and g.cinematic and g.cut_kind=="intro","Post credits loop")
     g.show_home()
   await process_frame
 print("Loops ",loops," sequences ",specials)
 check(loops==8 and specials==10,"Spectacles")
 check(max_speed>19.0 and max_speed<=75.0/3.6+.0001 and scenes.size()==31,"Speed or cut count")
 check(pads_total==160 and boosts>=140,"Accelerator activations")
 check(gold_success>=30 and landmarks==13 and broken>0,"Branch, landmark or broken track")
 print("ADVENTURE pads=",pads_total," boosts=",boosts," gold=",gold_success," landmarks=",landmarks," broken_track=",broken)
 check(FileAccess.get_file_as_string(S.OLD+"1.json").contains('10000000000'),"Old save mutated")
 check(auto_sectors==70 and gates_single>=20 and brakes_single>=18 and nim_states.size()>=5,"New mechanics")
 print("QA_063 total_errors=",errors," speed=",max_speed," scenes=",scenes.size()," voices=",voiced," range_s=",[totals.min(),totals.max()]," auto_sectors=",auto_sectors," gates_single=",gates_single," brakes_single=",brakes_single," nim_states=",nim_states.keys()," boss_distance_checks=",boss_km_checks)
 for player in g.fixed_sounds.values():player.stop()
 await create_timer(.3).timeout
 g.queue_free()
 await process_frame
 await process_frame
 await create_timer(.2).timeout
 quit(1 if errors else 0)
