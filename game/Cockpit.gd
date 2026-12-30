extends Control
## Portrait rail cockpit. All geometry is in the same design space as the hit tests.
signal track_requested(side:int)
signal jump_requested()
signal brake_requested()
signal attack_requested()
signal interact_requested()
signal context_requested()
signal exit_requested()

const NOMINAL_WIDTH := 540.0
const STICK := 4
const SWITCH_TOUCH := 5
const LEFT_AREA := Rect2(12,65,251,79)
const RIGHT_AREA := Rect2(277,65,251,79)
const NONE := -100
const MOUSE := -2
const LABELS := ["Sauter", "Freiner", "Attaquer", "Agir"]
const CREAM := Color("#fff1cf")
const GOLD := Color("#e8bf79")
const BRASS := Color("#92723f")
const LIGHT := Color("#accfc8")
const MINT := Color("#76f2d0")
const EDGE := Color("#04181d")
const FACES := [Color("#56d7bd"), Color("#ff9d76"), Color("#ceb0ff"), Color("#ffdc7f")]
const TINTS := [Color("#21605a"), Color("#773b32"), Color("#513964"), Color("#765424")]
const DARKS := [Color("#0d2f32"), Color("#351e23"), Color("#261d37"), Color("#352720")]
const DIRS := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
const ARROWS := [KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_W,KEY_D,KEY_S,KEY_A,KEY_Z,KEY_Q]
const ACT_KEYS := [KEY_SPACE,KEY_SHIFT,KEY_F,KEY_E]

var stick := Vector2.ZERO
var braking := false
var _enabled := true
var _fingers := {}
var _keys := {}
var _joy_keys := {}
var _joy_axis:=Vector2.ZERO
var _wide:=false
var _hud_x:=0.0
var _stick_id := NONE
var _axis := Vector2.ZERO
var _knob := Vector2.ZERO
var _bursts := [0.0,0.0,0.0,0.0]
var _pressed := [false,false,false,false]
var _data := {}
var _time := 0.0
var _redraw_elapsed:=0.0
var _pending_redraw:=false
var low_overhead:=false
var _s := 1.0
var _origin := Vector2.ZERO
var _height := 360.0
var _header := 126.0
var _base := Vector2(127,246)
var _pad_r := 93.0
var _button_r := 48.0
var _centres := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var _font: Font
var _strong: FontVariation
var _textures: Dictionary = {}
var _uv := PackedVector2Array()
var _unit_disc := PackedVector2Array()

func _ready() -> void:
 name = "Cockpit"
 mouse_filter = Control.MOUSE_FILTER_STOP
 focus_mode = Control.FOCUS_NONE
 clip_contents = true
 _font = ThemeDB.fallback_font
 _strong = FontVariation.new()
 _strong.base_font = _font
 _strong.variation_embolden = 0.64
 for i in 64:
  var dir := Vector2.from_angle(float(i)*TAU/64.0)
  _unit_disc.append(dir)
  _uv.append((Vector2.ONE + dir)*0.5)
 _textures["body"] = _gradient(["#122f35","#0a252b","#071b22","#041318"],[0.0,0.34,0.67,1.0])
 _textures["halo"] = _gradient(["#ffffffff","#ffffff79","#ffffff00"],[0.0,0.54,1.0],true)
 _textures["stick"] = _gradient(["#265659","#13383e","#092126","#081b22"],[0.0,0.38,0.78,1.0],true)
 _textures["thumb"] = _gradient(["#418780","#275c5a","#194343","#0c262c"],[0.0,0.41,0.78,1.0],true)
 for i in 4:
  _textures[i] = _gradient([TINTS[i].lightened(0.13),TINTS[i],DARKS[i],DARKS[i].darkened(0.30)],[0.0,0.30,0.84,1.0])
 Input.joy_connection_changed.connect(func(_device,connected):
  if not connected:clear_input())
 resized.connect(_layout)
 visibility_changed.connect(_check_visible)
 _layout()

