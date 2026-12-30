extends Control
const WorldScript=preload("res://game/World.gd")
const Chapters=preload("res://game/Chapters.gd")
const Saves=preload("res://game/SaveStore.gd")
const VERSION="0.7.0"
const PLAY_STORE=true
var tv_mode=false
var home_logo:TextureRect
var home_panel:PanelContainer
var wide_mode=false
const Junction=preload("res://game/Junction.gd")
var route_seed=0
var legacy_junction=false
var junction_notified=false
const GAME_FRACTION=0.72
const Adventure=preload("res://game/Adventure.gd")
const UPGRADE_COSTS=[45,85,130]
const UPGRADE_LABELS={"hull":"Blindage","boost":"Accélérateur","nim":"Énergie de Nim"}
var play_fraction=GAME_FRACTION
var upgrades={"hull":0,"boost":0,"nim":0}
var boost_time=0.0
const RELEASE_API="https://api.github.com/repos/Chasmet/Wagora-/releases/latest"
const LOGO=preload("res://assets/ui/assets/WAGORA-Logo.png")
const ART=preload("res://assets/ui/assets/WAGORA-Illustration-Accueil.png")
const GOLD=Color("#d4ae77")
const INK=Color("#0b262d")
const CREAM=Color("#f8e6c6")
const MUTED=Color("#a8c8c8")
var stack:Control
var home:Control
var game_view:SubViewportContainer
var sub:SubViewport
var render_image:TextureRect
const Route=preload("res://game/Route.gd")
const Story=preload("res://game/Story.gd")
const Cockpit=preload("res://game/Cockpit.gd")
const Film=preload("res://game/Film.gd")
const Dialogue=preload("res://game/Dialogue.gd")
var film=Film.new()
var cut_kind=""
var cut_data:Dictionary={}
var cut_line=-1
var cut_title:Label
var cut_name:Label
var cut_marker:ColorRect
var cut_background=false
var cut_fade:ColorRect
var cut_sound=false
var boss_intro_seen=false
var victory_seen=false
signal narration_cue(chapter_index:int,line:String)
var dash
var voice:AudioStreamPlayer
var overlay:ColorRect
var modal:VBoxContainer
var world
var phase="drive"
var sector=0
var driving=0.0
var boss_stage=0
var beat=0.0
var beat_ok=false
var toast=""
var toast_left=0.0
var fork_paid=false
var alert_panel:PanelContainer
var alert_line:Label
var alert_left=0.0
var next_save=7.0
var lock_modal=false
var saved_ok=true
var loop_started=false
var sequence
var update_status:Label
var update_button:Button
var home_update:Button
var ambient_ch=-1
var update_req:HTTPRequest
var latest_url=""
var update_check_busy=false
var settings={"stability_rev":0,"graphics":0,"fps":60,"adaptive":true,"effects":false,"assist":true,"vibrate":true,"score":65,"music":70,"sfx":90,"dialogue":95,"auto_update":true,"lang":0,"dynamic_camera":true}
var running=false
var paused=false
var mode_foot=false
var cinematic=false
var cut_time=0.0
var finale=false
var cut_label:Label
var cut_panel:Control
var cut_skip:Button
var ch=0
var slot=1
var d=3.0
var speed=0.0
var health=100.0
var energy=100.0
var coins=0
var junction_choice=0
var stick_direction=0
const SWITCH_NOTICE=32.0
const SWITCH_STOP=3.0
var foot_d=3.0
var foot_side=2.0
var jump_timer=0.0
var jump_value=0.0
var pulse=0.0
var render_check_time=0.0
const MOBILE_WIDTH=[1080.,864.,640.,416.]
const MOBILE_PIXELS=[1800000.,1100000.,640000.,400000.]
var mobile_tier=0
var requested_tier=-1
var was_adaptive=false
var good_windows=0
var slow_windows=0
var measured_frames=0
var skip_warmup=0.0
var cruise_active=true
var sector_lengths:Array[float]=[]
var chapter_length=0.0
var distance_to_boss=0.0
var nim_cooldown=0.0
var nim_actions=0
var brake_latch=false
var quality_scale=1.0
var fps_low_time=0.0
var council:Node3D
var council_cam:Camera3D
var qa_mode=false
var safe_mobile=false
var render_resize_pending=false
var ambient:AudioStreamPlayer
var wheels:AudioStreamPlayer
var fixed_sounds:Dictionary={}
var sound_last:Dictionary={}
var update_clock=0.0
const DIAG_PATH="user://wagora-stability-"
var diag_clock=0.0
var diag_sequence=0
var diag_run=0.0
var diag_events:Array[Dictionary]=[]
var diag_previous:Dictionary={}
var diag_android_exits:Dictionary={}
# Read Android's own exit records only when the user opens diagnostics.
# No permission, networking or access to other packages is needed.
func _android_exit_info()->Dictionary:
 if not OS.has_feature("android"):return {"status":"not_android"}
 if not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"):return {"status":"bridge_unavailable"}
 var bridge=Engine.get_singleton("JavaClassWrapper")
 var sdk=bridge.wrap("android.os.Build$VERSION")
 if sdk==null or int(sdk.SDK_INT)<30:return {"status":"requires_api_30"}
 var runtime=Engine.get_singleton("AndroidRuntime")
 var context=runtime.getApplicationContext()
 if context==null:return {"status":"context_unavailable"}
 var manager=context.getSystemService("activity")
 if manager==null or bridge.get_exception()!=null:return {"status":"service_unavailable"}
 var records=manager.getHistoricalProcessExitReasons("com.sync30.wagora",0,8)
 if records==null or bridge.get_exception()!=null:return {"status":"exit_query_failed"}
 var out:Array[Dictionary]=[]
 # Avoid Java List.get colliding with Godot Object.get.
 var list=records if records is Array else records.toArray()
 if not list is Array or bridge.get_exception()!=null:return {"status":"exit_list_unavailable"}
 var trace_count=0
 for i in range(mini(list.size(),8)):
  var record=list[i]
  if record==null:continue
  var reason:int=int(record.getReason())
  var names={0:"unknown",1:"exit_self",2:"signaled",3:"low_memory",4:"crash_java",5:"crash_native",6:"anr",7:"initialization_failure",8:"permission_change",9:"excessive_resource_usage",10:"user_requested",11:"user_stopped",12:"dependency_died",13:"other",14:"freezer",15:"package_state_change",16:"package_updated"}
  out.append({"reason":reason,"type":names.get(reason,"other"),"signal_or_status":int(record.getStatus()),"timestamp_ms":int(record.getTimestamp()),"pss_kb":int(record.getPss()),"rss_kb":int(record.getRss())})
  if reason==5 and int(sdk.SDK_INT)>=33 and trace_count<2:
   out[-1]["native_trace"]=preload("res://game/NativeTrace.gd").read_record(record,bridge)
   trace_count+=1
 return {"status":"ok","records":out}

func _diag_begin()->void:
 diag_run=Time.get_unix_time_from_system()
 for i in 2:
  var path=DIAG_PATH+str(i)+".json"
  if not FileAccess.file_exists(path):continue
  var data=JSON.parse_string(FileAccess.get_file_as_string(path))
  if data is Dictionary and float(data.get("run",0))>=float(diag_previous.get("run",0)):
   if float(data.get("run",0))>float(diag_previous.get("run",0)) or int(data.get("seq",0))>int(diag_previous.get("seq",0)):diag_previous=data
 _diag("launch")
func _diag(event:String,write:bool=true)->void:
 if not safe_mobile:return
 diag_events.append({"event":event,"ms":Time.get_ticks_msec(),"ch":ch+1,"sector":sector+1,"d":snappedf(d,.01),"coins":coins,"phase":phase,"paused":paused})
 if diag_events.size()>32:diag_events.pop_front()
 if not write:return
 diag_sequence+=1
 var data={"render_size":str(sub.size),"quality_step":mobile_tier,"version":VERSION,"run":diag_run,"seq":diag_sequence,"renderer":RenderingServer.get_current_rendering_method(),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"static_mb":snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,.1),"video_mb":snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,.1),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"fps":Engine.get_frames_per_second(),"events":diag_events}
 var f=FileAccess.open(DIAG_PATH+str(diag_sequence%2)+".json",FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(data));f.flush();f.close()
func diagnostic_text()->String:
 return JSON.stringify({"version_now":VERSION,"previous":diag_previous,"current":diag_events,"android_exit_history":diag_android_exits,"renderer_now":RenderingServer.get_current_rendering_method()}, "  ")
func crash_summary()->String:
 var events=diag_previous.get("events",[])
 var report={"version_now":VERSION,"previous_version":diag_previous.get("version",""),"last_events":events.slice(-3),"android_status":diag_android_exits.get("status",""),"native_crashes":[]}
 for record in diag_android_exits.get("records",[]):
  if record.reason==5:
   report.native_crashes.append(record)
   if report.native_crashes.size()==2:break
 return JSON.stringify(report)
func show_diagnostic()->void:
 diag_android_exits=_android_exit_info()
 var m=open_modal("Diagnostic stabilité")
 m.add_child(label("Journal local du jeu et des derniers arrêts Android. Aucun envoi automatique.",15))
 var field=TextEdit.new();field.text=diagnostic_text();field.editable=false;field.custom_minimum_size.y=280;field.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;m.add_child(field)
 m.add_child(button("Copier le rapport de plantage",func():DisplayServer.clipboard_set(crash_summary()),54,true))
 m.add_child(button("Copier le diagnostic complet",func():DisplayServer.clipboard_set(diagnostic_text()),49))
 m.add_child(button("Réglages",show_settings))

func _ready()->void:
 qa_mode=OS.get_cmdline_user_args().has("--test")
 tv_mode=OS.get_cmdline_user_args().has("--test-tv")
 if OS.has_feature("android"):
  if Engine.has_singleton("JavaClassWrapper") and Engine.has_singleton("AndroidRuntime"):
   var activity=Engine.get_singleton("AndroidRuntime").getActivity()
   if activity!=null:tv_mode=bool(activity.getPackageManager().hasSystemFeature("android.software.leanback"))
  DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE if tv_mode else DisplayServer.SCREEN_SENSOR)
 safe_mobile=OS.has_feature("android") or OS.get_cmdline_user_args().has("--android-safe-test")
 get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
 get_tree().quit_on_go_back=false
 load_settings()
 theme=make_theme()
 stack=Control.new();add_child(stack);stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 make_home()
 make_game()
 apply_settings()
 make_overlay()
 make_cinematic_ui()
 setup_audio()
 make_controls()
 voice=AudioStreamPlayer.new();add_child(voice)
 show_home()
 if safe_mobile:_diag_begin()
 update_req=HTTPRequest.new();add_child(update_req);update_req.timeout=12.0
 update_req.request_completed.connect(_update_result)
 if not PLAY_STORE and settings.auto_update and not qa_mode:call_deferred("check_update")
# Use only the stream's built-in loop. No PCM endpoints or finished/replay callbacks.
func _audio_clip(cue:String,repeating:bool)->AudioStreamOggVorbis:
 var path="res://game/audio/"+cue+".ogg"
 var stream:AudioStreamOggVorbis
 if FileAccess.file_exists(path+".import"):
  stream=load(path) as AudioStreamOggVorbis
 else:
  stream=AudioStreamOggVorbis.load_from_file(path)
 if stream!=null and stream.loop!=repeating:stream.loop=repeating
 return stream
func setup_audio()->void:
 ambient=AudioStreamPlayer.new();add_child(ambient)
 wheels=AudioStreamPlayer.new();wheels.stream=_audio_clip("wheels",true);add_child(wheels)
 for cue in ["pulse","collect","impact"]:
  var player=AudioStreamPlayer.new()
  player.stream=_audio_clip(cue,false)
  player.max_polyphony=3 if cue=="collect" else 1
  add_child(player);fixed_sounds[cue]=player
