extends SceneTree
var errors=0
var g
func check(ok:bool,msg:String):
 if not ok:
  errors+=1
  push_error(msg)
func _initialize():call_deferred("go")
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():
  quit(2);return
 print("Audio ",AudioServer.get_driver_name()," @ ",AudioServer.get_mix_rate())
 check(AudioServer.get_driver_name()!="Dummy","no mixer")
 g=load("res://game/Main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 await process_frame
 g.start_game(1,{"chapter":0,"sector":1,"distance":216.0,"entry_speed":13.5,"events":range(4),"collected":range(16),"coins":100,"health":89})
 var music=g.ambient.get_stream_playback()
 var wheels=g.wheels.get_stream_playback()
 var start=Time.get_ticks_msec()
 var last=start
 var next=0
 var peak=-200.0
 var frame=0
 var count=0
 var max_d=0.0
 var elapsed=0.0
 while elapsed<56.0:
  await process_frame
  var now=Time.get_ticks_msec()
  elapsed=(now-start)/1000.0
  g._process(minf((now-last)/1000.0,.10))
  last=now
  max_d=maxf(max_d,g.d)
  if frame%30==0:g.sfx(["impact","collect","pulse"][count%3]);count+=1
  if g.mode_foot:g.foot_d=g.d
  frame+=1
  peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(0,0))
  if elapsed>=next:
   print("t=",snappedf(elapsed,.01)," d=",g.d," peak=",peak," ambient=",music.get_loop_count()," wheel=",wheels.get_loop_count()," pos=",g.ambient.get_playback_position()," sfx=",count)
   next+=5
 check(peak>-65.0,"Silent output")
 check(music.get_loop_count()>=3,"Biome loop count")
 check(wheels.get_loop_count()>=30,"Wheels loop count")
 check(g.ambient.playing and g.wheels.playing,"Audio stopped")
 check(max_d>340.0,"d not reached")
 print("AUDIO_DONE seconds=",elapsed," ambient=",music.get_loop_count()," wheels=",wheels.get_loop_count()," peak=",peak," max_d=",max_d," errors=",errors)
 g.show_home()
 await process_frame
 check(not g.ambient.playing and not g.wheels.playing,"Menu did not stop sound")
 g.queue_free()
 await process_frame
 await process_frame
 quit(errors)