func _gradient(palette:Array,stops:Array,radial:bool=false) -> GradientTexture2D:
 var g := Gradient.new()
 var colors := PackedColorArray()
 for value in palette:colors.append(Color(value) if value is String else value)
 g.colors = colors
 g.offsets = PackedFloat32Array(stops)
 var tex := GradientTexture2D.new()
 tex.gradient = g
 tex.width = 160 if radial else 4
 tex.height = 160
 tex.fill = GradientTexture2D.FILL_RADIAL if radial else GradientTexture2D.FILL_LINEAR
 tex.fill_from = Vector2(0.5,0.5) if radial else Vector2(0,0)
 tex.fill_to = Vector2(0.5,1.0) if radial else Vector2(0,1.0)
 return tex

func _layout() -> void:
 _wide=size.x>size.y*3.0
 if _wide:
  _s=maxf(.001,minf(size.x/1020.0,size.y/170.0))
  var width=size.x/_s
  _height=size.y/_s
  _origin=Vector2(0,(_height-170.0)*.5*_s)
  _hud_x=(width-540.0)*.5
  _base=Vector2(_hud_x*.50,85)
  _pad_r=68.0
  _button_r=38.0
  var left=_hud_x+540.0+(width-_hud_x-540.0)*.28
  var right=_hud_x+540.0+(width-_hud_x-540.0)*.75
  for i in 4:_centres[i]=Vector2(left if i%2==0 else right,43.0 if i<2 else 127.0)
  queue_redraw();return
 _hud_x=0.0
 _s = maxf(0.001,minf(size.x/NOMINAL_WIDTH,size.y/320.0))
 _height = size.y/_s
 _origin = Vector2((size.x - NOMINAL_WIDTH*_s)*0.5,0)
 _header = clampf(148.0+(_height-366.0)*0.07,145.0,158.0)
 var available := maxf(174.0,_height-_header)
 var cy := _header + available*0.49
 _base = Vector2(129,cy)
 _pad_r = minf(105.0,available*0.419)
 _button_r = minf(56.0,available*0.219)
 var spacing := minf(128.0,available*0.495)
 for i in 4:
  _centres[i] = Vector2(322.0 if i%2==0 else 456.0,cy+spacing*(-0.5 if i<2 else 0.5))
 queue_redraw()

func get_stick_center() -> Vector2:
 return get_global_transform_with_canvas()*(_origin+_base*_s)

func get_button_center(index:int) -> Vector2:
 if index < 0 or index >= 4:return Vector2(-1,-1)
 return get_global_transform_with_canvas()*(_origin+Vector2(_centres[index])*_s)

func set_input_enabled(value:bool) -> void:
 _enabled = value
 if not value:clear_input()

func _check_visible() -> void:
 if not is_visible_in_tree():clear_input()

func clear_input() -> void:
 _fingers.clear()
 _keys.clear()
 _joy_keys.clear();_joy_axis=Vector2.ZERO
 _stick_id = NONE
 _axis = Vector2.ZERO
 _knob = Vector2.ZERO
 stick = Vector2.ZERO
 braking = false
 for i in 4:
  _bursts[i] = 0.0
  _pressed[i] = false
 queue_redraw()

func _notification(what:int) -> void:
 if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
  clear_input()

func sync(data:Dictionary) -> void:
 var switched:bool=data.get("junction",false)!=_data.get("junction",false) or data.get("choice",0)!=_data.get("choice",0)
 _data = data.duplicate()
 if switched:queue_redraw()
 elif low_overhead:_pending_redraw=true
 else:queue_redraw()

func _key_held(key:int) -> bool:
 return _keys.has(key)

