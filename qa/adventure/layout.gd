extends SceneTree
var g
var errors=0
var checks=0
func verify(ok:bool,where:String):
 checks+=1
 if not ok:
  errors+=1
  push_error(where)
func _initialize():call_deferred("go")
func go():
 if not OS.get_cmdline_user_args().has("--test") or not "saves" in OS.get_user_data_dir():quit(2);return
 g=load("res://game/Main.tscn").instantiate();root.add_child(g);g.set_process(false)
 await process_frame
 g.settings.dialogue=0
 g.start_game(1,{},true)
 verify(not g.voice.playing,"Dialogues should be muted")
 for size in [Vector2i(540,960), Vector2i(1080,2400),Vector2i(720,1640)]:
  root.size=size
  await process_frame
  await process_frame
  var frame=g.stack.get_global_rect()
  print("layout ",size," ",frame," ",g.sub.size," ",g.game_view.size)
  verify(g.game_view.size==frame.size,"Frame size")
  verify(absf(float(g.sub.size.x)/g.sub.size.y-frame.size.x/frame.size.y)<.005,"Aspect mismatch")
  for key in g.Dialogue.SCENES:
   g.cut_data=g.Dialogue.SCENES[key]
   for i in [0,1]:
    g._subtitle(i)
    await process_frame
    var line=g.cut_label.get_global_rect()
    var namebox=g.cut_name.get_global_rect()
    var bar=g.cut_marker.get_parent().get_global_rect()
    verify(frame.encloses(line) and frame.encloses(namebox) and frame.encloses(bar),key+" off-screen")
    verify(namebox.end.y<=line.position.y and line.end.y<=bar.position.y,key+" overlap")
    verify(g.cut_label.get_visible_line_count()==g.cut_label.get_line_count(),key+" clipped")
 g.finish_cut()
 g.show_home()
 for player in g.fixed_sounds.values():player.stop()
 await create_timer(.3).timeout
 g.queue_free()
 await process_frame
 await process_frame
 await create_timer(.2).timeout
 print("Layout ",checks," errors=",errors)
 quit(0 if errors==0 else 1)
