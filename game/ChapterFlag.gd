extends Control
## Cérémonie d'entrée, indépendante du déroulement du chapitre.
## La vue 3D continue à vivre sous la bannière. Aucun contrôle n'est capturé.
signal finished
signal narration_cue(ch:int, line:String)

const DURATION := 5.2
const CUE := 1.52
const W := 462.0
const H := 276.0
const GOLD := Color("#f0c16e")
const BONE := Color("#fff1c6")
const JADE := Color("#8af6d0")
const CENTRE := 231.0
const POST := 32.0
const LEFT := 48.0
const SILK_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform float wind = 0.0;
uniform float gust = 0.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
 vec2 uv = UV * vec2(492.0,332.0) - vec2(14.0,28.0);
 uv /= vec2(462.0,276.0);
 float u = uv.x;
 float v = uv.y;
 float a = u*10.4 - wind*3.1 + v*.54;
 float b = u*19.4 - wind*4.3 + v*1.1;
 float sway = u * (1.0+gust*.58);
 float flutter = 8.0*sin(a) + 2.45*sin(b) + 5.0*sin(3.8*u - wind*1.9);
 uv.y += (sway*flutter - 6.0*sin(3.14*u)) / 276.0;
 uv.x += .009*sway*sin(4.0*v + 5.3*u - wind*2.7) + .002*sway*cos(b);
 float mask = step(0.0,uv.x)*step(uv.x,1.0)*step(0.0,uv.y)*step(uv.y,1.0);
 vec4 texel = texture(TEXTURE,uv);
 float crease = sin(a)*.12 + sin(b)*.078 + .035*sin(40.0*u - wind*5.0 + v*1.8);
 float gold = pow(max(0.0,cos(a*.93+.6)),8.0)*.05;
 float nap = .988 + .012*cos(uv.y*930.0)*cos(uv.x*1450.0);
 texel.rgb = texel.rgb * (1.0+crease)*nap + vec3(.80,.89,.73)*gold;
 texel.a *= mask;
 COLOR = texel * tint;
}
"""

var _ch := 0
var _title := ""
var _t := 0.0
var _active := false
var _spoken := false
var _sheet:SubViewport
var _paint:Control
var _cloth:TextureRect
var _front:Control
var _sm:ShaderMaterial
var _heading:SystemFont
var _small:SystemFont
var _glint:GradientTexture2D
var _metal:GradientTexture2D
var _cloth_base:GradientTexture2D
var _size_factor:=1.0
var _fly_y:=0.0

func _ready()->void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 _heading=_typeface(["Noto Serif","DejaVu Serif","serif"],700)
 _small=_typeface(["Noto Sans","DejaVu Sans","sans-serif"],700)
 _glint=_gradient(["#ffffffff","#ffffff84","#ffffff21","#ffffff00"],[0.0,0.19,0.52,1.0],true)
 _metal=_gradient(["#784526","#cb8847","#ffe7a7","#f7c264","#9c612b","#724024"],[0.0,0.14,0.37,0.55,0.78,1.0])
 _cloth_base=_gradient(["#07343a","#0b564f","#072e34","#061e2b"],[0.0,0.22,0.68,1.0],false,true)
 _sheet=SubViewport.new();_sheet.size=Vector2i(924,552);_sheet.transparent_bg=true
 _sheet.disable_3d=true;_sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
 _sheet.gui_disable_input=true;_sheet.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
 add_child(_sheet)
 _paint=Control.new();_paint.size=Vector2(W,H);_paint.scale=Vector2.ONE*2.0;_paint.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _sheet.add_child(_paint);_paint.draw.connect(_embroidery)
 _cloth=TextureRect.new();_cloth.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _cloth.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 _cloth.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 _cloth.texture=_sheet.get_texture();_cloth.size=Vector2(492,332)
 var shader:=Shader.new();shader.code=SILK_SHADER
 _sm=ShaderMaterial.new();_sm.shader=shader;_cloth.material=_sm
 add_child(_cloth)
 _front=Control.new();_front.mouse_filter=Control.MOUSE_FILTER_IGNORE;_front.size=Vector2(540,370)
 _front.draw.connect(_inscription);add_child(_front)
 visible=_active;set_process(_active)
 if _active:_prepare()

func start(ch:int,title:String)->void:
 _ch=clampi(ch,0,9);_title=title.strip_edges();_t=0.0;_spoken=false
 _active=true;show();set_process(true)
 if is_node_ready():_prepare()

func _prepare()->void:
 _sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
 _paint.queue_redraw()
 _position_flag()

func skip()->void:
 if not _active:return
 _active=false;hide();set_process(false)
 finished.emit()

func _process(dt:float)->void:
 if not _active:return
 _t+=dt
 if not _spoken and _t>=CUE:
  _spoken=true
  narration_cue.emit(_ch,"Chapitre %d. %s."%[_ch+1,_title])
 if _t>=DURATION:
  skip();return
 _position_flag()

func _position_flag()->void:
 _size_factor=minf(size.x/540.0,size.y/830.0)
 if _size_factor<=0:return
 var s:=_size_factor
 var fly:=1.0-pow(1.0-clampf(_t/1.26,0.0,1.0),3.0)
 var lift:=sin(clampf((_t-0.64)/0.67,0.0,1.0)*PI)*10.0
 var fade:=smoothstep(4.5,DURATION,_t)
 _fly_y=lerpf(size.y+10.0*s,size.y*.185,fly)-(lift+fade*45.0)*s
 _fly_y+=sin(_t*2.05)*1.6*s
 var center:=(size.x-540.0*s)*.5
 var peak:=Vector2(center,_fly_y)
 _cloth.position=peak+Vector2(LEFT-14.0,-28.0)*s;_cloth.scale=Vector2.ONE*s
 _front.position=peak;_front.scale=Vector2.ONE*s
 _sm.set_shader_parameter("wind",_t)
 _sm.set_shader_parameter("gust",1.0-smoothstep(0.0,1.8,_t))
 modulate.a=smoothstep(.02,.38,_t)*(1.0-fade)
 queue_redraw();_front.queue_redraw()

func _typeface(names:Array,weight:int)->SystemFont:
 var f:=SystemFont.new();f.font_names=PackedStringArray(names);f.font_weight=weight
 f.fallbacks=[ThemeDB.fallback_font]
 return f

func _gradient(palette:Array,stops:Array,radial:bool=false,vertical:bool=false)->GradientTexture2D:
 var texture:=GradientTexture2D.new();var colors:=PackedColorArray()
 for val in palette:colors.append(Color(val))
 var g:=Gradient.new();g.colors=colors;g.offsets=PackedFloat32Array(stops)
 texture.gradient=g;texture.width=128;texture.height=128
 if radial:
  texture.fill=GradientTexture2D.FILL_RADIAL
  texture.fill_from=Vector2(.5,.5);texture.fill_to=Vector2(1,.5)
 else:
  texture.fill_from=Vector2.ZERO;texture.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
 return texture

func _light(c:Control,p:Vector2,r:float,hue:Color)->void:
 c.draw_texture_rect(_glint,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.0),false,hue)

func _diamond(c:Control,p:Vector2,rx:float,ry:float,hue:Color)->void:
 var pts:=PackedVector2Array([p+Vector2.UP*ry,p+Vector2.RIGHT*rx,p+Vector2.DOWN*ry,p+Vector2.LEFT*rx])
 c.draw_colored_polygon(pts,hue)

func _star(c:Control,p:Vector2,r:float,hue:Color,w:float=0.74)->void:
 var poly:=PackedVector2Array()
 for i in range(16):
  var a:=float(i)*PI/8.0
  var radius:=r*(1.0 if i%4==0 else .49 if i%2==0 else .22)
  poly.append(p+Vector2(cos(a)*w,sin(a))*radius)
 c.draw_colored_polygon(poly,hue)

func _line(c:Control,v:Array,hue:Color,thick:float)->void:
 c.draw_polyline(PackedVector2Array(v),hue,thick,true)

func _forest(c:Control)->void:
 var rng:=RandomNumberGenerator.new();rng.seed=15878+_ch*791
 for j in range(3):
  var points:=PackedVector2Array([Vector2(0,H)])
  for i in range(43):
   var u:=i/42.0
   var y:=188.0+j*14.0+35.0*sin(PI*u)+rng.randf_range(-6.0,5.0)+12.0*sin(u*15+j*6.86)
   points.append(Vector2(u*W,y))
  points.append(Vector2(W,H))
  c.draw_colored_polygon(points,[Color("#20625978"),Color("#0c4545b5"),Color("#082c32ef")][j])
 for i in range(52):
  var x:=rng.randf_range(0,W)
  var low:=1.0-minf(1.0,absf(x-CENTRE)/CENTRE)
  var y:=rng.randf_range(244,272)+low*4.0
  var h:=rng.randf_range(20.0,58.0)*(1.0-.73*low)
  for k in range(3):
   var wing:=h*(.15+.035*k)
   var crown:=Vector2(x,y-h+h*.2*k)
   c.draw_colored_polygon(PackedVector2Array([crown,crown+Vector2(wing,h*.52),crown+Vector2(-wing,h*.52)]),Color("#061f28"))
 # Embroidered rails, narrowing at the horizon.
 for side in [-1,1]:
  _line(c,[Vector2(CENTRE+side*2,216),Vector2(CENTRE+side*43,276)],Color("#9aab87"),2.5)
  _line(c,[Vector2(CENTRE+side*3.5,216),Vector2(CENTRE+side*54,276)],Color("#b2bc8766"),1.0)
 for n in range(9):
  var v:=pow(float(n)/8.0,2.0)
  var y:=217.0+59*v;var width:=4.0+50*v
  c.draw_line(Vector2(CENTRE-width,y),Vector2(CENTRE+width,y),Color("#dabe8577"),.65+2.35*v,true)

func _embroidery()->void:
 var c:=_paint
 c.draw_texture_rect(_cloth_base,Rect2(0,0,W,H),false)
 _light(c,Vector2(CENTRE,49),198,Color("#42b5915a"))
 _forest(c)
 for i in range(12):
  var x:=float(i)*40.0
  c.draw_line(Vector2(x,0),Vector2(x+2,H),Color("#6fecd00a"),1,true)
 for i in range(87):
  var point:=Vector2(18+fmod(i*71.36,424.0),16+fmod(i*37.31,190.0))
  c.draw_circle(point,.4+fmod(i*1.27,1.0),Color("#fff7ba50"),true,-1,true)
 for m in [2,6,12]:
  var ink:=GOLD if m==6 else Color("#dcaf6399")
  c.draw_rect(Rect2(m,m,W-2*m,H-2*m),ink,false,2.5 if m==6 else .9,true)
 for sx in [-1,1]:
  for sy in [-1,1]:
   var p:=Vector2(13 if sx==1 else W-13,13 if sy==1 else H-13)
   _line(c,[p+Vector2(0,39*sy),p+Vector2(sx*9,26*sy),p+Vector2(9*sx,9*sy),p+Vector2(26*sx,9*sy),p+Vector2(39*sx,0)],GOLD,1.45)
   _diamond(c,p+Vector2(sx*16,16*sy),3.3,3.8,GOLD)
   var angle:=atan2(sy,sx)
   c.draw_arc(p,30.0,angle-PI*.25,angle+PI*.25,28,Color("#f7d88e66"),.7,true)
  for j in range(19):
   var point:=Vector2(9.0 if sx==1 else W-9,43+j*10.5)
   c.draw_line(point,point+Vector2.DOWN*3.5,Color("#ffdd96b0"),.8)
 # Golden winged compass and twin railway ribbons.
 var hub:=Vector2(CENTRE,63)
 _light(c,hub,68,Color("#7affcf85"))
 for side in [-1,1]:
  for j in range(3):
   var p:=hub+Vector2(side*30,2+j*6)
   c.draw_colored_polygon(PackedVector2Array([p,p+Vector2(side*(25-j*4),-6),p+Vector2(side*(66-j*14),-6),p+Vector2(side*(79-j*14),-13),p+Vector2(side*(63-j*13),-1),p+Vector2(side*(24-j*5),-1)]),[BONE,GOLD,Color("#be894e")][j])
  for i in range(5):
   _star(c,hub+Vector2(side*(122+i*13),-6+3*sin(i*.9)),3.5 if i%2==0 else 1.8,Color("#ffdb91"))
  _line(c,[Vector2(CENTRE+side*89,116),Vector2(CENTRE+side*158,116),Vector2(CENTRE+side*165,109),Vector2(CENTRE+side*179,109)],Color("#c79d62"),1.1)
  _diamond(c,Vector2(CENTRE+side*84,116),2.6,3.6,GOLD)
  _diamond(c,Vector2(CENTRE+side*184,109),2.2,3.1,GOLD)
 c.draw_circle(hub,34,Color("#09272c"),true,-1,true)
 for r in [26,30,34]:c.draw_arc(hub,r,0,TAU,80,BONE if r==30 else GOLD,1.8 if r==30 else .8,true)
 for i in range(16):
  var u:=Vector2.from_angle(i*PI/8)
  c.draw_line(hub+u*26,hub+u*30,Color("#d4ae7a"),.85,true)
 _light(c,hub,29,Color("#34dac9a0"))
 _star(c,hub,30,GOLD,.9);_star(c,hub,21,BONE,.9)
 _diamond(c,hub,4,8,Color("#8afff4"))
 _diamond(c,hub+Vector2.UP*36,3.5,6.0,BONE)
 _diamond(c,hub+Vector2.DOWN*36,3.5,6.0,BONE)
 # Each embroidered stop records one chapter. The selected stop glows.
 c.draw_line(Vector2(82,207),Vector2(380,207),Color("#ddbc83a1"),1.3,true)
 for i in range(10):
  var dot:=Vector2(CENTRE+(i-4.5)*31,207)
  _diamond(c,dot,5,5,GOLD if i<=_ch else Color("#99c6ad"))
  _diamond(c,dot,3.4,3.4,BONE if i<_ch else Color("#09272b"))
  if i==_ch:
   _light(c,dot,22,Color("#ffdd72b0"))
   _star(c,dot,12,BONE)
 for side in [-1,1]:
  _diamond(c,Vector2(CENTRE+side*151,207),2.5,3.5,GOLD)
  for i in range(3):
   _diamond(c,Vector2(CENTRE+side*(70+13*i),249),3-i*.65,2-i*.35,Color("#efd198bd"))

func _draw()->void:
 if not _active or _size_factor<=0:return
 var s:=_size_factor
 draw_set_transform(Vector2((size.x-540*s)*.5,_fly_y),0,Vector2.ONE*s)
 var lower:=maxf(H+35.0,(size.y-_fly_y)/s+8)
 # Brass pole, finial, stays and pulley.
 var crown:=Vector2(POST,-26)
 draw_line(Vector2(POST+9,-21),Vector2(POST+9,lower),Color("#4b3426"),2.7,true)
 draw_line(Vector2(POST+9,-21),Vector2(POST+9,lower),Color("#f0d59a"),1.0,true)
 draw_texture_rect(_metal,Rect2(POST-5,-25,10,lower+25),false)
 for y in [-15,2,24,252,275,294]:
  draw_texture_rect(_metal,Rect2(POST-8,y-3,16,6),false)
  draw_line(Vector2(POST-8,y-2.7),Vector2(POST+8,y-2.7),BONE,.8,true)
  draw_line(Vector2(POST-8,y+3),Vector2(POST+8,y+3),Color("#8a4c29"),1.1,true)
 _diamond(self,crown+Vector2.UP*9,10,20,Color("#9f602b"))
 _diamond(self,crown+Vector2.UP*9,8,18,GOLD)
 _diamond(self,crown+Vector2(-1,-9),3.3,16,BONE)
 _light(self,crown+Vector2.UP*9,22,Color("#f7cf6677"))
 draw_circle(crown,6.5,GOLD,true,-1,true);draw_circle(crown+Vector2(-2,-2),2.7,BONE,true,-1,true)
 for i in range(5):
  var y:=12.0+i*63
  draw_line(Vector2(POST+3,y+1),Vector2(LEFT+1,y+1),Color("#653a1d"),4.8,true)
  draw_line(Vector2(POST+4,y),Vector2(LEFT+1,y),GOLD,3.2,true)
  draw_line(Vector2(POST+4,y-1),Vector2(LEFT+1,y-1),BONE,.9,true)
 draw_set_transform(Vector2.ZERO)

func _face_text(c:Control,font:Font,value:String,center:Vector2,fs:int,allowed:float,color:Color)->void:
 var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 while width>allowed and fs>15:
  fs-=1;width=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
 var base:=(center+Vector2(-width*.5,(font.get_ascent(fs)-font.get_descent(fs))*.5)).round()
 c.draw_string_outline(font,base+Vector2.DOWN*2,value,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,3,Color("#03191b",color.a*.68))
 c.draw_string(font,base,value,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)

func _inscription()->void:
 if not _active:return
 var c:=_front;var mid:=LEFT+CENTRE
 var t:=_t
 var entry:=smoothstep(.73,1.34,t)
 var ink:=smoothstep(CUE,CUE+.47,t)
 var drift:=4.0*sin(5.2-t*3.1+.25)+1.2*sin(9.7-t*4.3+.55)+2.5*sin(1.9-t*1.9)
 var baseline:=6.0-drift
 if entry>.001:
  _face_text(c,_small,"C H A P I T R E    %02d"%(_ch+1),Vector2(mid,116+baseline+(1.0-entry)*9),15,155,Color(GOLD,entry))
 if ink>.001:
  _face_text(c,_heading,_title,Vector2(mid,159+baseline+(1.0-ink)*9),35,404,Color(BONE,ink))
 var shine:=smoothstep(.8,2.3,t)
 if shine>0 and shine<1:
  var post:=Vector2(LEFT+26+410*shine,188+baseline)
  _light(c,post,35,Color("#ffd575",sin(shine*PI)*.5))
  _star(c,post,8*sin(shine*PI),BONE)
 var seed_offset:=float(_ch)*2.1
 for i in range(42):
  var phase:=fmod(t*(.14+.02*(i%6))+i*.38196,1.0)
  var xp:=fmod(13.0+i*117.79+seed_offset,507.0)+9.0*sin(3.0*phase+i)
  var yp:=366.0-420.0*phase
  if xp>55 and xp<505 and yp>100 and yp<186:continue
  var strength:=pow(maxf(0.0,sin(phase*PI)),2.0)*(.62+.38*cos(t*4.2+i*.71))
  var pt:=Vector2(xp,yp)
  var radius:=(2.0+fmod(1.89*i,4.0))*strength
  if radius>.25:
   _light(c,pt,radius*3.7,Color("#ffce58",.44*strength))
   _star(c,pt,radius,Color(BONE,strength))