func _compute() -> void:
 var x := int(_key_held(KEY_RIGHT) or _key_held(KEY_D))-int(_key_held(KEY_LEFT) or _key_held(KEY_A) or _key_held(KEY_Q))
 var y := int(_key_held(KEY_DOWN) or _key_held(KEY_S))-int(_key_held(KEY_UP) or _key_held(KEY_W) or _key_held(KEY_Z))
 x+=int(_joy_keys.has(JOY_BUTTON_DPAD_RIGHT))-int(_joy_keys.has(JOY_BUTTON_DPAD_LEFT))
 y+=int(_joy_keys.has(JOY_BUTTON_DPAD_DOWN))-int(_joy_keys.has(JOY_BUTTON_DPAD_UP))
 stick = _axis if _stick_id!=NONE else (Vector2(x,y)+_joy_axis).limit_length(1.0)
 var held := _fingers.values()
 for i in 4:_pressed[i] = held.has(i) or _key_held(ACT_KEYS[i]) or _joy_keys.has([JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y][i])
 braking = _pressed[1] or ((_keys.has(KEY_DOWN) or _joy_keys.has(JOY_BUTTON_DPAD_DOWN)) and not _data.get("foot",false))
 queue_redraw()

func _trigger(i:int) -> void:
 _bursts[i] = 1.0
 match i:
  0:jump_requested.emit()
  1:brake_requested.emit()
  2:attack_requested.emit()
  3:interact_requested.emit()

func _handle_key(event:InputEventKey) -> bool:
 var k := int(event.keycode)
 if k==0:k=int(event.physical_keycode)
 if k in [KEY_ENTER,KEY_KP_ENTER]:
  if event.pressed and not event.echo:context_requested.emit()
  return true
 if k==KEY_TAB:
  if event.pressed and not event.echo:exit_requested.emit()
  return true
 var action := ACT_KEYS.find(k)
 if action<0 and not ARROWS.has(k):return false
 if event.echo:return true
 var newly_pressed := event.pressed and not _key_held(k)
 if event.pressed:_keys[k]=true
 else:_keys.erase(k)
 _compute()
 if action>=0 and newly_pressed:_trigger(action)
 if newly_pressed and not _data.get("foot",false) and k==KEY_UP:_trigger(0)
 if newly_pressed and not _data.get("foot",false) and k==KEY_DOWN:_trigger(1)
 if newly_pressed and k in [KEY_LEFT,KEY_A,KEY_Q,KEY_RIGHT,KEY_D] and _data.get("junction",false):
  track_requested.emit(1 if k in [KEY_LEFT,KEY_A,KEY_Q] else -1)
 return true

func _handle_joy(event:InputEventJoypadButton)->bool:
 var idx=int(event.button_index)
 var supported=[JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_LEFT_STICK]
 if idx not in supported:return false
 var fresh=event.pressed and not _joy_keys.has(idx)
 if event.pressed:_joy_keys[idx]=true
 else:_joy_keys.erase(idx)
 _compute()
 if fresh:
  var action=[JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y].find(idx)
  if action>=0:_trigger(action)
  if idx==JOY_BUTTON_LEFT_STICK:exit_requested.emit()
  if idx in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT] and _data.get("junction",false):track_requested.emit(1 if idx==JOY_BUTTON_DPAD_LEFT else -1)
  if not _data.get("foot",false) and idx==JOY_BUTTON_DPAD_UP:_trigger(0)
  if not _data.get("foot",false) and idx==JOY_BUTTON_DPAD_DOWN:_trigger(1)
 return true

func _joy_motion(event:InputEventJoypadMotion)->bool:
 if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:return false
 var old=_joy_axis.x
 var val=0.0 if absf(event.axis_value)<.2 else event.axis_value
 if event.axis==JOY_AXIS_LEFT_X:_joy_axis.x=val
 else:_joy_axis.y=val
 _compute()
 if _data.get("junction",false) and absf(_joy_axis.x)>=.38 and (absf(old)<.38 or old*_joy_axis.x<0):track_requested.emit(1 if _joy_axis.x<0 else -1)
 return true

func _move_stick(p:Vector2) -> void:
 var v := (p-_base)/maxf(1.0,_pad_r*0.55)
 var magnitude := clampf((v.length()-0.115)/0.885,0.0,1.0)
 var old:=_axis.x
 _axis = v.normalized()*magnitude
 _compute()
 # Même un geste relâché entre deux images est pris en compte.
 if _data.get("junction",false) and absf(_axis.x)>=.38 and (absf(old)<.38 or old*_axis.x<0):
  track_requested.emit(1 if _axis.x<0 else -1)