func sfx(name:String,trim_db:float=0.0)->void:
 if not fixed_sounds.has(name) or fixed_sounds[name].stream==null:return
 var player:AudioStreamPlayer=fixed_sounds[name]
 var now=Time.get_ticks_msec()
 if now-int(sound_last.get(name,-1000))<80:return
 sound_last[name]=now
 _diag("audio:"+name,false)
 player.volume_db=linear_to_db(maxf(0.001,float(settings.sfx)/100))+trim_db;player.play()
func make_theme()->Theme:
 var t=Theme.new();t.set_default_font_size(15)
 t.set_color("font_color","Label",CREAM)
 for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:t.set_color(state,"Button",CREAM)
 t.set_color("font_disabled_color","Button",Color("#789092"))
 for state in ["normal","hover","pressed","disabled","focus"]:
  var s=StyleBoxFlat.new();s.bg_color=Color("#24494e") if state=="normal" else Color("#385f60") if state in ["hover","focus"] else Color("#143234")
  s.border_color=GOLD if state!="disabled" else Color("#5d665e");s.set_border_width_all(1);s.set_corner_radius_all(9);s.content_margin_left=8;s.content_margin_right=8;s.content_margin_top=7;s.content_margin_bottom=7
  if state=="focus":
   s.bg_color=Color(0,0,0,0);s.border_color=Color("#fff0b0");s.set_border_width_all(3);s.draw_center=false
  t.set_stylebox(state,"Button",s)
 t.set_color("font_color","CheckButton",CREAM);t.set_color("font_color","CheckBox",CREAM)
 return t
func label(text:String,sz:int=15,color:Color=CREAM,align:int=HORIZONTAL_ALIGNMENT_LEFT)->Label:
 var l=Label.new();l.text=text;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",color);l.horizontal_alignment=align;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func style(fill:Color=INK,border:Color=GOLD,radius:int=12)->StyleBoxFlat:
 var s=StyleBoxFlat.new();s.bg_color=fill;s.border_color=border;s.set_border_width_all(1);s.set_corner_radius_all(radius)
 s.content_margin_left=12;s.content_margin_right=12;s.content_margin_top=10;s.content_margin_bottom=10
 return s
func button(text:String,action:Callable=Callable(),height:int=48,primary:bool=false)->Button:
 var b=Button.new();b.text=text;b.custom_minimum_size=Vector2(0,height);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.focus_mode=Control.FOCUS_ALL
 if primary:
  b.add_theme_stylebox_override("normal",style(Color("#d8b27b"),GOLD,10));b.add_theme_stylebox_override("pressed",style(Color("#bf8b50"),GOLD,10))
  b.add_theme_color_override("font_color",INK);b.add_theme_color_override("font_pressed_color",INK)
  b.add_theme_font_size_override("font_size",19)
 if action.is_valid():b.pressed.connect(action)
 return b
func vbox(parent:Node,spacing:int=8)->VBoxContainer:
 var b=VBoxContainer.new();b.add_theme_constant_override("separation",spacing);parent.add_child(b);return b
func hbox(parent:Node,spacing:int=8)->HBoxContainer:
 var b=HBoxContainer.new();b.add_theme_constant_override("separation",spacing);parent.add_child(b);return b
func full_texture(parent:Control,tex:Texture2D)->TextureRect:
 var n=TextureRect.new();n.texture=tex;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(n);n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);return n
func make_home()->void:
 home=Control.new();stack.add_child(home);home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 full_texture(home,ART)
 var logo=TextureRect.new();home_logo=logo;logo.texture=LOGO;logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;home.add_child(logo)
 logo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);logo.offset_left=10;logo.offset_right=-10;logo.offset_top=0;logo.offset_bottom=286
 var panel=PanelContainer.new();home_panel=panel;home.add_child(panel);panel.anchor_left=0.05;panel.anchor_right=0.95;panel.anchor_top=0.684;panel.anchor_bottom=0.96
 panel.add_theme_stylebox_override("panel",style(Color("#0c2930"),GOLD,18))
 var col=vbox(panel,9)
 col.add_child(label("MENU PRINCIPAL",13,GOLD,HORIZONTAL_ALIGNMENT_CENTER))
 var cbtn=button("CONTINUER",continue_game,62,true);cbtn.name="Continue";col.add_child(cbtn)
 var row=hbox(col);row.add_child(button("Nouvelle partie",func():slots(true)));row.add_child(button("Sauvegardes",func():slots(false)))
 row=hbox(col);row.add_child(button("Boutique",show_shop,49));row.add_child(button("Réglages",show_settings,49))
 col.add_child(label("SYNC 30 NUMÉRIQUE • APERÇU "+VERSION,11,MUTED,HORIZONTAL_ALIGNMENT_CENTER))
 home_update=button("Nouvelle version disponible",download_update,42,true);home.add_child(home_update)
 home_update.anchor_left=.09;home_update.anchor_right=.91;home_update.anchor_top=.625;home_update.anchor_bottom=.625
 home_update.hide()
 stack.resized.connect(_layout_home)
 _layout_home()
func make_game()->void:
 game_view=SubViewportContainer.new();stack.add_child(game_view);game_view.anchor_right=1;game_view.anchor_bottom=GAME_FRACTION;game_view.stretch=false;game_view.mouse_filter=Control.MOUSE_FILTER_IGNORE
 sub=SubViewport.new();sub.name="Monde3D";sub.size=Vector2i(480,530) if safe_mobile else Vector2i(810,850);sub.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE;sub.own_world_3d=true;game_view.add_child(sub)
 game_view.remove_child(sub);add_child(sub)
 # The scaled texture is presented independently of the logical HUD resolution.
 render_image=TextureRect.new();render_image.texture=sub.get_texture();render_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 render_image.stretch_mode=TextureRect.STRETCH_SCALE;render_image.mouse_filter=Control.MOUSE_FILTER_IGNORE
 game_view.add_child(render_image);render_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 game_view.resized.connect(_resize_3d)
 stack.resized.connect(_layout_game)
 dash=Cockpit.new();dash.low_overhead=safe_mobile;stack.add_child(dash)
 dash.anchor_top=GAME_FRACTION;dash.anchor_right=1;dash.anchor_bottom=1
 dash.track_requested.connect(choose_track)
 dash.context_requested.connect(_context_action)
 dash.exit_requested.connect(toggle_foot)
 dash.jump_requested.connect(do_jump);dash.attack_requested.connect(attack);dash.interact_requested.connect(interact);dash.brake_requested.connect(brake_tap)
 alert_panel=PanelContainer.new();stack.add_child(alert_panel)
 alert_panel.anchor_left=0.07;alert_panel.anchor_right=0.93;alert_panel.anchor_top=0.048;alert_panel.anchor_bottom=0.048
 alert_panel.add_theme_stylebox_override("panel",style(Color("#0b222bea"),GOLD,16))
 alert_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 alert_line=label("",18,CREAM,HORIZONTAL_ALIGNMENT_CENTER);alert_line.mouse_filter=Control.MOUSE_FILTER_IGNORE;alert_panel.add_child(alert_line);alert_panel.hide()
func render_target_for(logical:Vector2,physical_width:float)->Vector2i:
 var ratio:float=maxf(1.0,physical_width/maxf(1.0,get_viewport().get_visible_rect().size.x))
 var desired:Vector2=logical*ratio*quality_scale
 var cap:float=1440.0
 var pixels:float=2400000.0
 if safe_mobile:
  var tier=mobile_tier if settings.adaptive else clampi(int(settings.graphics),0,3)
  cap=MOBILE_WIDTH[tier]
  pixels=MOBILE_PIXELS[tier]
  desired=logical*minf(ratio,physical_width/maxf(1.0,logical.x))
 var factor:float=minf(1.0,minf(cap/maxf(1.0,desired.x),sqrt(pixels/maxf(1.0,desired.x*desired.y))))
 # Preserve aspect ratio; no independent axis minimum or supersampling on mobile.
 return Vector2i((desired*factor).max(Vector2(2,2)))
func _resize_3d()->void:
 if not is_instance_valid(sub) or not is_instance_valid(game_view):return
 if render_resize_pending:return
 render_resize_pending=true
 call_deferred("_commit_render_size")
func _commit_render_size()->void:
 render_resize_pending=false
 if not is_instance_valid(sub) or not is_instance_valid(game_view):return
 if game_view.size.x<10 or game_view.size.y<10:return
 var logical=game_view.size
 if safe_mobile and not cinematic and phase=="drive":logical=Vector2(game_view.size.x,maxf(2.0,stack.size.y*play_fraction))
 var target=render_target_for(logical,float(get_window().size.x))
 if sub.size!=target:sub.size=target
func _layout_home()->void:
 if not is_instance_valid(home_panel) or stack.size.x<10:return
 var wide=stack.size.x>stack.size.y*1.1
 if wide:
  home_logo.anchor_left=.03;home_logo.anchor_right=.53;home_logo.anchor_top=.06;home_logo.anchor_bottom=.49
  home_logo.offset_left=0;home_logo.offset_right=0;home_logo.offset_top=0;home_logo.offset_bottom=0
  home_panel.anchor_left=.55;home_panel.anchor_right=.95;home_panel.anchor_top=.20;home_panel.anchor_bottom=.80
 else:
  home_logo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);home_logo.offset_left=10;home_logo.offset_right=-10;home_logo.offset_top=0;home_logo.offset_bottom=286
  home_panel.anchor_left=.05;home_panel.anchor_right=.95;home_panel.anchor_top=.684;home_panel.anchor_bottom=.96

func _focus_first(container:Node)->void:
 if not is_instance_valid(container) or not container.is_inside_tree():return
 for btn in container.find_children("*","Control",true,false):
  if btn.is_visible_in_tree() and btn.focus_mode==Control.FOCUS_ALL and (not btn is BaseButton or not btn.disabled):
   btn.grab_focus();return

func _layout_game()->void:
 if not is_instance_valid(game_view) or not is_instance_valid(dash) or stack.size.x<10:return
 # Tall smartphone screens retain 72% of the height for the scene.
 # The compact controls need slightly more space on shorter displays.
 wide_mode=stack.size.x>stack.size.y*1.1
 play_fraction=.78 if wide_mode else (GAME_FRACTION if stack.size.y/stack.size.x>=2.0 else .68)
 dash.anchor_top=play_fraction
 if not cinematic and phase=="drive":game_view.anchor_bottom=play_fraction
 _resize_3d()
func make_overlay()->void:
 overlay=ColorRect.new();stack.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay.color=Color(0.015,0.07,0.09,0.86);overlay.hide()
func open_modal(title:String)->VBoxContainer:
 for child in overlay.get_children():overlay.remove_child(child);child.queue_free()
 overlay.show();paused=true;lock_modal=false;dash.set_input_enabled(false)
 drag_id=-99
 if running and safe_mobile:sub.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if running:_diag("pause:"+title)
 if running and is_instance_valid(world):world.process_mode=Node.PROCESS_MODE_DISABLED
 var panel=PanelContainer.new();overlay.add_child(panel);panel.anchor_left=0.055;panel.anchor_right=0.945;panel.anchor_top=0.09;panel.anchor_bottom=0.91;panel.add_theme_stylebox_override("panel",style(INK,GOLD,18))
 if wide_mode:panel.anchor_left=.24;panel.anchor_right=.76;panel.anchor_top=.07;panel.anchor_bottom=.93
 var body=vbox(panel,8)
 var head=hbox(body);var t=label(title,23);t.size_flags_horizontal=Control.SIZE_EXPAND_FILL;head.add_child(t);var b=button("×",close_modal,45);b.custom_minimum_size.x=48;b.size_flags_horizontal=Control.SIZE_SHRINK_END;head.add_child(b);b.name="Close"
 var scroll=ScrollContainer.new();body.add_child(scroll);scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.follow_focus=true
 modal=VBoxContainer.new();modal.size_flags_horizontal=Control.SIZE_EXPAND_FILL;modal.add_theme_constant_override("separation",9);scroll.add_child(modal)
 call_deferred("_focus_first",modal)
 return modal
