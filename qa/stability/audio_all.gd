extends SceneTree
var failures=0
func _initialize():call_deferred("go")
func verify(value:bool,reason:String):
 if not value:
  failures+=1
  push_error(reason)
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():
  quit(2);return
 var g=load("res://game/Main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 await process_frame
 g.show_diagnostic()
 var info=JSON.parse_string(g.crash_summary())
 verify(info.version_now==g.VERSION and info.native_crashes==[],"empty summary")
 g.diag_android_exits={"status":"ok","records":[{"reason":5,"native_trace":{"status":"ok"}},{"reason":16},{"reason":5},{"reason":5}]}
 g.diag_previous={"version":"0.3.4","events":[{"d":1},{"d":2},{"d":3},{"d":4}]}
 info=JSON.parse_string(g.crash_summary())
 verify(info.last_events.size()==3 and info.native_crashes.size()==2 and info.native_crashes.front().native_trace.status=="ok","report missing")
 verify(info.last_events.front().d==2 and info.last_events.back().d==4,"report order")
 print("DIAGNOSTIC test errors ",failures)
 var players=[]
 for i in range(10):
  var player=AudioStreamPlayer.new()
  g.add_child(player)
  player.volume_db=-28
  player.pitch_scale=0.88+float(i%4)*0.065
  player.stream=g._audio_clip("biome_%02d"%(i+1),true)
  verify(player.stream!=null and player.stream.loop and abs(player.stream.get_length()-12)<.02,"Wrong ambience")
  player.play()
  players.append(player)
 for cue in ["pulse","collect","impact"]:verify(not g.fixed_sounds[cue].stream.loop,"Sound FX repeating")
 var start=Time.get_ticks_msec()
 while Time.get_ticks_msec()-start<32500:await process_frame
 for i in players.size():
  var pb=players[i].get_stream_playback()
  print("BIOME ",i+1," loops=",pb.get_loop_count()," time=",pb.get_playback_position())
  verify(pb.get_loop_count()>=2 and pb.is_playing(),"Stopped")
  players[i].stop()
 print("ALL_AUDIO errors=",failures)
 g.queue_free()
 await process_frame
 await process_frame
 quit(failures)