func _touch_down(id:int, p:Vector2) -> bool:
 if _fingers.has(id):return true
 var hp=p-Vector2(_hud_x,0)
 if _data.get("junction",false) and (LEFT_AREA.has_point(hp) or RIGHT_AREA.has_point(hp)):
  _fingers[id]=SWITCH_TOUCH
  track_requested.emit(1 if LEFT_AREA.has_point(hp) else -1)
  return true
 if _stick_id==NONE and p.distance_to(_base)<=_pad_r*1.14:
  _stick_id=id
  _fingers[id]=STICK
  _move_stick(p)
  return true
 var closest := -1
 var distance := _button_r*1.14
 for i in 4:
  var r := p.distance_to(_centres[i])
  if r<=distance:
   closest=i
   distance=r
 if closest<0:return false
 _fingers[id]=closest
 _compute()
 _trigger(closest)
 return true

func _release(id:int) -> bool:
 if not _fingers.has(id):return false
 _fingers.erase(id)
 if _stick_id==id:
  _stick_id=NONE
  _axis=Vector2.ZERO
 _compute()
 return true

func _pointer_pos(view_pos:Vector2) -> Vector2:
 return ((get_global_transform_with_canvas().affine_inverse()*view_pos)-_origin)/_s

func _input(event:InputEvent) -> void:
 if not _enabled or not is_visible_in_tree():return
 var used := false
 if event is InputEventScreenTouch:
  if event.pressed and not event.canceled:used=_touch_down(event.index,_pointer_pos(event.position))
  else:used=_release(event.index)
 elif event is InputEventScreenDrag:
  used = _fingers.has(event.index)
  if event.index==_stick_id:_move_stick(_pointer_pos(event.position))
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
  if event.pressed:used=_touch_down(MOUSE,_pointer_pos(event.position))
  else:used=_release(MOUSE)
 elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
  if _stick_id==MOUSE:
   used=true
   _move_stick(_pointer_pos(event.position))
 elif event is InputEventKey:used=_handle_key(event)
 elif event is InputEventJoypadButton:used=_handle_joy(event)
 elif event is InputEventJoypadMotion:used=_joy_motion(event)
 if used:get_viewport().set_input_as_handled()

func _process(dt:float) -> void:
 if not is_visible_in_tree() or not _enabled:return
 _time+=dt
 var dirty := bool(_data.get("action_ready",false))
 if _knob.distance_squared_to(stick)>0.00001:
  _knob=_knob.lerp(stick,1.0-exp(-dt*26.0))
  dirty=true
 for i in 4:
  if _bursts[i]>0.0:
   _bursts[i]=maxf(0.0,float(_bursts[i])-dt*4.4)
   dirty=true
 if low_overhead:
  _redraw_elapsed+=dt
  _pending_redraw=_pending_redraw or dirty
  if _pending_redraw and _redraw_elapsed>=0.075:
   _redraw_elapsed=0.0;_pending_redraw=false;queue_redraw()
 elif dirty:queue_redraw()

func _disc(c:Vector2,r:float,tex:Texture2D) -> void:
 var pos := PackedVector2Array()
 for u in _unit_disc:pos.append(c+u*r)
 draw_colored_polygon(pos,Color.WHITE,_uv,tex)

func _glow(c:Vector2,r:float,color:Color) -> void:
 draw_texture_rect(_textures["halo"],Rect2(c-Vector2.ONE*r,Vector2.ONE*2.0*r),false,color)

func _circle(c:Vector2,r:float,color:Color,w:float=1.0) -> void:
 draw_arc(c,r,0.0,TAU,82,color,w,true)

func _arc(c:Vector2,r:float,start:float,finish:float,color:Color,w:float=1.0) -> void:
 draw_arc(c,r,deg_to_rad(start),deg_to_rad(finish),42,color,w,true)

func _poly(c:Vector2,pts:Array,color:Color,k:float=1.0) -> void:
 var poly := PackedVector2Array()
 for point in pts:poly.append(c+Vector2(point)*k)
 draw_colored_polygon(poly,color)