func close_modal()->void:
 if lock_modal:return
 if running and is_instance_valid(world):world.process_mode=Node.PROCESS_MODE_INHERIT
 overlay.hide();paused=false;dash.set_input_enabled(can_drive())
 if not running:call_deferred("_focus_first",home)
 elif get_viewport().gui_get_focus_owner()!=null:get_viewport().gui_release_focus()
 if running:sub.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE;_diag("resume")
func _dispose_world()->void:
 film.stop()
 # No queued old world while another 1500-node world is constructed.
 if is_instance_valid(world):
  var old:Node=world
  world=null;sequence=null
  old.process_mode=Node.PROCESS_MODE_DISABLED
  old.get_parent().remove_child(old)
  old.free()
func _dispose_council()->void:
 if is_instance_valid(council):
  var old:Node=council
  council=null;council_cam=null
  old.get_parent().remove_child(old)
  old.free()
func show_home()->void:
 for player in tracks:player.stop()
 score_ch=-1;drag_id=-99
 cut_kind="";cut_background=false
 running=false;paused=false;cinematic=false;finale=false;lock_modal=false;dash.set_input_enabled(false);voice.stop();alert_panel.hide()
 if is_instance_valid(ambient):ambient.stop()
 if is_instance_valid(wheels):wheels.stop()
 home.show();game_view.hide();dash.hide();overlay.hide();sub.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if cut_panel:cut_panel.hide()
 var cbtn=home.find_child("Continue",true,false) as Button
 var s=Saves.latest()
 cbtn.text="JOUER  ·  CHAPITRE 01"
 if s>0:
  var data=Saves.load_slot(s)
  cbtn.text=("BILAN   ·   CHAPITRE %02d" % (data.chapter+1)) if data.phase=="pending" else "CONTINUER   ·   CH. %02d   /   ÉTAPE %d" % [data.chapter+1,data.sector+1]
 _dispose_world()
 _dispose_council()
 call_deferred("_focus_first",home)

func continue_game()->void:
 var s=Saves.latest()
 if s>0:
  start_game(s,Saves.load_slot(s))
  return
 for i in range(1,11):
  if Saves.load_slot(i).is_empty():
   start_game(i,{},true)
   return
 slots(true)

func slots(new_game:bool)->void:
 var m=open_modal("Nouvelle partie" if new_game else "Sauvegardes")
 if Saves.count_old()>0:m.add_child(label("Anciennes parties conservées à part. La nouvelle campagne commence au chapitre 1.",16,GOLD))
 for i in range(1,11):
  var data=Saves.load_slot(i)
  var text="Libre"
  if not data.is_empty():
   text="Chapitre %02d  ·  Étape %d/8"%[data.chapter+1,data.sector+1]
   if data.phase=="complete":text="Histoire terminée   ·   Revoir la fin"
   elif data.phase=="pending":text="Bilan du chapitre %02d"%(data.chapter+1)
  var b=button("%02d     %s"%[i,text],_select.bind(i,new_game))
  b.disabled=not new_game and data.is_empty();m.add_child(b)
func _select(i:int,new_game:bool)->void:
 var data=Saves.load_slot(i)
 if not new_game:
  if not data.is_empty():start_game(i,data)
 elif data.is_empty():start_game(i,{},true)
 else:
  var m=open_modal("Recommencer ?")
  m.add_child(label("Cette action remplacera la partie %02d. Les autres emplacements resteront intacts."%i,18))
  m.add_child(button("Annuler",slots.bind(true),54,true))
  m.add_child(button("Remplacer et repartir au chapitre 1",start_game.bind(i,{},true)))
func load_settings()->void:
 var cf=ConfigFile.new()
 if cf.load("user://wagora-settings.cfg")==OK:
  for k in settings:settings[k]=cf.get_value("settings",k,settings[k])
 if safe_mobile and int(settings.stability_rev)<1:
  settings.graphics=2;settings.fps=30;settings.stability_rev=1
  store_settings()
 if safe_mobile and int(settings.stability_rev)<2:
  settings.vibrate=false;settings.stability_rev=2;store_settings()
func store_settings()->void:
 var cf=ConfigFile.new()
 for k in settings:cf.set_value("settings",k,settings[k])
 cf.save("user://wagora-settings.cfg")
# Les fenêtres ne comptent que les images roulées. Demander davantage
# de marge pour remonter évite un va-et-vient coûteux du SubViewport.
func adjust_mobile(fps:float)->void:
 if not safe_mobile or not settings.adaptive:return
 slow_windows=slow_windows+1 if fps<25.0 else 0
 good_windows=good_windows+1 if fps>=29.0 else 0
 var before=mobile_tier
 if slow_windows>=2:
  mobile_tier=mini(3,mobile_tier+1)
  slow_windows=0
 elif good_windows>=4:
  mobile_tier=maxi(requested_tier,mobile_tier-1)
  good_windows=0
 if before!=mobile_tier:_resize_3d()

func apply_settings()->void:
 var tier=clampi(int(settings.graphics),0,3)
 if safe_mobile and (requested_tier!=tier or was_adaptive!=bool(settings.adaptive)):
  requested_tier=tier;mobile_tier=tier;was_adaptive=bool(settings.adaptive)
  good_windows=0;slow_windows=0;measured_frames=0;render_check_time=0.0
 Engine.max_fps=mini(30,int(settings.fps)) if safe_mobile else int(settings.fps)
 if sub:
  quality_scale=1.0 if safe_mobile else [1.35,1.15,1.0,0.85][clampi(int(settings.graphics),0,3)]
  sub.scaling_3d_scale=1.0
  # The Android hotfix avoids multisampled render targets entirely.
  sub.msaa_3d=Viewport.MSAA_DISABLED if safe_mobile else Viewport.MSAA_4X if int(settings.graphics)<2 else Viewport.MSAA_2X if int(settings.graphics)==2 else Viewport.MSAA_DISABLED
  if RenderingServer.get_current_rendering_method()!="gl_compatibility":sub.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if safe_mobile else Viewport.SCREEN_SPACE_AA_FXAA if int(settings.graphics)<2 else Viewport.SCREEN_SPACE_AA_DISABLED
  _resize_3d()
 if is_instance_valid(world):
  world.set_graphics(int(settings.graphics));world.dynamic_camera=bool(settings.dynamic_camera)
 if is_instance_valid(sequence) and settings.effects:sequence.hide()
 store_settings()
func show_settings()->void:
 var m=open_modal("Réglages")
 m.add_child(label("GRAPHISMES",13,GOLD))
 var row=hbox(m);var l=label("Qualité graphique");l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(l)
 var q=OptionButton.new()
 for n in (["Ultra HD","Élevée","Équilibrée","Performance"] if safe_mobile else ["Ultra","Élevée","Équilibrée","Performance"]):q.add_item(n)
 q.selected=int(settings.graphics);row.add_child(q);q.item_selected.connect(func(id):settings.graphics=id;apply_settings())
 if safe_mobile:m.add_child(label("La netteté change immédiatement. Les textures changent au prochain circuit.",12,MUTED))
 row=hbox(m);l=label("Images par seconde");l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(l)
 var fps=OptionButton.new();fps.add_item("30 FPS",30);
 if not safe_mobile:fps.add_item("60 FPS",60)
 fps.selected=0 if safe_mobile or int(settings.fps)==30 else 1;row.add_child(fps)
 fps.item_selected.connect(func(i):settings.fps=fps.get_item_id(i);apply_settings())
 for pair in [["Résolution adaptative","adaptive"],["Effets réduits","effects"],["Conduite assistée","assist"],["Caméra dynamique","dynamic_camera"],["Vibrations","vibrate"]]:
  var cb=CheckButton.new();cb.text=pair[0];cb.button_pressed=bool(settings[pair[1]]);m.add_child(cb);cb.toggled.connect(func(on):
   settings[pair[1]]=on
   if pair[1]=="adaptive":apply_settings()
   if pair[1]=="dynamic_camera" and is_instance_valid(world):world.dynamic_camera=on
   store_settings())
 m.add_child(label("AUDIO",13,GOLD))
 for pair in [["Musique","score"],["Ambiance","music"],["Effets sonores","sfx"],["Dialogues","dialogue"]]:
  row=hbox(m);l=label(pair[0]);l.custom_minimum_size.x=145;row.add_child(l);var sl=HSlider.new();sl.max_value=100;sl.value=float(settings[pair[1]]);sl.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(sl);sl.value_changed.connect(func(v):settings[pair[1]]=v;store_settings())
 if safe_mobile:m.add_child(button("Diagnostic stabilité",show_diagnostic,49))
 m.add_child(label("MISES À JOUR",13,GOLD));m.add_child(label("Version actuelle : "+VERSION,14))
 if PLAY_STORE:
  m.add_child(label("Les mises à jour sont gérées exclusivement par Google Play.",14,MUTED))
  m.add_child(label("Manette : A sauter, B freiner, X attaquer, Y agir, Start pause. Télécommande : gauche/droite choisir, haut saut, bas frein, OK action.",13,MUTED))
  return
 var au=CheckButton.new();au.text="Vérification automatique";au.button_pressed=bool(settings.auto_update);m.add_child(au);au.toggled.connect(func(on):settings.auto_update=on;store_settings())
 update_status=label("Canal GitHub Releases · "+("Vérification en cours…" if update_check_busy else "Vérifiez les mises à jour."),13,MUTED);m.add_child(update_status);m.add_child(button("Vérifier les mises à jour",check_update,49))
 update_button=button("Télécharger la mise à jour",download_update,49);update_button.visible=not latest_url.is_empty();m.add_child(update_button)
 m.add_child(label("L'installation Android reste soumise à votre confirmation. Aucun jeton requis.",11,MUTED))
func download_update()->void:
 if PLAY_STORE:return
 if latest_url.begins_with("https://github.com/Chasmet/Wagora-/releases/download/"):OS.shell_open(latest_url)
func newer(a:String,b:String)->bool:
 var x=a.trim_prefix("v").split(".");var y=b.trim_prefix("v").split(".")
 for i in range(3):
  var xi=int(x[i]) if i<x.size() else 0;var yi=int(y[i]) if i<y.size() else 0
  if xi!=yi:return xi>yi
 return false
func check_update()->void:
 if PLAY_STORE:return
 if update_check_busy:return
 update_check_busy=true
 if is_instance_valid(update_status):update_status.text="Vérification en cours…"
 var err=update_req.request(RELEASE_API,["Accept: application/vnd.github+json","User-Agent: WAGORA/"+VERSION])
 if err!=OK:
  update_check_busy=false
  if is_instance_valid(update_status):update_status.text="Connexion indisponible."
func _update_result(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray)->void:
 if PLAY_STORE:return
 update_check_busy=false
 latest_url=""
 var msg="Impossible de joindre le canal de mise à jour."
 if result==HTTPRequest.RESULT_SUCCESS:
  if code==404:msg="Aucune version publique publiée."
  elif code==200:
   var data=JSON.parse_string(body.get_string_from_utf8())
   if data is Dictionary:
    var tag=String(data.get("tag_name",""))
    if not newer(tag,VERSION):msg="Application à jour."
    else:
     msg="Nouvelle version "+tag+" ; aucun APK compatible."
     for asset in data.get("assets",[]):
      var url=String(asset.get("browser_download_url",""))
      if String(asset.get("name","")).ends_with(".apk") and url.begins_with("https://github.com/Chasmet/Wagora-/releases/download/"):
       latest_url=url;msg="Nouvelle version disponible : "+tag;break
 if is_instance_valid(update_status):update_status.text=msg
 if is_instance_valid(update_button):update_button.visible=not latest_url.is_empty()
 if is_instance_valid(home_update):home_update.visible=not latest_url.is_empty()


