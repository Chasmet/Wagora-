extends SceneTree
# Test isolé sous Godot, jamais exporté dans l’application.
const S=preload("res://game/SaveStore.gd")
const R=preload("res://game/Route.gd")
var g
var cues=[]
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
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():
  push_error("Use an isolated XDG_DATA_HOME under a test/saves directory and -- --test");quit(2);return
 var f=FileAccess.open(S.OLD+"1.json",FileAccess.WRITE)
 f.store_string('{"chapter":9,"schema":1,"boss_hp":0,"saved_at":10000000000}');f.close()
 check(S.latest()==0,"Legacy picked")
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 g.narration_cue.connect(func(c,line):cues.append(c);check(g.Chapters.TITLES[c] in line,"Bad narration"))
 g.continue_game()
 for chapter in 10:
  check(g.ch==chapter and g.sector==0 and g.driving==0,"Start error")
  check(g.phase=="flag" and g.flag.visible and not g.can_drive(),"Flag missing")
  g.flag.set_process(false)
  g.flag._process(2.7);g._process(0.1)
  check(g.d==3 and g.driving==0 and cues.size()==chapter+1,"Flag control")
  g.flag._process(2.6);g.finish_cut();g.finish_cut()
  check(g.can_drive(),"No interactivity")
  await process_frame
  if chapter==0:
   touch(g.dash.get_stick_center()+Vector2(0,-54),0,true)
   for step in 10:g._process(0.1)
   check(g.speed>5,"Accelerate")
   press(0);check(g.jump_timer>0.8,"Jump")
   touch(g.dash.get_button_center(1),1,true)
   g._process(0.1)
   check(g.dash.braking and g.dash.stick.y<0,"Multi-touch")
   touch(g.dash.get_button_center(1),1,false)
   touch(g.dash.get_stick_center(),0,false)
   touch(Vector2(50,90),0,true);touch(Vector2(50,90),0,false)
   var t=g.driving
   g._process(1)
   check(g.paused and not g.dash.braking and g.dash.stick==Vector2.ZERO and t==g.driving,"Pause")
   g.close_modal()
  for sec in 8:
   check(g.sector==sec and g.ch==chapter and g.phase=="drive","Wrong sector")
   pads_total+=g.world.adventure.pads.size()
   check(g.world.adventure.pads.size()==2,"Missing accelerator")
   if is_instance_valid(g.world.adventure.landmark):landmarks+=1
   broken+=g.world.rail_gaps.size()
   var inverted=false
   var count=0
   var old_remaining:float=g.boss_remaining()
   var had_special=false
   while g.sector==sec and not g.at_finish() and count<2200:
    g.dash.stick=Vector2.RIGHT if sec%2==1 and g.d>g.world.branch_start-27 and g.d<g.world.branch_start else Vector2.ZERO
    if sec%2==1 and g.junction_choice==-1 and g.world.adventure.gold_d-g.d<6 and not g.world.adventure.gold_done:g.do_jump()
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
    g._process(0.1)
    nim_states[g.world.nim_state]=true
    if g.sector!=sec:break
    if prev_boost<=0 and g.boost_time>0:boosts+=1
    if not prev_gold and adv.gold_done and g.junction_choice==-1 and adv.gold_armed:gold_success+=1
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
    if count==170 and sec==2:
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
    check(g.driving>=300,"Short chapter")
    var timer=g.driving
    for i in 200:
     g.dash.braking=false
     if g.beat>0.8 and not g.beat_ok:
      match R.BOSS_MOVES[chapter][g.boss_stage]:
       "attack":g.attack()
       "jump":g.do_jump()
       "interact":g.interact()
     if R.BOSS_MOVES[chapter][g.boss_stage]=="brake" and g.beat>0.8 and not g.beat_ok:press(1)
     g._process(0.1)
     if g.phase!="drive":break
    check(g.driving==timer and g.boss_stage==3 and g.cinematic and g.saved_ok,"Boss "+str(chapter))
    print("CH%02d 8/8 %.1fs  phase=%s hp=%s"%( [chapter+1,timer,g.phase,g.health] ))
    g.finish_cut()
    if chapter<9:
     for step in 30:g._process(0.1)
     check(g.ch==chapter and g.paused and g.lock_modal and not g.can_drive(),"Auto advance")
     g.save_home();g.continue_game()
     check(g.ch==chapter and g.phase=="pending" and g.lock_modal,"Lost pending")
     g.next_chapter();g.next_chapter()
    else:
     check(g.finale and S.latest()==0,"Completed save offered")
     g.finish_cut();g.continue_game()
     check(g.ch==0 and g.slot==2 and g.phase=="flag","Post credits loop")
     g.show_home()
   await process_frame
 print("Loops ",loops," sequences ",specials)
 check(loops==30 and specials>=30,"Spectacles")
 check(max_speed>19.0 and max_speed<=75.0/3.6+.0001 and cues.size()==10,"Speed or titles")
 check(pads_total==160 and boosts>=140,"Accelerator activations")
 check(gold_success>=30 and landmarks>=70 and broken>0,"Branch, landmark or broken track")
 print("ADVENTURE pads=",pads_total," boosts=",boosts," gold=",gold_success," landmarks=",landmarks," broken_track=",broken)
 check(FileAccess.get_file_as_string(S.OLD+"1.json").contains('10000000000'),"Old save mutated")
 check(auto_sectors==70 and gates_single>100 and brakes_single>40 and nim_states.size()>=5,"New mechanics")
 print("QA_030 total_errors=",errors," speed=",max_speed," cues=",cues," auto_sectors=",auto_sectors," gates_single=",gates_single," brakes_single=",brakes_single," nim_states=",nim_states.keys()," boss_distance_checks=",boss_km_checks)
 g.queue_free()
 await process_frame
 await process_frame
 quit(1 if errors else 0)