func _line(c:Vector2,pts:Array,color:Color,w:float=2.0,k:float=1.0) -> void:
 var poly := PackedVector2Array()
 for point in pts:poly.append(c+Vector2(point)*k)
 draw_polyline(poly,color,w*k,true)

func _diamond(c:Vector2,x:float,y:float,col:Color) -> void:
 _poly(c,[Vector2(-x,0),Vector2(0,-y),Vector2(x,0),Vector2(0,y)],col)

func _star(c:Vector2,k:float,col:Color) -> void:
 _poly(c,[Vector2(0,-1),Vector2(0.23,-0.23),Vector2(0.83,0),Vector2(0.23,0.23),Vector2(0,1),Vector2(-0.23,0.23),Vector2(-0.83,0),Vector2(-0.23,-0.23)],col,k)

func _text(value:String,center:Vector2,width:float,fs:int,col:Color=CREAM,bold:bool=false,align:int=HORIZONTAL_ALIGNMENT_LEFT,minimum:int=11) -> void:
 var font:Font = _strong if bold else _font
 var str_out := value.replace("\n"," ").strip_edges()
 var length := font.get_string_size(str_out,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 while length>width and fs>minimum:
  fs-=1
  length=font.get_string_size(str_out,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 if length>width:
  var low := 0
  var high := str_out.length()
  while low<high:
   var mid := ceili((low+high)*0.5)
   if font.get_string_size(str_out.left(mid)+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<=width:low=mid
   else:high=mid-1
  str_out=str_out.left(low)+"…"
 var start := center+Vector2(0,(font.get_ascent(fs)-font.get_descent(fs))*0.5)
 if align==HORIZONTAL_ALIGNMENT_CENTER:start.x-=width*0.5
 elif align==HORIZONTAL_ALIGNMENT_RIGHT:start.x-=width
 draw_string(font,start.round(),str_out,align,width,fs,col)

func _pill(x:float,y:float,w:float,h:float,fg:Color) -> void:
 if w<0.7:return
 var r:=minf(w,h)*0.5
 if w>h:draw_rect(Rect2(x+r,y-h*0.5,w-r*2.0,h),fg)
 draw_circle(Vector2(x+r,y),r,fg,true,-1,true)
 draw_circle(Vector2(x+w-r,y),r,fg,true,-1,true)

func _meter(y:float,label:String,value:float,fg:Color) -> void:
 var c:=Vector2(26,y)
 if label=="Kovi":
  _poly(c,[Vector2(0,7),Vector2(-7,0),Vector2(-7,-3),Vector2(-5,-5),Vector2(-2,-5),Vector2(0,-3),Vector2(2,-5),Vector2(5,-5),Vector2(7,-3),Vector2(7,0)],fg,1.08)
 else:
  _star(c,9.5,fg)
  _star(c+Vector2(6,-6),3.0,CREAM)
 _text(label,Vector2(42,y),48,14,CREAM,true)
 _pill(88,y,185,13,Color("#4a5e58"))
 _pill(89,y,183,11,Color("#06171b"))
 var w := 181.0*clampf(value*0.01,0.0,1.0)
 _pill(90,y,w,8,fg.darkened(0.21))
 _pill(90,y-0.8,w,6.3,fg)
 _pill(92,y-2.0,w-4,1.25,fg.lightened(0.46))
 for i in range(1,4):
  var x:=90.0+45.25*i
  draw_line(Vector2(x,y-4),Vector2(x,y+4),Color("#0923266a"),1.0,true)

func _track_button(rect:Rect2,side:int)->void:
 var chosen:=int(_data.get("choice",0))==side
 var mint:=side!=int(_data.get("treasure_side",-1))
 var accent:=MINT if mint else Color("#ffcf72")
 var ink:=EDGE if chosen else accent
 var c:=rect.get_center()
 var bg:=Color("#134443") if mint else Color("#49351f")
 _pill(rect.position.x,c.y,rect.size.x,rect.size.y,CREAM if chosen else accent)
 _pill(rect.position.x+2.5,c.y,rect.size.x-5,rect.size.y-5,accent if chosen else bg)
 var head:=c-Vector2(87*side,0)
 var dir:=Vector2(-side,0)
 draw_line(head-dir*14,head+dir*14,ink,5.0,true)
 draw_polyline(PackedVector2Array([head+Vector2(0,-14),head+dir*14,head+Vector2(0,14)]),ink,5.0,true)
 var title_pos:=c+Vector2(side*17,-13)
 _text("GAUCHE" if side==1 else "DROITE",title_pos,171,24,ink,true,HORIZONTAL_ALIGNMENT_CENTER)
 _text(str(_data.get("left_reward" if side==1 else "right_reward","Voie libre")),title_pos+Vector2(0,28),173,19,EDGE if chosen else CREAM,false,HORIZONTAL_ALIGNMENT_CENTER)

func _status() -> void:
 _meter(18,"Kovi",float(_data.get("hp",100)),Color("#7af0b2"))
 _meter(40,"Nim",float(_data.get("energy",100)),Color("#cbadff"))
 for x in [295,425]:
  draw_line(Vector2(x,13),Vector2(x,46),Color("#82a6a55a"),1.0,true)
 if _data.get("junction",false):
  _text("Nim : "+("gauche" if int(_data.get("advice",1))==1 else "droite") if int(_data.get("choice",0))==0 else str(_data.objective),Vector2(359,29),121,17,CREAM,true,HORIZONTAL_ALIGNMENT_CENTER,13)
 elif bool(_data.get("foot",false)):
  _text("À pied",Vector2(360,29),113,22,CREAM,true,HORIZONTAL_ALIGNMENT_CENTER)
 else:
  _text(str(roundi(float(_data.get("speed",0.0)))),Vector2(362,28),58,30,MINT if float(_data.get("boost",0.0))>0 else CREAM,true,HORIZONTAL_ALIGNMENT_RIGHT)
  _text("km/h",Vector2(368,32),50,15,LIGHT,false)
 var coin:=Vector2(451,29)
 draw_circle(coin,12,Color("#99632c"),true,-1,true)
 _circle(coin,10.5,Color("#ffdd8a"),2.4)
 _diamond(coin,5.0,7.0,Color("#ffe6a1"))
 _diamond(coin,2.1,3.8,Color("#99632c"))
 _text(str(int(_data.get("coins",0))),Vector2(470,29),57,19,CREAM,true)
 var top:=57.0
 var circuit:=clampi(int(_data.get("sector",1)),1,8)
 for i in 8:
  var x:=15.0+64.0*i
  var progress:=clampf(float(_data.get("leg_progress",0)),0,1) if i==circuit-1 else (1.0 if i<circuit-1 else 0.0)
  _pill(x,top,58,4,Color("#385d60"))
  _pill(x,top,58*progress,4,MINT)
  if i==circuit-1:_diamond(Vector2(x+58*progress,top),4.0,5.0,CREAM)
 _diamond(Vector2(525,top),5.0,6.0,Color("#ffb26b"))
 if _data.get("junction",false):
  _track_button(LEFT_AREA,1)
  _track_button(RIGHT_AREA,-1)
  return
 _text(str(_data.get("weapon","Gardien")),Vector2(18,73),220,15,Color("#ffcf8b"),true)
 if _data.get("duel",false):
  draw_rect(Rect2(250,66,270,13),Color("#622b37"))
  draw_rect(Rect2(250,66,270*float(_data.enemy_hp),13),Color("#ff7659"))
 else:_text(("Boss à %.2f km"%float(_data.get("boss_km",0))).replace(".",","),Vector2(522,73),185,19,CREAM,true,HORIZONTAL_ALIGNMENT_RIGHT)
 _text("CH. %02d   ·   %s"%[int(_data.get("chapter",1)),str(_data.get("place",_data.get("title","")))],Vector2(18,96),370,14,GOLD,true)
 _text("Circuit %d/8"%circuit,Vector2(522,96),128,17,MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
 _text(str(_data.get("objective","")),Vector2(18,117),504,19,CREAM,true,HORIZONTAL_ALIGNMENT_LEFT,14)
 _text(str(_data.get("hint","")),Vector2(18,138),504,15,MINT if bool(_data.get("action_ready",false)) else LIGHT,false,HORIZONTAL_ALIGNMENT_LEFT,12)

func _compass() -> void:
 var c:=_base
 var r:=_pad_r
 draw_circle(c+Vector2(0,4),r+4,Color("#031115"),true,-1,true)
 _disc(c,r,_textures["stick"])
 _circle(c,r,Color("#61918a"),1.7)
 _circle(c,r-5.0,Color("#2d625f"),1.1)
 _arc(c,r-1.0,193.0,346.0,Color("#9ad6bf"),1.7)
 _circle(c,r*0.65,Color("#51746e88"),1.2)
 _circle(c,r*0.5,Color("#54877e62"),1.0)
 for i in 4:
  var dir:Vector2=DIRS[i]
  var side:=dir.orthogonal()
  var power:=clampf(stick.dot(dir),0.0,1.0)
  var tint:=Color("#7db7ab").lerp(Color("#aeffda"),power)
  var delta:=90.0*float(i)-90.0
  _arc(c,r-5.0,delta-17.0,delta+17.0,tint,2.5+power*1.5)
  var a:=c+dir*(r*0.805)
  if power>0.15:_glow(a,25.0,Color(MINT,power*0.42))
  var unit:=r/98.0
  var pts:=PackedVector2Array()
  for v in [Vector2(-12,-7),Vector2(0,7),Vector2(12,-7),Vector2(0,-2)]:
   pts.append(a+(dir*v.y+side*v.x)*unit)
  draw_colored_polygon(pts,tint)
  var diagonal:=dir.rotated(PI*0.25)
  var shade:=Color("#b69867")
  _diamond(c+diagonal*r*0.885,2.2,2.2,shade)
 var actual:=c+_knob*r*0.525
 var k:=r*0.40
 _glow(actual,k+17.0,Color(0.22,0.92,0.78,0.16+0.20*stick.length()))
 draw_circle(actual+Vector2(0,3),k+2.7,Color("#031317"),true,-1,true)
 _disc(actual,k,_textures["thumb"])
 _circle(actual,k,Color("#82beb0"),2.0)
 _arc(actual,k-2.0,203.0,322.0,Color("#d1ffd8"),1.3)
 _circle(actual,k-5.5,Color("#539489aa"),1.2)
 _line(actual,[Vector2(0,-14),Vector2(8,0),Vector2(0,14),Vector2(-8,0),Vector2(0,-14)],MINT,2.1,k/40.0)
 _diamond(actual,3.2,6.8,CREAM)

func _icon(index:int,c:Vector2,k:float,ink:Color) -> void:
 match index:
  0:
   # Jump spring and rising arrow.
   _poly(c,[Vector2(0,-19),Vector2(17,-2),Vector2(8,-2),Vector2(8,8),Vector2(-8,8),Vector2(-8,-2),Vector2(-17,-2)],ink,k)
   _line(c,[Vector2(-17,10),Vector2(-10,14),Vector2(0,16),Vector2(10,14),Vector2(17,10)],ink,3.1,k)
  1:
   # Brake disc and calipers.
   _circle(c,13.2*k,ink,3.0*k)
   _arc(c,19.5*k,138.0,222.0,ink,3.0*k)
   _arc(c,19.5*k,-42.0,42.0,ink,3.0*k)
   for x in [-3.6,3.6]:
    _line(c,[Vector2(x,-6),Vector2(x,6)],ink,4.3,k)
  2:
   # A single sabre and the glint that marks Nim's strike.
   _poly(c,[Vector2(-11,5),Vector2(9,-15),Vector2(20,-19),Vector2(16,-8),Vector2(-4,12)],ink,k)
   _line(c,[Vector2(-16,1),Vector2(0,17)],ink,4.0,k)
   _line(c,[Vector2(-9,9),Vector2(-17,17)],ink,5.0,k)
   _line(c,[Vector2(-19,14),Vector2(-14,19)],ink,3.6,k)
   _star(c+Vector2(-12,-10)*k,6.8*k,ink)
   _star(c+Vector2(12,9)*k,4.2*k,ink)
  3:
   # Raised hand, four fingers and a thumb.
   for f in [Vector3(-8,-10,7),Vector3(-2,-15,7),Vector3(4,-13,7),Vector3(10,-8,6)]:
    _line(c,[Vector2(f.x,f.y),Vector2(f.x,f.z)],ink,4.8,k)
    draw_circle(c+Vector2(f.x,f.y)*k,2.4*k,ink,true,-1,true)
   _poly(c,[Vector2(-10,0),Vector2(12,0),Vector2(12,7),Vector2(7,14),Vector2(-7,14),Vector2(-18,1),Vector2(-18,-3),Vector2(-15,-4),Vector2(-10,1)],ink,k)
   _line(c,[Vector2(-7,18),Vector2(7,18)],ink,3.0,k)
   _star(c+Vector2(15,-13)*k,5.4*k,ink)

func _button(i:int) -> void:
 var c:Vector2=_centres[i]
 var accent:Color=FACES[i]
 var ready:=i==int(_data.get("action_index",3)) and bool(_data.get("action_ready",false))
 var hold:=bool(_pressed[i])
 var burst:=float(_bursts[i])
 var pulse:=0.5+0.5*sin(_time*5.7) if ready else 0.0
 var r:=_button_r*(0.952 if hold else 1.0)
 var k:=r/51.0
 var ink:=CREAM.lerp(accent,0.20)
 var rim:=GOLD.lightened(0.32) if hold or ready else Color("#bc9a65")
 if hold or ready or burst>0.0:
  _glow(c,r*1.35,Color(accent,0.30+0.42*maxf(burst,pulse)))
 draw_circle(c+Vector2(0,3),r+2,Color("#030f14"),true,-1,true)
 _disc(c,r,_textures[i])
 if burst>0:
  draw_circle(c,r-3,Color(accent,burst*0.20),true,-1,true)
  _circle(c,r+1.0+(1.0-burst)*6,Color(accent,burst*0.71),1.8)
 if hold:draw_circle(c,r-3,Color(accent,0.22),true,-1,true)
 _circle(c,r,rim,1.85+1.3*pulse)
 _arc(c,r-0.3,212.0,327.0,Color("#ffe6b4"),1.8)
 _circle(c,r-4.2,Color(accent,0.49),1.0)
 _arc(c,r-4.5,51.0,129.0,accent,2.0)
 _diamond(c+Vector2(0,-r),3.3,3.2,accent)
 var cooldown:=clampf(float(_data.get("cooldown",0.0)),0.0,1.0)
 if i==2 and cooldown>0.0:
  _arc(c,r-4.2,-90.0,270.0,Color("#201824"),3.3)
  _arc(c,r-4.2,-90.0,270.0-360.0*cooldown,accent,3.3)
  ink=ink.darkened(0.33)
 var icon_pos:=c+Vector2(0,-10.0*k)
 _icon(i,icon_pos+Vector2(0,1.7),0.90*k,Color("#040e156f"))
 _icon(i,icon_pos,0.90*k,ink)
 _text(LABELS[i],c+Vector2(0,18.3*k),r*1.66,clampi(roundi(15.5*k),14,17),CREAM,true,HORIZONTAL_ALIGNMENT_CENTER,12)

func _draw() -> void:
 if not is_node_ready() or size.x<1 or size.y<1:return
 draw_texture_rect(_textures["body"],Rect2(Vector2.ZERO,size),false)
 draw_line(Vector2.ZERO,Vector2(size.x,0),GOLD,3.0)
 draw_set_transform(_origin,0,Vector2.ONE*_s)
 if _wide:draw_set_transform(_origin+Vector2(_hud_x*_s,0),0,Vector2.ONE*_s)
 _status()
 draw_set_transform(_origin,0,Vector2.ONE*_s)
 _compass()
 for i in 4:_button(i)
 draw_set_transform(Vector2.ZERO)