func show_pause()->void:
 if not can_drive():return
 var m=open_modal("Pause  ·  Chapitre %02d"%(ch+1))
 m.add_child(label(Chapters.TITLES[ch]+"   /   "+Story.NAMES[ch][sector],18,GOLD))
 m.add_child(label(Chapters.GOALS[ch]+"   •   Conduite  %02d min %02d s"%[int(driving)/60,int(driving)%60]))
 m.add_child(button("Reprendre",close_modal,54,true))
 m.add_child(button("Guide de conduite",guide))
 m.add_child(button("Carte du voyage",show_map))
 m.add_child(button("Sac  ·  %d pièces"%coins,show_bag))
 m.add_child(button("Boutique • "+str(coins)+" pièces",show_shop))
 m.add_child(button("Atelier de Sillage",show_workshop))
 if not at_finish() and not world.loop_clearance(d) and dismount_safe() and absf(world.bypass(d,junction_choice))<0.01:m.add_child(button("Remonter dans Sillage" if mode_foot else "Arrêter Sillage et descendre",toggle_foot))
 m.add_child(button("Réglages",show_settings))
 m.add_child(button("Sauvegarder et quitter",save_home))
func save_home()->void:
 if save_game():show_home()
 else:modal.add_child(label("Sauvegarde impossible. Vérifie l’espace libre.",16,GOLD))
func show_map()->void:
 var m=open_modal("Carte du voyage")
 for i in 10:
  m.add_child(label("%02d  ·  %s  %s"%[i+1,Chapters.TITLES[i],"✓" if i<ch else "En cours" if i==ch else "–"],17,GOLD if i==ch else CREAM if i<ch else MUTED))
  if i==ch:
   for j in Route.SECTORS:m.add_child(label("       %s   %s"%["✓" if j<sector else "›" if j==sector else "·",Story.NAMES[i][j]],15,CREAM if j==sector else MUTED))
func guide()->void:
 var m=open_modal("Piloter Sillage")
 for pair in [["Combat","Maintiens Attaquer pour tirer. Saute quand l’anneau rouge approche. Nim t’aide tout seul."],["Coffres","Un coffre change ton arme. Tu gardes la dernière pour le duel. Améliore sa puissance dans la boutique."],["Caméra","Glisse sur le paysage pour tourner. Touche brièvement pour la pause. Sortir permet de marcher à 6 m autour du wagon."],["Avancer","À chaque aiguillage, choisis Gauche ou Droite : les récompenses varient. Le joystick, la manette et la télécommande fonctionnent également."],["Accélérateurs","Traverse les chevrons bleus pour gagner de la vitesse pendant 4 secondes au maximum, hors améliorations. Freiner ou approcher un obstacle met fin à l’accélération."],["Voie dorée","Saute au-dessus de la barre dorée pour gagner le trésor affiché ; certains cadeaux se collectent sans saut."],["Atelier","Dans la pause, améliore le blindage, la durée de l’accélération et la régénération de Nim avec tes pièces."],["Sauter","Appuie à quelques mètres des bandes jaunes. À grande vitesse, saute à 6 mètres."],["Freiner","Appuie sur Freiner avant un portique orange : Sillage ralentit et le franchit seul."],["Attaquer","Dès que Nim repère un ennemi, utilise ton arme."],["Agir","Une seule pression ouvre un signal. Les secteurs s’enchaînent automatiquement."],["Faire une pause","Touche le décor pour ouvrir la carte, le sac ou les réglages."]]:
  m.add_child(label(pair[0],19,GOLD));m.add_child(label(pair[1],16))
 m.add_child(button("J’ai compris",close_modal,54,true))
func show_bag()->void:
 var m=open_modal("Sac du Sillage")
 m.add_child(label("%d pièces   ·   Coque %d %%   ·   Nim %d %%"%[coins,int(health),int(energy)],18,GOLD))
 var b=button("Réparer la coque  ·  5 pièces",repair)
 b.disabled=coins<5 or health>=100;m.add_child(b)
 m.add_child(button("Atelier",show_workshop))
 m.add_child(button("Reprendre",close_modal))
func repair()->void:
 if coins>=5 and health<100:coins-=5;health=minf(100,health+35);save_game();show_bag()
func show_workshop()->void:
 var m=open_modal("Atelier de Sillage")
 m.add_child(label("Réserve : %d pièces"%coins,21,GOLD))
 var effects={"hull":"Réduit de 10 % les dégâts par niveau (jusqu’à 30 %).","boost":"Départ plus vif et jusqu’à 0,4 s d’accélération en plus par niveau.","nim":"Régénère 2 points d’énergie supplémentaires par seconde et par niveau."}
 for key in ["hull","boost","nim"]:
  var level:int=upgrades[key]
  m.add_child(label("%s · %d/3"%[UPGRADE_LABELS[key],level],18,GOLD))
  m.add_child(label(effects[key],14))
  var cost:int=UPGRADE_COSTS[level] if level<3 else 0
  var b=button("Améliorer · %d pièces"%cost if level<3 else "Niveau maximum",buy_upgrade.bind(key))
  b.disabled=level>=3 or coins<cost;m.add_child(b)
 m.add_child(button("Retour au sac",show_bag))
 m.add_child(button("Reprendre",close_modal,52,true))
func buy_upgrade(key:String)->void:
 if not running or not paused or not is_instance_valid(world) or not upgrades.has(key):return
 var level:int=int(upgrades[key])
 if level>=3 or coins<UPGRADE_COSTS[level]:return
 var cost:int=UPGRADE_COSTS[level]
 coins-=cost;upgrades[key]=level+1
 if not save_game():
  upgrades[key]=level;coins+=cost
  notify("Achat annulé : sauvegarde impossible.")
 show_workshop()
func dismount_safe()->bool:
 return mode_foot or absf(world.loop.relief.sample(d+.5)-world.loop.relief.sample(d-.5))<=.60
func toggle_foot()->void:
 if not running or cinematic or at_finish() or world.loop_clearance(d) or jump_timer>0 or world.board>0:return
 if not dismount_safe() or (not mode_foot and absf(world.bypass(d,junction_choice))>.01):return
 boost_time=0;speed=0;world.board=.65;dash.clear_input()
 world.returning=mode_foot
 if not mode_foot:
  mode_foot=true;world.walk=Vector2(1.48,0);foot_d=d;foot_side=1.48
 world.entry_pos=world.walk
 close_modal();refresh_hud()
func can_drive()->bool:
 return running and not paused and not cinematic and phase=="drive" and is_instance_valid(world)
func at_finish()->bool:
 return d>=world.total-Route.STOP-0.001
func start_game(s:int,data:Dictionary,opening:bool=false)->void:
 data=Route.migrate_save(data)
 boss_intro_seen=bool(data.get("boss_intro_seen",int(data.get("boss_stage",0))>0))
 victory_seen=bool(data.get("victory_seen",data.get("phase","") in ["pending","complete"]))
 cut_kind="";cut_background=false
 slot=s;ch=int(data.get("chapter",0));sector=int(data.get("sector",0))
 route_seed=int(data.get("route_seed",0))
 if route_seed<=0:route_seed=randi_range(1,2147483646)
 # Une ancienne sauvegarde déjà à l'approche conserve exactement sa voie.
 legacy_junction=bool(data.get("legacy_junction",data.has("schema") and not data.has("route_seed") and float(data.get("distance",3.0))>=Route.fork_at(ch,sector,0)-SWITCH_NOTICE))
 junction_notified=false
 bag=inventory(data);reward=int(data.get("reward",0))
 boss_hp=clampi(int(data.get("boss_hp",duel_max()*(3-int(data.get("boss_stage",0)))/3)),1,duel_max())
 nim_timer=2.2;flash=0;drag_id=-99;exit_button.hide()
 if opening or data.has("schema"):orbit=0;tilt=0
 coins=int(data.get("coins",0));health=float(data.get("health",100));energy=float(data.get("energy",100))
 upgrades={"hull":0,"boost":0,"nim":0}
 var stored=data.get("upgrades",{})
 if stored is Dictionary:
  for key in upgrades:upgrades[key]=clampi(int(stored.get(key,0)),0,3)
 boost_time=0.0
 driving=float(data.get("driving",0));boss_stage=int(data.get("boss_stage",0));phase=data.get("phase","drive")
 if opening or data.is_empty():phase="flag"
 speed=clampf(float(data.get("entry_speed",0)),0.0,Adventure.BOOST_SPEED);cruise_active=true;brake_latch=false;nim_cooldown=8;mode_foot=false;running=false;finale=false;cinematic=false;paused=false;lock_modal=false
 beat=0;beat_ok=false;jump_timer=0;jump_value=0;pulse=0;toast_left=0;alert_left=0;next_save=7;loop_started=false
 dash.set_input_enabled(false);home.hide();overlay.hide();game_view.show();cut_panel.hide();alert_panel.hide();voice.stop()
 sub.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
 _diag("before_world_build")
 _dispose_world()
 _dispose_council()
 if phase=="complete" and victory_seen:
  running=true;show_council();return
 world=WorldScript.new();world.safe_mobile=safe_mobile;world.dynamic_camera=bool(settings.dynamic_camera);sub.add_child(world);world.create(ch,clampi(int(settings.graphics),0,3),sector,Junction.plan(route_seed,ch,sector,legacy_junction))
 _calculate_chapter_length()
 sequence=preload("res://game/Encounters.gd").new();world.add_child(sequence);sequence.prepare(world,ch,sector);sequence.warning.connect(banner)
 d=clampf(float(data.get("distance",Route.START)),Route.START,world.total-Route.STOP)
 junction_choice=clampi(int(data.get("side",0)),-1,1);stick_direction=0
 fork_paid=bool(data.get("fork_paid",false)) or d>=world.branch_start
 if fork_paid and junction_choice==0:junction_choice=1
 world.select_track(junction_choice)
 world.update_junction_signs(bag)
 for pair in [[world.items,"collected"],[world.world_events,"events"]]:
  for id in data.get(pair[1],[]):
   if int(id)>=0 and int(id)<pair[0].size():
    var rec=pair[0][int(id)];rec.done=true;rec.node.hide()
 for e in world.world_events:
  if not e.done and e.kind=="gate":d=minf(d,e.d-2.0)
 world.adventure.restore(data,d)
 gear.setup(world,bag,false,float(data.get("chest_at",0)))
 claimed=bool(data.get("claimed",false)) or d>=gear.chest_at
 if claimed:gear.chest.hide()
 world.orbit=orbit;world.tilt=tilt
 foot_d=d;world.camera_first=true;world.update_scene(d,0,0,false,world.bypass(d,junction_choice),0,d,2)
 skip_warmup=1.2
 _diag("world_built")
 apply_settings();running=true
 if ambient_ch!=ch:
  var sound=_audio_clip("biome_%02d"%(ch+1),true)
  ambient.stop()
  ambient.stream=sound if sound!=null else _audio_clip("wind",true)
  ambient_ch=ch
 if ambient.stream and not ambient.playing:ambient.play()
 if wheels.stream and not wheels.playing:wheels.play()
 if phase in ["pending","complete"]:
  if not victory_seen:begin_cut("victory")
  else:summary_screen()
 elif phase=="flag":
  save_game()
  begin_cut("intro")
 elif sector==7 and at_finish() and not boss_intro_seen:
  begin_cut("boss")
 else:enter_drive()
func _calculate_chapter_length()->void:
 sector_lengths.clear();chapter_length=0.0
 for i in Route.SECTORS:
  var segs=Route.layout(ch,i)
  var last:Dictionary=segs[-1]
  var total_m:float=float(last.start)+float(last.length)
  var ring=preload("res://game/Loop.gd").new()
  ring.prepare(segs,total_m,ch,i)
  var length_m:float=ring.physical(total_m-Route.STOP)-ring.physical(Route.START)
  sector_lengths.append(length_m);chapter_length+=length_m
func boss_remaining()->float:
 var rem:float=maxf(0,world.loop.physical(world.total-Route.STOP)-world.loop.physical(d))
 for i in range(sector+1,Route.SECTORS):rem+=sector_lengths[i]
 return rem
func advance_sector()->void:
 if sector>=7:return
 var v:float=maxf(5.0,speed)
 start_game(slot,{"route_seed":route_seed,"gear":bag.duplicate(),"chapter":ch,"sector":sector+1,"driving":driving,"coins":coins,"energy":energy,"health":minf(health+12,100),"entry_speed":v,"upgrades":upgrades.duplicate()})
 save_game();_diag("sector_saved")
 banner("Circuit %d/8 débloqué  ·  %s"%[sector+1,Story.NAMES[ch][sector]],2.2)
func save_game()->bool:
 if not running or not is_instance_valid(world):return false
 var state={"route_seed":route_seed,"legacy_junction":legacy_junction,"chest_at":gear.chest_at,"gear":bag.duplicate(),"boss_hp":boss_hp,"reward":reward,"claimed":claimed,"route_version":Route.ROUTE_VERSION,"boss_intro_seen":boss_intro_seen,"victory_seen":victory_seen,"phase":phase,"chapter":ch,"sector":sector,"cleared":ch+int(phase in ["pending","complete"]),"distance":d,"driving":driving,"boss_stage":boss_stage,"coins":coins,"health":health,"energy":energy,"side":junction_choice,"fork_paid":fork_paid,"events":[],"collected":[],"upgrades":upgrades.duplicate(),"boost_pads":[],"gold_done":world.adventure.gold_done,"gold_armed":world.adventure.gold_armed}
 for pad in world.adventure.pads:
  if pad.done:state.boost_pads.append(pad.id)
 for pair in [[world.items,"collected"],[world.world_events,"events"]]:
  for i in pair[0].size():
   if pair[0][i].done:state[pair[1]].append(i)
 saved_ok=Saves.save(slot,state)
 if not saved_ok:notify("Sauvegarde impossible. Vérifie l’espace libre.")
 return saved_ok
func enter_drive()->void:
 phase="drive";cinematic=false;cut_panel.hide();game_view.anchor_bottom=play_fraction
 _layout_game()
 dash.show();dash.set_input_enabled(true);world.camera_first=true;save_game()
 if d<5:banner(Story.LINES[ch][sector],3.0)
 elif sector==7 and at_finish():banner(Story.NAMES[ch][7]+"   •   Maintiens Attaquer !",1.65)
 refresh_hud()
func summary_screen()->void:
 cinematic=false;cut_panel.hide();speed=0;dash.hide();alert_panel.hide();game_view.anchor_bottom=1
 var m=open_modal("Chapitre %02d terminé"%(ch+1))
 lock_modal=true;overlay.find_child("Close",true,false).hide()
 if reward>0:m.add_child(label("Récompense du gardien   +%d pièces"%reward,17,GOLD))
 m.add_child(label(Chapters.TITLES[ch],26,GOLD,HORIZONTAL_ALIGNMENT_CENTER))
 m.add_child(label("8 étapes franchies   •   %d pièces\n%02d min %02d s de conduite"%[coins,int(driving)/60,int(driving)%60],18,CREAM,HORIZONTAL_ALIGNMENT_CENTER))
 m.add_child(label(Story.OUTRO[ch],18))
 m.add_child(button("Boutique   ·   "+str(coins)+" pièces",show_shop))
 m.add_child(HSeparator.new());m.add_child(label("Prochain départ",15,MUTED))
 m.add_child(label(Chapters.TITLES[ch+1],22,GOLD))
 m.add_child(button("Commencer le chapitre %02d"%(ch+2),next_chapter,65,true))
 m.add_child(button("Retour à l’accueil",save_home,52))
func next_chapter()->void:
 if phase!="pending" or not lock_modal or sector!=7 or ch>=9 or not at_finish() or boss_stage!=3:return
 start_game(slot,{"route_seed":route_seed,"gear":bag.duplicate(),"chapter":ch+1,"coins":coins,"upgrades":upgrades.duplicate()},true)
func make_cinematic_ui()->void:
 cut_panel=Control.new();stack.add_child(cut_panel);cut_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 cut_panel.mouse_filter=Control.MOUSE_FILTER_STOP
 cut_fade=ColorRect.new();cut_panel.add_child(cut_fade);cut_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 cut_fade.mouse_filter=Control.MOUSE_FILTER_IGNORE;cut_fade.color=Color("#04161d")
 var bands=Gradient.new()
 bands.offsets=PackedFloat32Array([0.0,.165,.68,.84,1.0])
 bands.colors=PackedColorArray([Color("#02171bf5"),Color("#02171b00"),Color("#02171b00"),Color("#02171bf1"),Color("#02171b")])
 var texture=GradientTexture2D.new();texture.gradient=bands;texture.width=4;texture.height=256
 texture.fill_from=Vector2.ZERO;texture.fill_to=Vector2.DOWN
 var shade=full_texture(cut_panel,texture);shade.stretch_mode=TextureRect.STRETCH_SCALE;shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var head=hbox(cut_panel,12);head.anchor_left=.045;head.anchor_right=.955;head.anchor_top=.043;head.anchor_bottom=.098
 cut_title=label("",17,CREAM);cut_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;head.add_child(cut_title)
 cut_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 cut_skip=button("Passer",finish_cut,46);cut_skip.custom_minimum_size.x=96;cut_skip.size_flags_horizontal=Control.SIZE_SHRINK_END
 cut_skip.add_theme_stylebox_override("normal",style(Color("#081f24ad"),Color("#dfc59a8a"),22));head.add_child(cut_skip)
 var col=vbox(cut_panel,7);col.anchor_top=.785;col.anchor_bottom=.965;col.anchor_left=.06;col.anchor_right=.94
 col.alignment=BoxContainer.ALIGNMENT_CENTER
 cut_name=label("",16,GOLD,HORIZONTAL_ALIGNMENT_CENTER);col.add_child(cut_name)
 cut_label=label("",22,Color("#fff5e3"),HORIZONTAL_ALIGNMENT_CENTER);col.add_child(cut_label)
 for line in [cut_name,cut_label,cut_title]:
  line.add_theme_color_override("font_shadow_color",Color("#001012"))
  line.add_theme_constant_override("shadow_offset_y",2)
  line.add_theme_constant_override("shadow_outline_size",4)
 var rail=ColorRect.new();cut_panel.add_child(rail);rail.color=Color("#ffffff35")
 rail.anchor_left=.075;rail.anchor_right=.925;rail.anchor_top=.968;rail.anchor_bottom=.968;rail.offset_bottom=2
 cut_marker=ColorRect.new();rail.add_child(cut_marker);cut_marker.anchor_bottom=1.0;cut_marker.color=GOLD
 cut_panel.hide()

func begin_cut(kind:String)->void:
 exit_button.hide();drag_id=-99;orbit=0;tilt=0
 if is_instance_valid(world):world.orbit=0;world.tilt=0
 cinematic=true;cut_time=0;cut_kind=kind;cut_line=-1;speed=0;dash.set_input_enabled(false);dash.hide()
 alert_panel.hide();game_view.anchor_bottom=1.0;cut_panel.show();cut_marker.anchor_right=0
 _resize_3d()
 cut_sound=false;cut_fade.modulate.a=1.0
 cut_skip.text="Terminer" if finale else "Passer"
 cut_skip.grab_focus()
 var key="%02d_%s"%[ch+1,kind]
 cut_data=Dialogue.SCENES[key]
 match kind:
  "intro":cut_title.text="CH. %02d    /    %s"%[ch+1,Chapters.TITLES[ch]]
  "boss":cut_title.text="DUEL    /    "+Story.NAMES[ch][7]
  "victory":cut_title.text="VICTOIRE    /    "+Chapters.STATIONS[ch]
  "council":cut_title.text="ÉLYTRON    /    Le Conseil des Cinq"
 if not finale:film.start(world,kind,d,bool(settings.effects))
 if kind=="victory":cut_title.text+="   +%d pièces"%reward
 _subtitle(0)
 _diag("cinema:"+key)
 # Un seul flux Vorbis mono précalculé par scène. Aucune boucle ni rappel audio.
 voice.stop();voice.stream_paused=false
 voice.stream=_audio_clip("film/"+key,false)
 if voice.stream!=null and settings.dialogue>0:
  voice.volume_db=linear_to_db(float(settings.dialogue)/100.0)
  voice.play()

func _subtitle(index:int)->void:
 if cut_line==index:return
 cut_line=index
 var pair:Array=cut_data.lines[index]
 cut_name.text=String(pair[0]).to_upper()
 cut_name.add_theme_color_override("font_color",Color("#96ebd4") if pair[0]=="Kovi" else GOLD)
 cut_label.text=pair[1]
 narration_cue.emit(ch,pair[1])

func _advance_cut(dt:float)->void:
 var length:float=cut_data.duration
 # La simulation, le mode muet ou une sortie audio indisponible gardent une horloge autonome.
 var previous=cut_time
 cut_time+=dt
 if not qa_mode and voice.playing:
  var audio_time=voice.get_playback_position()+AudioServer.get_time_since_last_mix()
  if audio_time>.02 and absf(cut_time-audio_time)<.45:
   cut_time=clampf(lerpf(cut_time,audio_time,.22),previous+dt*.92,previous+dt*1.08)
 var p=clampf(cut_time/length,0.0,1.0)
 cut_marker.anchor_right=p
 cut_fade.modulate.a=1.0-smoothstep(.0,.045,p)
 if cut_kind in ["victory","council"]:cut_fade.modulate.a+=smoothstep(.955,1.0,p)
 if not cut_sound and settings.sfx>0:
  if cut_kind=="boss" and p>=.22:
   cut_sound=true;sfx("impact",-10.0)
  elif cut_kind=="victory" and p>=.705:
   cut_sound=true;sfx("pulse",-10.0)
 _subtitle(int(cut_time>=float(cut_data.split)))
 if finale and is_instance_valid(council_cam):
  var pan=bool(settings.dynamic_camera) and not bool(settings.effects)
  if p<.5:
   var t=smoothstep(.0,.49,p) if pan else .6
   council_cam.position=Vector3(lerpf(0.0,-2.85,t),lerpf(2.4,1.7,t),lerpf(5.5,.7,t))
   council_cam.look_at(Vector3(lerpf(0.0,-3.15,t),1.42,-2.56))
  else:
   var t=smoothstep(.51,1.0,p) if pan else .3
   council_cam.position=Vector3(-1.3+1.5*t,1.58+.94*t,.44+5.3*t)
   council_cam.look_at(Vector3(-1.6+1.6*t,1.42,-2.9))
  if p>.80:cut_title.text="À SUIVRE    /    WAGORA II"
 elif is_instance_valid(world):film.sample(p,dt)
 if cut_time>=length:finish_cut()

func finish_cut()->void:
 if not cinematic or not cut_panel.visible or cut_background:return
 var kind=cut_kind
 voice.stop();film.stop()
 cut_panel.hide();cut_kind="";cinematic=false
 if finale:show_home();return
 if kind=="victory":
  victory_seen=true
  save_game()
  if phase=="complete":show_council()
  else:summary_screen()
 else:
  if kind=="boss":
   boss_intro_seen=true;beat=0.0;beat_ok=false
  enter_drive()
func show_council()->void:
 # Le Conseil apparaît sur sa station après la dernière victoire.
 finale=true;cinematic=true;cut_time=0;cut_panel.show();dash.hide();game_view.anchor_bottom=1
 _dispose_world()
 council=Node3D.new();sub.add_child(council)
 var helper=WorldScript.new();council.add_child(helper)
 helper.spawn_asset("res://assets/glb/orbital/WAGORA-Elytron-Salle-du-Conseil-animated.glb",council,Vector3.ZERO,0,Vector3.ONE,"Ambiance")
 var leaders=["Veyran","Dorian-Vale","Sareth","Odran","Malken"]
 for i in range(5):
  var p=Vector3(-3.2+float(i)*1.6,0.24,-3.3+absf(float(i)-2)*0.4)
  helper.spawn_asset("res://assets/glb/council/WAGORA-Conseil-%s-V2-Visage-animated.glb"%leaders[i],council,p,0,Vector3.ONE,"Idle")
 var lamp=DirectionalLight3D.new();lamp.rotation_degrees=Vector3(-32,40,0);lamp.light_energy=1.8;council.add_child(lamp)
 var fill=OmniLight3D.new();fill.position=Vector3(0,3,2);fill.omni_range=15;fill.light_color=Color("#7fe2ff");fill.light_energy=2.2;council.add_child(fill)
 var en=WorldEnvironment.new();en.environment=Environment.new();en.environment.background_mode=Environment.BG_COLOR;en.environment.background_color=Color("#061526");en.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;en.environment.ambient_light_color=Color("#83b8d5");en.environment.ambient_light_energy=0.5;council.add_child(en)
 council_cam=Camera3D.new();council.add_child(council_cam);council_cam.position=Vector3(0,2.4,5.5);council_cam.look_at(Vector3(0,1.3,-3));council_cam.current=true
 begin_cut("council")

func notify(text:String)->void:
 toast=text;toast_left=2.1
func banner(line:String,seconds:float=2.0)->void:
 alert_line.text=line;alert_panel.show();alert_left=seconds
func first_event()->Dictionary:
 for e in world.world_events:
  if not e.done:return e
 return {}
func do_jump()->void:
 if not can_drive() or jump_timer>0 or world.loop.contains(d):return
 jump_timer=0.97

func attack()->void:
 if not can_drive() or pulse>0 or world.loop.contains(d) or world.board>0:return
 if at_finish() and sector==7:
  shoot(world.boss.position+Vector3.UP*1.65)
  return
 var e=first_event()
 if not e.is_empty() and e.kind=="attack" and world.loop.physical(e.d)-world.loop.physical(d)<=34:
  shoot(e.node.position+Vector3.UP*.99);clear_event(e);coins+=3;notify("Voie libre ! +3 pièces");return
 var actor=world.foot_model if mode_foot else world.wagon
 shoot(actor.position+actor.basis.z*9+Vector3.UP*.8)
func fire(target:Vector3)->void:
 _diag("attack_begin",false)
 pulse=0.65;energy=maxf(0,energy-15);world.fire_at(target);sfx("pulse")
 world.burst(target,not settings.effects)
 _diag("attack_end")
func clear_event(e:Dictionary)->void:
 e.done=true;e.node.hide();e.node.process_mode=Node.PROCESS_MODE_DISABLED
 _diag("event_cleared:"+str(e.kind)+":"+str(e.d),false)
func gate_hint(e:Dictionary)->String:
 match e.type:
  "switch":return "Agir · ouvrir l’aiguillage"
  "repair":return "Agir · réparer le relais"
  "rescue":return "Agir · envoyer Nim"
 return "Agir · ouvrir le passage"
func brake_tap()->void:
 if not can_drive():return
 if at_finish():return
 var e=first_event()
 if not e.is_empty() and e.kind=="brake" and world.loop.physical(e.d)-world.loop.physical(d)<42:
  brake_latch=true
func interact()->void:
 if not can_drive():return
 if mode_foot:toggle_foot();return
 if at_finish():
  if sector==7:attack()
  return
 if world.loop.contains(d):return
 var e=first_event()
 if e.is_empty() or e.kind!="gate" or world.loop.physical(e.d)-world.loop.physical(d)>14:
  notify("Agir ouvre les signaux dorés à proximité.")
  return
 if e.type=="rescue":
  fire(e.node.position+world.right_at(e.d)*e.side*2.7+Vector3.UP*0.53)
 else:sfx("pulse")
 world.open_signal(e)
 e.done=true;coins+=4;health=minf(100,health+6);cruise_active=true
 notify("Passage ouvert · +4 pièces");save_game()
func damage(points:int)->void:
 points=maxi(1,roundi(points*(1.0-float(upgrades.hull)*.10)))
 boost_time=0.0
 _diag("damage:"+str(points),false)
 if bag.shield>0:
  bag.shield-=1;notify("Bouclier activé !");save_game();return
 health-=points;world.impact(0.87);sfx("impact")
 if settings.vibrate and OS.has_feature("android"):Input.vibrate_handheld(44)
 if health<=40 and bag.potions>0:
  bag.potions-=1;health=minf(100,health+40);save_game();banner("Potion  +40 PV")
 if health>0:
  notify("Choc !  −%d points de coque"%points);return
 health=100;speed=0;energy=100;coins=maxi(0,coins-8)
 if at_finish():
  boss_stage=0;boss_hp=duel_max();beat=0;beat_ok=false
  banner("Le gardien a repris ses forces. Recommence le duel.",3.0)
 else:
  banner("Nim répare Sillage. Tu perds jusqu’à 8 pièces.",3.0)
 save_game()
func switch_open()->bool:
 return can_drive() and not mode_foot and not fork_paid and d>=world.branch_start-SWITCH_NOTICE and d<world.branch_start

func choose_track(side:int)->void:
 if not switch_open() or side not in [1,-1]:return
 stick_direction=0 if absf(dash.stick.x)<.38 else (1 if dash.stick.x<0 else -1)
 if side==junction_choice:return
 # La caméra regarde vers +Z. Le côté gauche du joueur est +X local.
 junction_choice=side
 world.select_track(side)
 _diag("rail:left" if side==1 else "rail:right",false)
 refresh_hud()

func step_route(dt:float)->void:
 var old=d
 var brake=dash.braking or dash.stick.y>0.38
 var throttle=1.0 if cruise_active else clampf(-dash.stick.y*1.24,0,1)
 if dash.stick.y< -0.22:cruise_active=true
 var e=first_event()
 # Slope-based speed with explicit caps for the next obstacle and loop.
 var slope:float=clampf((world.position_at(d+3.0).y-world.position_at(d-3.0).y)/6.0,-1.0,1.0)
 var cruise_limit:float=minf(Adventure.BOOST_SPEED,Route.SPEED+.42*bag.motor-clampf(slope*7.0,-6.7,1.9))
 var limit:float=cruise_limit
 var event_gap:float=INF if e.is_empty() else world.loop.physical(e.d)-world.loop.physical(d)
 var limited:bool=brake or event_gap<24.0 or world.loop_clearance(d) or (d>=world.branch_start-20 and d<world.branch_start+24) or d>=world.total-38
 if limited:
  boost_time=0.0
  limit=minf(limit,15.5)
 if boost_time>0.0:
  limit=Adventure.BOOST_SPEED
 if not e.is_empty() and e.kind=="gate" and not world.loop.contains(d):
  limit=minf(limit,sqrt(maxf(0,24*(e.d-d-1.6))))
 if settings.assist and not e.is_empty() and e.kind=="jump" and e.d-d<19 and not e.armed:limit=minf(limit,10)
 var choosing=switch_open()
 if choosing:
  if not junction_notified:
   junction_notified=true
   var advised:int=Junction.advice(world.junction,health,bag)
   banner("Nim conseille "+("la gauche" if advised==1 else "la droite")+" · "+Junction.label(world.junction,advised,bag),2.3)
  # Le dernier geste prime. Un joystick maintenu ne peut pas écraser un tap.
  var direction:int=0 if absf(dash.stick.x)<.38 else (1 if dash.stick.x<0 else -1)
  if direction!=stick_direction and direction!=0:choose_track(direction)
  stick_direction=direction
  if junction_choice==0:
   limit=minf(limit,sqrt(22.0*maxf(0.0,world.branch_start-SWITCH_STOP-d)))
 var slow_zone=not e.is_empty() and e.kind=="brake" and world.loop.physical(e.d)-world.loop.physical(d)<42
 if not slow_zone:brake_latch=false
 if brake and slow_zone:brake_latch=true
 brake=brake or brake_latch
 if brake:
  var roll=3.45 if slow_zone else 0.0
  speed=move_toward(speed,roll,dt*16)
 elif throttle>0.12:speed=move_toward(speed,limit*throttle,dt*(12.0 if boost_time>0 else 8.6))
 else:speed=move_toward(speed,0.0,dt*(3.4 if settings.assist else 1.8))
 world.brake_fx=brake;speed=minf(speed,limit)
 if world.loop.contains(d):
  # Les aimants maintiennent l’adhérence en haut de la boucle.
  speed=clampf(speed,10.6,Route.SPEED);boost_time=0.0;world.brake_fx=false
 # Longer treasure branch and shorter green branch share the same exit.
 var factor:float=1.0
 if d>=world.branch_start and d<world.branch_start+24 and junction_choice!=0:
  var derivative:float=(world.bypass(d+.2,junction_choice)-world.bypass(d-.2,junction_choice))/.4
  factor=1.0/sqrt(1.0+derivative*derivative)
 d=minf(world.total-Route.STOP,world.loop.advance(d,dt*speed*factor))
 if choosing and junction_choice==0 and d>=world.branch_start-SWITCH_STOP-.005:
  d=maxf(old,world.branch_start-SWITCH_STOP);speed=0.0
  world.brake_fx=true
 if not loop_started and world.loop.index>=0 and d>=world.loop.mid-24 and d<=world.loop.mid-12:
  loop_started=true;banner("Looping en vue   •   Aimants activés",1.65)
 if not e.is_empty() and e.kind=="gate" and d>=e.d-2:d=e.d-2;speed=0
 if d>old:driving+=minf(dt,(world.loop.physical(d)-world.loop.physical(old))/speed) if speed>0 else dt
 if gear.chest.visible and not claimed and d>=gear.chest_at:
  claimed=true;gear.chest.hide();bag.weapon=(bag.weapon+int(world.junction.weapon_roll))%3
  gear.equip(bag);sfx("collect");banner("Coffre   •   "+Gear.NAMES[bag.weapon],1.6);save_game()
 var plan:Dictionary=world.junction
 var treasure:int=plan.treasure
 if not fork_paid and d>=world.branch_start:
  fork_paid=true
  if junction_choice==treasure:
   coins+=int(plan.base)
   banner("Voie dorée · "+("Saute sur le trésor" if plan.challenge=="jump" else "Cadeau à récupérer"),2.0)
  else:
   match Junction.support_reward(plan,bag):
    "shield":bag.shield+=1;banner("Bouclier récupéré")
    "potion":bag.potions+=1;banner("Potion récupérée")
    _:health=minf(health+int(plan.repair),100);banner("Coque réparée")
  _diag("junction:"+str(plan.shape)+":"+str(junction_choice)+":"+Junction.label(plan,junction_choice,bag),false)
  save_game()
 var adv=world.adventure
 if not adv.gold_done and d>=world.branch_start and d<=adv.gold_d+.30:
  if junction_choice==treasure and jump_value>.40 and absf(adv.gold_d-d)<1.9:adv.gold_armed=true
 if not adv.gold_done and d>=adv.gold_d-.12:
  adv.gold_done=true;adv.gold.hide()
  if junction_choice==treasure:
   if plan.challenge=="free" or adv.gold_armed or jump_value>.32:
    adv.gold_armed=true
    coins+=int(plan.bonus);notify("Cadeau récupéré !  +%d pièces"%int(plan.bonus));sfx("collect")
   else:
    damage(10);banner("Trésor manqué · Barre dorée")
  save_game()
 for pad in adv.pads:
  if not pad.done and old<=pad.d and d>=pad.d:
   pad.done=true;pad.node.hide()
   if not limited and not brake and speed>3.0:
    boost_time=Adventure.BOOST_DURATION+.4*float(upgrades.boost)
    # First kick, then controlled acceleration to the capped speed.
    speed=minf(Adventure.BOOST_SPEED,speed+2.3+1.25*float(upgrades.boost))
    _diag("boost:"+str(pad.id),false)
    notify("Accélération magnétique");sfx("pulse")
   save_game()
 if not e.is_empty():
  var gap=world.loop.physical(e.d)-world.loop.physical(d)
  if e.kind=="attack" and gap>3 and gap<23 and nim_cooldown<=0 and energy>=27 and (health<=55 or bag.shield==0 and speed>15.0 or int(e.d/13+sector+ch)%3==0):
   world.nim_intercept(e.d);fire(e.node.position+Vector3.UP*0.9);clear_event(e);coins+=3;nim_actions+=1;nim_cooldown=19.0
   notify("Nim intercepte une menace ! +3 pièces");return
  if not e.warning and gap<=30 and not world.loop.contains(d):
   e.warning=true
   match e.kind:
    "attack":banner("Embuscade   •   Attaque avec Nim",1.35)
    "jump":banner(str(e.get("obstacle_name","Obstacle"))+"   •   Prépare ton saut",1.50)
    "brake":banner("Ralentis sous 15 km/h",1.7)
    "gate":banner(gate_hint(e),2.3)
  if e.kind=="jump" and gap<1.6 and jump_value>0.45:e.armed=true
  if e.kind!="gate" and gap<=0.2:
   var failed=e.kind=="attack" or (e.kind=="jump" and not e.armed and jump_value<0.29) or (e.kind=="brake" and speed>15.0/3.6)
   clear_event(e)
   if e.kind=="brake":brake_latch=false
   if failed:
    world.burst(e.node.position,not settings.effects);speed*=0.35;damage(17+ch)
   else:coins+=2;notify("Bien joué !  +2 pièces")
 for it in world.items:
  if not it.done and old<=float(it.d)+1.17 and d>=float(it.d)-1.17:
   _diag("pickup:"+str(it.d),false)
   it.done=true;it.node.hide();it.node.process_mode=Node.PROCESS_MODE_DISABLED;coins+=it.value;sfx("collect")
   if it.value>1:energy=100;health=minf(100,health+8)
 if at_finish():
  boost_time=0.0
  if sector<7:
   advance_sector()
  else:
   speed=0;save_game();begin_cut("boss")
func refresh_hud()->void:
 if switch_open():world.update_junction_signs(bag)
 var remaining=maxi(0,ceili(world.loop.physical(world.total-Route.STOP)-world.loop.physical(d)))
 var objective="%s  ·  %d m"%[Story.NAMES[ch][sector],remaining]
 var hint="Conduite automatique · Touche le décor pour la pause."
 var actionable=false
 var action_index=3
 var e=first_event()
 if toast_left>0:hint=toast
 elif speed>0.8:hint="Sillage suit les rails automatiquement." if sector!=7 else "Le gardien t’attend au bout des rails."
 if mode_foot:
  hint="Joystick pour marcher. Agir pour remonter.";actionable=true
 elif at_finish():
  if sector<7:
   objective="Étape %d réussie  ·  %s"%[sector+1,Story.NAMES[ch][sector+1]];hint="Le trajet continue automatiquement.";actionable=false
  elif boss_stage<3:
   objective=Story.NAMES[ch][7]+"   ·   %d PV"%boss_hp
   hint="Saute pour éviter le choc !" if 3.45-.08*ch-beat<.82 else "Maintiens Attaquer • "+Gear.NAMES[bag.weapon]
   action_index=0 if 3.45-.08*ch-beat<.82 else 2
   actionable=true
 elif switch_open():
  objective="Choisis ta voie" if junction_choice==0 else ("Voie gauche" if junction_choice==1 else "Voie droite")
  hint="Touche une flèche ou utilise le joystick."
 elif junction_choice==int(world.junction.treasure) and d>=world.branch_start and not world.adventure.gold_done:
  var gap:float=world.adventure.gold_d-d
  objective=("Trésor secret" if world.junction.challenge=="jump" else "Cadeau") + " · %d m"%maxi(0,ceili(gap))
  if world.junction.challenge=="jump":
   action_index=0;actionable=gap<=maxf(2.0,speed*.77)
   hint="Saute maintenant !" if actionable else "Prépare le saut · +%d pièces"%int(world.junction.bonus)
  else:hint="Traverse le cadeau · +%d pièces"%int(world.junction.bonus)
 elif world.loop.contains(d):
  objective="Looping   ·   "+Story.NAMES[ch][sector]
  hint="Le rail magnétique maintient Sillage sur la voie."
 elif not e.is_empty() and world.loop.physical(e.d)-world.loop.physical(d)<34:
  var gap=world.loop.physical(e.d)-world.loop.physical(d)
  action_index=["jump","brake","attack","gate"].find(e.kind)
  var length="   ·   %d m"%ceili(gap)
  match e.kind:
   "gate":
    objective="Signal fermé"+length;actionable=gap<=12
    hint=gate_hint(e) if actionable else "Approche du signal doré."
   "jump":
    objective=str(e.get("obstacle_name",Route.WORDS[ch].capitalize()))+length
    actionable=gap<=maxf(1.7,speed*0.77) and gap>=speed*0.1
    hint="Saute maintenant !" if actionable else "Prépare-toi à sauter à l’approche des bandes jaunes."
   "brake":
    objective="Portique orange"+length;hint="Freine. Passe sous les 15 km/h.";actionable=speed>4.1667
    if brake_latch:hint="Franchissement automatique en cours."
    else:hint="Appuie une fois sur Freiner."
   "attack":
    objective="Ennemi sur les rails"+length;hint="Touche Attaquer pour libérer la voie.";actionable=true
 elif boost_time>0.0:
  objective="Accélération · %.1f s"%boost_time
  hint="Freine pour interrompre le boost."
 else:
  var pad:Dictionary=world.adventure.nearest_pad(d)
  if not pad.is_empty() and pad.d-d<35.0:
   objective="Accélérateur · %d m"%maxi(0,ceili(pad.d-d))
   hint="Traverse les chevrons bleus."
 exit_button.visible=not at_finish() and not world.loop_clearance(d) and dismount_safe() and absf(world.bypass(d,junction_choice))<.01 and world.board<=0 and jump_timer<=0
 exit_button.text="Remonter" if mode_foot else "Sortir"
 distance_to_boss=boss_remaining()
 dash.sync({"junction":switch_open(),"treasure_side":int(world.junction.treasure),"left_reward":Junction.label(world.junction,1,bag),"right_reward":Junction.label(world.junction,-1,bag),"advice":Junction.advice(world.junction,health,bag),"choice":junction_choice,"place":Story.NAMES[ch][sector],"leg_progress":1.0-float(remaining)/maxf(1.0,sector_lengths[sector]),"duel":at_finish() and sector==7,"enemy_hp":float(boss_hp)/duel_max(),"weapon":Gear.NAMES[bag.weapon],"boss_km":distance_to_boss/1000.0,"hp":health,"energy":energy,"speed":speed*3.6,"coins":coins,"chapter":ch+1,"sector":sector+1,"title":Chapters.TITLES[ch],"objective":objective,"hint":hint,"action_ready":actionable,"action_index":action_index,"foot":mode_foot,"cooldown":clampf(pulse/Gear.RATE[bag.weapon],0,1),"boost":boost_time,"progress":clampf(1.0-distance_to_boss/maxf(1.0,chapter_length),0,1)})
func _process(dt:float)->void:
 if not PLAY_STORE and settings.auto_update and not qa_mode:
  update_clock+=dt
  if update_clock>=900.0:update_clock=0.0;check_update()
 if not running or cut_background:return
 soundtrack(dt)
 diag_clock+=dt
 if diag_clock>=1.0:diag_clock=0.0;_diag("heartbeat")
 ambient.volume_db=linear_to_db(maxf(0.001,float(settings.music)/100))-(18.0 if cinematic else 8.0)+sin(d*0.013+ch)*1.5
 ambient.pitch_scale=0.88+float(ch%4)*0.065+sin(d*0.002)*0.035
 wheels.volume_db=linear_to_db(maxf(0.001,float(settings.sfx)/100*clampf(speed/14,0,1)))-8 if not paused else -75
 wheels.pitch_scale=0.65+clampf(speed/17,0,1)*0.7
 if paused:return
 if cinematic:
  _advance_cut(dt)
  return
 if not is_instance_valid(world):return
 if safe_mobile and settings.adaptive and not qa_mode and not at_finish():
  if skip_warmup>0.0:skip_warmup-=dt
  elif speed>1.0:
   measured_frames+=1;render_check_time+=dt
   if render_check_time>=5.0:
    adjust_mobile(measured_frames/render_check_time)
    measured_frames=0;render_check_time=0.0
 dt=minf(dt,0.1)
 toast_left-=dt;alert_left-=dt
 if alert_left<=0:alert_panel.hide()
 pulse=maxf(0,pulse-dt);jump_timer=maxf(0,jump_timer-dt);jump_value=1.38*sin(PI*jump_timer/0.97)
 energy=minf(100,energy+dt*(8+2*float(upgrades.nim)))
 nim_cooldown=maxf(0,nim_cooldown-dt)
 if mode_foot:
  if world.board>0:
   world.board=maxf(0,world.board-dt)
   if world.board<=0 and world.returning:mode_foot=false
  else:
   var step=Vector2(-dash.stick.x,-dash.stick.y).rotated(-orbit)
   var candidate=(world.walk+step*dt*3.65).limit_length(6)
   var next_d=clampf(d+candidate.y,0.,world.total)
   var edge=world.biome.over_bridge(next_d)
   var margin=2.1 if edge else 6.0
   candidate.x=clampf(candidate.x,-margin,margin)
   var slope=absf(world.loop.relief.sample(next_d+.5)-world.loop.relief.sample(next_d-.5))
   var terrain=world.ground_y(next_d,candidate.x)-world.position_at(next_d).y
   if slope<=.66 and terrain> -1.0 and (absf(candidate.x)>.8 or absf(candidate.y)>1.1):world.walk=candidate
   world.walking=step.length()>.1
   if world.walking:world.walk_yaw=atan2(step.x,step.y)
  foot_d=clampf(d+world.walk.y,0,world.total);foot_side=world.walk.x
 elif not at_finish():
  boost_time=maxf(0.0,boost_time-dt)
  var old_world=world
  step_route(dt)
  if not is_instance_valid(old_world) or old_world!=world:return
 elif sector==7:boss_step(dt)
 else:advance_sector()
 if not can_drive():return
 if not mode_foot and not settings.effects:sequence.tick(d,dt)
 if drag_id==-99 and not mode_foot and (speed>0 or switch_open()):
  orbit=move_toward(orbit,0,dt*1.65);tilt=move_toward(tilt,0,dt*.65)
 world.orbit=orbit;world.tilt=tilt;gear.tick(dt,bag.weapon)
 world.boosting=boost_time>0.0
 world.update_scene(d,speed,dt,mode_foot,world.bypass(d,junction_choice),jump_value,foot_d,foot_side,bool(settings.effects))
 next_save-=dt
 if next_save<0:next_save=7;save_game()
 if not safe_mobile:render_check_time+=dt
 if not safe_mobile and render_check_time>5:
  render_check_time=0
  if settings.adaptive and not qa_mode and not safe_mobile:
   var target_scale:float=[1.35,1.15,1.0,0.85][clampi(int(settings.graphics),0,3)]
   if Engine.get_frames_per_second()<int(settings.fps)*0.73:
    fps_low_time+=5.0
    if fps_low_time>=10.0:quality_scale=maxf(0.92 if int(settings.graphics)<2 else 0.75,quality_scale-0.08);_resize_3d()
   else:
    fps_low_time=0.0
    quality_scale=minf(target_scale,quality_scale+0.025);_resize_3d()
 refresh_hud()
func _context_action()->void:
 if not can_drive():return
 if mode_foot:interact();return
 if switch_open():
  choose_track(Junction.advice(world.junction,health,bag));return
 match int(dash._data.get("action_index",2)):
  0:do_jump()
  1:brake_tap()
  3:interact() if bool(dash._data.get("action_ready",false)) else attack()
  _:attack()

func _input(event:InputEvent)->void:
 var cancel=event is InputEventKey and event.keycode==KEY_ESCAPE and event.pressed and not event.echo
 var start=event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START
 var menu_back=event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B and not can_drive()
 if cancel or start or menu_back:
  if running or paused:back()
  get_viewport().set_input_as_handled();return
 if not can_drive():return
 if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]:
  if absf(event.axis_value)>.22:
   if event.axis==JOY_AXIS_RIGHT_X:orbit=clampf(orbit-event.axis_value*.075,-PI,PI)
   else:tilt=clampf(tilt+event.axis_value*.055,-.19,.67)
   get_viewport().set_input_as_handled()
  return
 orbit_event(event)
func back()->void:
 if paused:
  if lock_modal:save_home()
  else:close_modal()
 elif can_drive():show_pause()
 elif cinematic and cut_panel.visible:finish_cut()
 elif not running:get_tree().quit()
func _notification(what:int)->void:
 if not is_node_ready():return
 if what==NOTIFICATION_WM_GO_BACK_REQUEST:back()
 if what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_APPLICATION_FOCUS_IN:
  for player in tracks:player.stream_paused=false
  if cut_background:
   cut_background=false
   voice.stream_paused=false
   if cinematic and is_instance_valid(world):world.process_mode=Node.PROCESS_MODE_INHERIT
   if finale and is_instance_valid(council):council.process_mode=Node.PROCESS_MODE_INHERIT
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  for player in tracks:player.stream_paused=true
  drag_id=-99;dash.clear_input()
  if running:_diag("background")
  if running and cinematic:
   cut_background=true
   voice.stream_paused=true
   if is_instance_valid(world):world.process_mode=Node.PROCESS_MODE_DISABLED
   if is_instance_valid(council):council.process_mode=Node.PROCESS_MODE_DISABLED
  if running and not finale:save_game()
  if can_drive():show_pause()


const Gear=preload("res://game/Gear.gd")
var gear=Gear.new()
var bag={}
var claimed=false
var boss_hp=0
var nim_timer=0.0
var reward=0
var flash=0.0
var exit_button:Button
var shop_slot=0
var orbit=0.0
var tilt=0.0
var drag_id=-99
var drag_origin=Vector2.ZERO
var dragged=false
var tracks=[]
var score_ch=-1
var intensity=0.0
var music_gain=0.0

func make_controls():
 exit_button=button("Sortir",toggle_foot,48)
 exit_button.focus_mode=Control.FOCUS_NONE
 game_view.add_child(exit_button)
 exit_button.anchor_left=.74;exit_button.anchor_right=.97
 exit_button.anchor_top=1;exit_button.anchor_bottom=1
 exit_button.offset_top=-59;exit_button.offset_bottom=-11
 exit_button.hide()
 for i in 2:
  var player=AudioStreamPlayer.new();add_child(player);tracks.append(player)
  player.volume_db=-80

func soundtrack(dt):
 if not running:return
 if score_ch!=ch:
  score_ch=ch;intensity=0;music_gain=0
  for i in 2:
   var player=tracks[i];player.stop();player.volume_db=-80
   player.stream=_audio_clip("score/%02d_%d"%[ch+1,i],true)
   if player.stream:player.play()
 var tension=0.0
 if cinematic:tension=.76 if cut_kind in ["boss","council"] else .0
 elif sector==7 and at_finish():tension=1.0
 elif boost_time>0:tension=.68
 elif not mode_foot:
  var ev=first_event()
  if not ev.is_empty() and ev.d-d<25:tension=.48
 intensity=move_toward(intensity,tension,dt*1.35)
 var gain=float(settings.score)/100.0
 gain*=.1 if paused else .19 if cinematic else .48 if mode_foot else .84
 music_gain=lerpf(music_gain,gain,1-exp(-dt*(9 if gain<music_gain else 2)))
 for i in 2:
  tracks[i].volume_db=linear_to_db(maxf(.0001,music_gain*(intensity if i else 1-intensity)))

func inventory(data):
 var result={"weapon":0,"power":0,"shield":0,"paint":0,"outfit":0,"nim":0,"motor":0,"potions":0}
 var saved=data.get("gear",{})
 if saved is Dictionary:
  for key in result:
   result[key]=clampi(int(saved.get(key,0)),0,2 if key in ["weapon","outfit"] else 1 if key=="paint" else 3)
 return result

func show_shop():
 shop_slot=slot if running else Saves.latest()
 var m=open_modal("Boutique de Sillage")
 if shop_slot==0:
  m.add_child(label("Commence une partie pour gagner tes premières pièces.",18));return
 var data=Saves.load_slot(shop_slot)
 if not running:
  bag=inventory(data);coins=int(data.coins)
 var pending=running and phase=="pending"
 if pending:
  lock_modal=true;overlay.find_child("Close",true,false).hide()
  m.add_child(button("Retour au bilan",summary_screen))
 m.add_child(label("Partie %02d   ·   %d pièces"%[shop_slot,coins],21,GOLD))
 m.add_child(label("En main • "+Gear.NAMES[bag.weapon]+"   +"+str(bag.power),17))
 m.add_child(label("Le prochain coffre remplace ton arme. Les améliorations restent.",14,MUTED))
 for entry in [["potions","Potion automatique • +40 PV",30,3],["shield","Bouclier • absorbe un choc",40,3],["loot","Coffre surprise • arme + bonus",65,99],["power","Puissance des armes",95,3],["motor","Vitesse du wagon",90,3],["nim","Attaque de Nim",85,3],["paint","Livrée émeraude",160,1],["outfit","Écharpe puis casquette",120,2],["w0","Pistolet solaire",35,1],["w1","Épée des vents",45,1],["w2","Canon de givre",55,1]]:
  var key=entry[0]
  var level=int(bag.get(key,0))
  var price=int(entry[2])*(1 if key in ["potions","shield"] else level+1)
  var done=level>=entry[3] or key=="w"+str(bag.weapon)
  var title=entry[1]+("  %d/%d"%[level,entry[3]] if entry[3] in [2,3] else "")
  var b=button(title+("   ✓" if done else "   ·   %d"%price),purchase.bind(key,price),48)
  b.disabled=done or price>coins
  b.add_theme_font_size_override("font_size",14);m.add_child(b)
 if running and not pending:m.add_child(button("Atelier • blindage et énergie",show_workshop))
 m.add_child(button("Retour au bilan" if pending else "Fermer",summary_screen if pending else close_modal))

func purchase(key,price):
 if not paused or not overlay.visible or price>coins or price<=0:return
 var data=Saves.load_slot(shop_slot)
 if not running and (data.is_empty() or data.coins!=coins):return
 var old=bag.duplicate()
 if key.begins_with("w"):bag.weapon=int(key.substr(1))
 elif key=="loot":
  bag.weapon=(bag.weapon+int(world.junction.weapon_roll))%3
  var bonus="shield" if randi()%2==0 else "potions"
  if bag[bonus]>=3:bonus="shield" if bonus=="potions" else "potions"
  if bag[bonus]>=3:price-=20
  else:bag[bonus]+=1
 else:
  if bag[key]>= (1 if key=="paint" else 2 if key=="outfit" else 3):return
  bag[key]+=1
 coins-=price
 data.gear=bag;data.coins=coins
 var ok=save_game() if running else Saves.save(shop_slot,data)
 if not ok:
  coins+=price;bag=old;modal.add_child(label("Achat annulé • sauvegarde impossible",16,GOLD));return
 if running:gear.equip(bag)
 sfx("collect");show_shop()

func duel_max():return 188+ch*9
func boss_step(dt):
 if not can_drive() or boss_stage==3:return
 beat+=dt;nim_timer-=dt;flash=maxf(0,flash-dt)
 var cycle=3.45-.08*ch
 var remain=cycle-beat
 var boss=world.boss
 if boss_hp>0 and dash._pressed[2] and pulse<=0:attack()
 if nim_timer<=0 and boss_hp>0 and boss_hp>6+bag.nim*3 and energy>=15:
  nim_timer=3.0;energy-=15;world.nim_intercept(d+6)
  world.fire_at(boss.position+Vector3.UP*1.6);boss_hp-=6+bag.nim*3
 if boss_hp<=0:
  gear.arc.hide();gear.beam.hide();world.warp_ring.hide()
  boss_stage=3;boss_hp=0;victory_seen=false;beat=0;beat_ok=false;flash=0
  world.boss.position=world.position_at(world.total-9)+Vector3.UP*.13
  reward=60+ch*10;coins+=reward
  phase="complete" if ch==9 else "pending"
  sfx("impact");save_game();begin_cut("victory");return
 var dir=Vector3.BACK.rotated(Vector3.UP,world.heading_at(d))
 var home_pos=world.position_at(world.total-9)+Vector3.UP*.13
 boss.position=home_pos-dir*5.2*smoothstep(.72,1.0,beat/cycle)+world.right_at(d)*sin(beat*TAU/cycle)*.83
 gear.arc.visible=remain<1.17
 gear.arc.position=world.wagon.position+dir*(maxf(0,remain)*6)+Vector3.UP*.35
 gear.arc.rotation.y=world.heading_at(d)
 var pose="Stagger" if flash>0 else Film.THREATS[ch] if remain<1.17 else "Idle"
 world.play_animation(boss,"B%02d_"%(ch+1)+pose,pose=="Idle")
 if remain<=0:
  beat=0;boss.position=home_pos;gear.arc.hide()
  if jump_timer<=0:damage(13+ch)
  else:notify("Esquive !")
  save_game()

func shoot(target):
 pulse=Gear.RATE[bag.weapon]
 gear.shoot(target,bag.weapon);sfx("pulse",-6)
 world.burst(target,not settings.effects)
 if at_finish() and sector==7:
  boss_hp=maxi(0,boss_hp-roundi(Gear.POWER[bag.weapon]*(1+.17*bag.power)))
  flash=.14;world.impact(.12)
 

func orbit_event(ev):
 if ev.device==InputEvent.DEVICE_ID_EMULATION:return
 var touch=ev is InputEventScreenTouch or ev is InputEventScreenDrag
 var pointer=ev is InputEventMouseButton or ev is InputEventMouseMotion
 if not touch and not pointer:return
 var id=ev.index if touch else -1
 if ev is InputEventMouseButton and ev.button_index!=MOUSE_BUTTON_LEFT:return
 if ev is InputEventScreenTouch or ev is InputEventMouseButton:
  if ev.pressed:
   if drag_id!=-99 or not game_view.get_global_rect().has_point(ev.position):return
   if exit_button.visible and exit_button.get_global_rect().has_point(ev.position):return
   drag_id=id;drag_origin=ev.position;dragged=false
  elif id==drag_id:
   drag_id=-99
   if not dragged and ev.position.distance_to(drag_origin)<10 and not (touch and ev.canceled):show_pause()
 elif id==drag_id:
  if ev.position.distance_to(drag_origin)>9:dragged=true
  if dragged:
   orbit=wrapf(orbit-ev.relative.x*TAU/game_view.size.x,-PI,PI)
   tilt=clampf(tilt+ev.relative.y*.005,-.19,.67)
