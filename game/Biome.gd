extends Node3D
## Relief and art direction for the ten routes. All positions are in metres.
## Meshes are shared inside a route. Small details are batched by track section.
const Chapters=preload("res://game/Chapters.gd")
# Turf, sunlit turf, cliff, horizon, zenith, tree, foliage, flower, beacon, water, sky light.
const PAL=[
 ["398652","bad956","606c72","ffe1b0","278cdc","70412e","278850","ff752e","ffda65","11b3c1","fff1be"],
 ["0f6855","8abf48","335967","acf9d4","247792","573546","117461","ff767d","b8ff6a","119c9b","fff2bd"],
 ["39335f","74507c","332d58","be78df","1a1849","453663","55c7eb","fc87fa","4affee","3667b5","dab9ff"],
 ["522e39","bb5636","432f40","ff9254","8a334c","5c3733","c94628","ffbf35","ff8024","ef4312","ffb777"],
 ["169b92","d7e98d","328795","ffecd4","3285dc","806448","43cc9f","ff72a1","fff49b","029dca","fff2dc"],
 ["84aeca","fffefa","39558b","ffcfce","4380c6","4a3e50","1d6680","8cd8ff","95fff6","1673ac","fff0e4"],
 ["629c8a","d6c68d","4a6596","ffd2a3","4262c9","9d6546","29aba6","ee7396","ffda6d","5596ce","ffdfaa"],
 ["39445a","937053","31334f","df7f5a","362d4e","563733","997051","ffb448","ffe39a","dc5324","ffcb86"],
 ["3d4073","875982","382e54","ef99b2","252454","3d2547","b44c80","ffbe59","fbbfff","254a91","ffbdc8"],
 ["243669","5c5799","202441","8665b6","080e35","414373","40ade4","eb6aff","5ef5ff","3072cd","a8edff"]
]
const SIDES=[-1.0,1.0]
const ROCKS=[2,3,7,9]
const HEIGHTS=[41.0,46.0,26.0,46.0,28.0,59.0,21.0,33.0,37.0,31.0]
const X_GRID=[-68.0,-52.0,-37.0,-27.0,-20.0,-16.0,-13.0,-10.0,-8.0,-6.8,-5.7,-4.7,-3.5,-2.5,-1.7,-1.1,0.0,1.1,1.7,2.5,3.5,4.7,5.7,6.8,8.0,10.0,13.0,16.0,20.0,27.0,37.0,52.0,68.0]
var world
var chapter:int
var route:int
var profile:int
var length_m:float
var palette:Array[Color]=[]
var rng=RandomNumberGenerator.new()
var noise=FastNoiseLite.new()
var spans:Array[Vector2]=[]
var library:Dictionary={}
var batches:Dictionary={}
var wind_mat:ShaderMaterial
var stone_mat:StandardMaterial3D
var crag_mat:ShaderMaterial
var lit_mat:ShaderMaterial
var hot_mat:ShaderMaterial
var pool_mat:ShaderMaterial
var falls_mat:ShaderMaterial
var near_cloud:MultiMeshInstance3D
var debris:MultiMeshInstance3D
var last_d:float=-1000.0
var mist:Color
var rotors:Array[Node3D]=[]
var sky_dial:Node3D
var phase:float=0.0
var clock:float=0.0
var river_edge:float
var tick_items:Array[Node3D]=[]
static var grain:ImageTexture
static var shared_meshes:Dictionary={}
func populate(w,ch:int,seed_id:int,quality:int)->void:
 world=w;chapter=clampi(ch,0,9);route=seed_id;profile=clampi(quality,0,3)
 length_m=w.total
 phase=fmod(absf(float(seed_id))*0.6154+ch*1.381,TAU)
 rng.seed=60013+seed_id*7527+ch*607
 noise.seed=827+seed_id*277+ch*404;noise.frequency=0.13;noise.fractal_octaves=3
 for c in PAL[chapter]:palette.append(Color("#"+c))
 mist=palette[3].lerp(palette[4],0.35)
 # Break up hills with broad rivers. Flat, wide paths flank the track on the crossings.
 for i in range(3):
  var center:float=length_m*([0.118,0.38,0.744][i]+0.021*sin(phase+i*1.3))
  var radius:float=rng.randf_range(12.5,18.0)*(1.26 if chapter in [4,6,9] else 1.0)
  spans.append(Vector2(center,radius))
 river_edge=1.0 if cos(phase)>=0.0 else -1.0
 _light()
 _materials()
 _models()
 _land()
 _waterways()
 _villages()
 _cliffs()
 _edges()
 _landmarks()
 _flush()
 _weather()
 tick(0.0,0.0)

func over_bridge(d:float)->bool:
 for v in spans:
  if absf(v.x-d)<v.y:return true
 return false
func _depth(d:float)->float:
 var result:float=0.0
 for v in spans:
  result=maxf(result,1.0-smoothstep(v.y-6.5,v.y+1.0,absf(d-v.x)))
 return result
func terrain_height(w,d:float,x:float)->float:
 var rail_y:float=w.position_at(d).y
 if over_bridge(d) and absf(x)<4.87:return rail_y-0.18
 return _elevation(d,x,rail_y,_depth(d))
func _elevation(d:float,x:float,rail_y:float,gap:float)->float:
 var a=absf(x)
 var roll=sin(d*0.095+x*0.21+phase)*0.46+cos(d*0.15-x*0.15)*0.3
 var n=noise.get_noise_2d(d,x)
 var floor_y=rail_y-0.33+smoothstep(1.6,5.0,a)*(0.18+0.18*roll+0.17*n)
 var ridge=smoothstep(4.5,17,a)
 var near_water=0.0
 if x*river_edge>0.0:near_water=0.5+sin(d*0.038+phase)*0.5
 if chapter==4:near_water=0.9+roll*0.10
 if chapter in [6,9]:near_water=0.83+0.25*roll
 floor_y+=ridge*lerpf(3.0+3.3*roll+2.9*n,-4.8+1.9*roll+1.3*n,near_water)
 floor_y+=smoothstep(11.0,38.0,a)*(6.3+6.6*sin(d*0.043+x*0.086)+6.0*n)
 if chapter in [2,3,5]:floor_y+=4.5*smoothstep(7.5,25.0,a)
 if chapter in [6,9]:floor_y-=smoothstep(5.1,20.0,a)*10.0
 if chapter==4:floor_y-=smoothstep(15.0,30.0,a)*5.0
 # The near five metres form a continuous walkable shoulder. Beyond them,
 # switch from vertical rock benches to a sheer drop as the route turns.
 if a>5.05:
  var gorge=sin(d*.043+phase)*signf(x)
  var cut=1.0-smoothstep(-.44,.09,gorge)
  var ledge=smoothstep(6.6,10.6,a)
  var rock=LEDGE_HEIGHT[chapter]*(.30+.13*n)
  if chapter in [4,6,9]:rock*=.37
  if chapter==2:cut*=.44
  floor_y+=ledge*lerpf(rock,-9.6+roll*2.3,cut)
  if chapter in [3,7]:floor_y+=2.9*smoothstep(15.1,16.3,a)
 return floor_y-gap*(10.5 if chapter not in [6,9] else 17.0)*(1.0-smoothstep(17.0,36.0,a))
func _side_pos(d:float,x:float)->Vector3:
 # Bend only the inner 7 m of ground with the track. Farther away, the terrain
 # continues parallel to the X axis, without inverted faces on 9.5 m bends.
 var p:Vector3=world.position_at(d)
 var inside:float=clampf(x,-7.0,7.0)
 p+=world.right_at(d)*inside+Vector3.RIGHT*(x-inside)
 return p
func _site(d:float,x:float)->Vector3:
 var p=_side_pos(d,x)
 p.y=_elevation(d,x,p.y,_depth(d));return p
func _light()->void:
 var e:Environment=world.env.environment
 var sm=ProceduralSkyMaterial.new()
 sm.sky_top_color=palette[4].darkened(0.24);sm.sky_horizon_color=palette[3]
 sm.sky_curve=0.098;sm.ground_horizon_color=mist;sm.ground_bottom_color=palette[2]
 sm.ground_curve=0.21;sm.sun_angle_max=6.0;sm.sun_curve=0.20
 var sky:Sky=e.sky if e.sky else Sky.new()
 sky.radiance_size=Sky.RADIANCE_SIZE_64;sky.sky_material=sm;e.sky=sky
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color=palette[4].lerp(Color.WHITE,0.62 if chapter not in [2,9] else 0.43)
 e.ambient_light_energy=0.57 if chapter not in [2,9] else 0.52
 e.tonemap_mode=Environment.TONE_MAPPER_ACES;e.tonemap_exposure=.92 if chapter not in [2,8,9] else 1.12
 e.fog_enabled=true;e.fog_light_color=mist;e.fog_light_energy=0.91
 e.fog_density=0.0040 if chapter not in [2,8,9] else 0.0057
 e.fog_sky_affect=0.05;e.fog_sun_scatter=0.12
 e.glow_bloom=0.0;e.glow_intensity=0.65
 world.sun.rotation_degrees=Vector3(-36.0-7.5*cos(phase),143.0+18.0*sin(phase),0.0)
 world.sun.light_color=palette[10];world.sun.light_energy=1.28 if chapter not in [2,9] else 1.40
 world.sun.directional_shadow_max_distance=83.0 if profile==0 else 59.0 if profile==1 else 36.0
 world.sun.shadow_bias=0.075
func _mat(code:String)->ShaderMaterial:
 var m=ShaderMaterial.new();var sh=Shader.new();sh.code=code;m.shader=sh
 return m
func _materials()->void:
 if not is_instance_valid(grain):
  var tex=FastNoiseLite.new();tex.frequency=0.043;tex.fractal_octaves=5;tex.seed=410
  var img=tex.get_seamless_image(512,512,false,false,0.25)
  img.generate_mipmaps();grain=ImageTexture.create_from_image(img)
 stone_mat=StandardMaterial3D.new();stone_mat.vertex_color_use_as_albedo=true
 stone_mat.vertex_color_is_srgb=false;stone_mat.roughness=0.8;stone_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 crag_mat=_mat("""shader_type spatial;
 render_mode cull_disabled, specular_disabled;
 uniform sampler2D grain_map:repeat_enable,filter_linear_mipmap_anisotropic;
 varying vec3 pos;
 void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
 void fragment(){
  vec2 uv=vec2(pos.x*.86+pos.z*.63, pos.y*1.65+pos.x*.24);
  float weathering=texture(grain_map,uv*.067).r;
  float grain=texture(grain_map,uv*.29).r;
  float fissures=smoothstep(.22,.43,grain);
  float micro=texture(grain_map,uv*1.15).r;
  ALBEDO=COLOR.rgb*(.47+.40*weathering+.14*grain+.13*micro)*mix(.77,1.05,fissures);
  ROUGHNESS=.97;
 }""")
 crag_mat.set_shader_parameter("grain_map",grain)
 wind_mat=_mat("""shader_type spatial;
 render_mode cull_disabled, specular_disabled;
 varying vec3 tint;
 void vertex(){
  vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
  float gust=sin(p.x*.62+1.8*TIME+p.z*.34)+.5*sin(2.4*TIME+p.x*.72);
  VERTEX.x+=gust*max(0.,VERTEX.y)*.124;
  tint=COLOR.rgb;
 }
 void fragment(){ ALBEDO=tint; ROUGHNESS=.94; }""")
 lit_mat=_mat("""shader_type spatial;
 render_mode cull_disabled, specular_disabled;
 varying vec3 tint;
 void vertex(){tint=COLOR.rgb;}
 void fragment(){ ALBEDO=tint*.62; EMISSION=tint*(1.12+.22*sin(TIME*2.0));}""")
 hot_mat=_mat("""shader_type spatial;
 render_mode cull_disabled, specular_disabled;
 varying vec3 tint;
 void vertex(){tint=COLOR.rgb;}
 void fragment(){ALBEDO=tint*.56; EMISSION=tint*(2.1+.36*sin(TIME*2.5));}""")
 pool_mat=_mat("""shader_type spatial;
 render_mode cull_disabled;
 uniform sampler2D foam_tex : repeat_enable,filter_linear_mipmap_anisotropic;
 uniform vec4 deep:source_color;
 uniform vec4 crest:source_color;
 uniform float thermal;
 varying vec3 coords;
 void vertex(){
  coords=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  VERTEX.y+=.065*sin(coords.x*.65+coords.z*.42+TIME*1.36)+.047*cos(coords.z*1.75+TIME*1.2);
 }
 void fragment(){
  vec2 p=coords.xz;
  float swell=texture(foam_tex,p*vec2(.036,.073)+vec2(.021*TIME,.016*TIME)).r;
  float ripple=texture(foam_tex,p*vec2(.032,.16)+vec2(.013*TIME,-.025*TIME)).r;
  float foam=smoothstep(.57,.74,(swell+ripple)*.52);
  float k=pow(clamp(1.0-dot(NORMAL,VIEW),0.0,1.0),2.0);
  vec3 water=mix(deep.rgb,crest.rgb,clamp(.24*swell+foam*.66+k*.37,0.,1.));
  ALBEDO=water; EMISSION=water*(.14+thermal*.86)+crest.rgb*foam*.28;
  NORMAL=normalize(NORMAL+vec3(ripple-.5,0.,swell-.5)*.24);
  ROUGHNESS=.28;
 }""")
 pool_mat.set_shader_parameter("foam_tex",grain);pool_mat.set_shader_parameter("deep",palette[9].darkened(0.20))
 pool_mat.set_shader_parameter("crest",Color("#ffcb4b") if chapter in [3,7] else Color("#bcffef") if chapter not in [6,9] else Color("#abb8ff"))
 pool_mat.set_shader_parameter("thermal",1.0 if chapter in [3,7] else 0.0)
 falls_mat=_mat("""shader_type spatial;
 render_mode cull_disabled;
 uniform sampler2D spray_tex : repeat_enable,filter_linear_mipmap_anisotropic;
 uniform vec4 deep:source_color;
 uniform vec4 crest:source_color;
 void vertex(){VERTEX.x+=.025*sin(UV.y*26.+TIME*2.);}
 void fragment(){
  float a=texture(spray_tex,vec2(UV.x*1.8,UV.y*.34-TIME*.55)).r;
  float b=texture(spray_tex,vec2(UV.x*.61+TIME*.035,UV.y*.46-TIME*.31)).r;
  float band=smoothstep(.28,.65,.52*a+.48*b); vec3 flood=mix(deep.rgb,crest.rgb,band);
  ALBEDO=flood; EMISSION=flood*.32; ROUGHNESS=.31;
 }""")
 falls_mat.set_shader_parameter("spray_tex",grain);falls_mat.set_shader_parameter("deep",palette[9])
 falls_mat.set_shader_parameter("crest",Color("#fff5d4") if chapter not in [3,7] else Color("#ffb833"))
# Irregular, shaded forms. Vertex colours add a permanent contact shade at the lower edges.
func _profile(points:Array,n:int,jitter:float,tilt:float=0.0)->ArrayMesh:
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var points3:Array[Vector3]=[]
 for j in range(points.size()):
  var pt:Vector3=points[j]
  for i in range(n):
   var t=TAU*float(i)/n+sin(j*3.1)*0.065
   var r=pt.x*(1.0+jitter*(sin(i*4.29+j*.69)*.56+sin(i*11.74)*.44))
   var v=Vector3(cos(t)*r+tilt*pt.y,pt.y+pt.x*0.15*jitter*sin(5.3*i+1.6*j),sin(t)*r)
   points3.append(v)
 for j in range(points.size()-1):
  for i in range(n):
   var a=j*n+i;var b=j*n+(i+1)%n
   for idx in [a,b,a+n,b,b+n,a+n]:
    var tint:float=points[int(idx/n)].z*(.95+.056*sin(i*3.371))
    st.set_color(Color(tint,tint,tint));st.add_vertex(points3[idx])
 st.generate_normals()
 return st.commit()
func _spray(grass:bool)->ArrayMesh:
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(7 if grass else 6):
  var dir=Vector3.RIGHT.rotated(Vector3.UP,j*2.39)
  var p=dir*(0.14*j if grass else .11)
  var side=dir.cross(Vector3.UP)*(.092 if grass else .22)
  var tip=p+dir*(.28+sin(j)*.11 if grass else .47)+Vector3.UP*(.83+.18*cos(j*1.6) if grass else .22)
  var middle=(p+tip)*.5+Vector3.UP*.13
  var verts=[p-side,tip,p+side] if grass else [p,middle-side,tip,p,tip,middle+side]
  for v in verts:
   var light=clampf(0.52+v.y*.65,0,1.0) if grass else (0.74 if v==p else 1.0)
   st.set_color(Color(light,light,light));st.add_vertex(v)
 st.generate_normals()
 return st.commit()
func _models()->void:
 if not shared_meshes.is_empty():library=shared_meshes;return
 var cube=BoxMesh.new();cube.size=Vector3.ONE;library["box"]=cube
 var ring=TorusMesh.new();ring.inner_radius=.93;ring.outer_radius=1.0;ring.rings=32;ring.ring_segments=6;library["loop"]=ring
 library["cliff"]=_profile([Vector3(.1,-.38,.48),Vector3(.96,-.24,.49),Vector3(1,.17,.73),Vector3(.85,.76,.9),Vector3(.66,.95,1),Vector3(.001,1,1)],8,.185,.16)
 library["spire"]=_profile([Vector3(1.0,-.32,.56),Vector3(.84,.24,.68),Vector3(.43,.75,.9),Vector3(.19,.89,1),Vector3(.001,1,1)],10,.38,.28)
 library["peak"]=_profile([Vector3(1.0,-.26,.56),Vector3(.72,.18,.82),Vector3(.35,.68,.94),Vector3(.1,.94,1),Vector3(.001,1,1)],9,.43,.09)
 library["rock"]=_profile([Vector3(.1,-.58,.42),Vector3(.88,-.36,.62),Vector3(1.0,.13,.8),Vector3(.65,.62,1),Vector3(.001,.78,1)],7,.28,.14)
 library["leaf"]=_profile([Vector3(.001,-.74,.49),Vector3(.73,-.44,.63),Vector3(1,.09,.83),Vector3(.72,.54,.99),Vector3(.07,.77,1.0)],8,.16,.13)
 library["pine"]=_profile([Vector3(.001,.05,.54),Vector3(.94,0,.68),Vector3(.5,.53,.9),Vector3(.001,1.0,1)],9,.15)
 library["bark"]=_profile([Vector3(1.2,-.18,.54),Vector3(.92,.10,.67),Vector3(.57,.76,.88),Vector3(.5,1.0,1.0)],7,.08,.08)
 library["pillar"]=_profile([Vector3(.001,0,.59),Vector3(.96,0,.72),Vector3(.98,1,.91),Vector3(.001,1,1)],10,.0)
 library["quartz"]=_profile([Vector3(.79,-.08,.56),Vector3(.99,.16,.78),Vector3(.94,.77,.94),Vector3(.001,1.0,1)],6,.074,.12)
 library["fungus"]=_profile([Vector3(.001,.11,.84),Vector3(.68,.02,.69),Vector3(1,0,.84),Vector3(.91,.18,.95),Vector3(.53,.43,1.0),Vector3(.001,.49,1.0)],10,.08)
 library["petals"]=_spray(false);library["grass"]=_spray(true)
 shared_meshes=library
func _put(key:String,p:Vector3,scale_v:Vector3,col:Color,yaw:float=0.0,mat:int=0,tilt:float=0.0,roll:float=0.0)->void:
 var basis=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,tilt)*Basis(Vector3.BACK,roll)
 var tr=Transform3D(basis.scaled_local(scale_v),p)
 var tile=int(floor(p.z/82.0))
 var k=key+str(mat)+"_"+str(tile)
 if not batches.has(k):batches[k]=[key,mat,[],[]]
 var b:Array=batches[k]
 b[2].append(tr);b[3].append(col)
func _beam(a:Vector3,b:Vector3,th:float,c:Color,mat:int=0)->void:
 var mid=(a+b)*0.5;var v=b-a
 var q=Quaternion(Vector3.UP,v.normalized())
 var key="box"+str(mat)+"_"+str(int(floor(mid.z/82.0)))
 if not batches.has(key):batches[key]=["box",mat,[],[]]
 var ls:Array=batches[key]
 ls[2].append(Transform3D(Basis(q).scaled_local(Vector3(th,v.length(),th)),mid));ls[3].append(c)
func _flush()->void:
 for key in batches:
  var b:Array=batches[key];var ts:Array=b[2];var colors:Array=b[3];var mesh_key:String=b[0];var mode:int=b[1]
  var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true
  mm.mesh=library[mesh_key];mm.instance_count=ts.size()
  for i in range(ts.size()):
   mm.set_instance_transform(i,ts[i])
   mm.set_instance_color(i,colors[i].srgb_to_linear())
  var obj=MultiMeshInstance3D.new();obj.multimesh=mm;obj.name="Decor_"+key
  obj.material_override=crag_mat if mesh_key.begins_with("crag") else [stone_mat,lit_mat,wind_mat,hot_mat][mode]
  if mode!=0 or profile>=2 or mesh_key.begins_with("crag") or mesh_key in ["spire","peak","rock","loop"]:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var reach:float=191.0 if mesh_key.begins_with("crag") or mesh_key in ["spire","peak","cliff","loop"] else (53.0 if mesh_key in ["grass","petals"] else 115.0)
  obj.visibility_range_end=reach*(1.0 if profile<2 else .74);obj.visibility_range_end_margin=6.0;add_child(obj)
 batches.clear()
func _land()->void:
 var mat=_mat("""shader_type spatial;
 render_mode cull_disabled, specular_disabled;
 uniform sampler2D grain_map:repeat_enable,filter_linear_mipmap_anisotropic;
 varying vec3 pos;
 void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
 void fragment(){
  vec2 uv=pos.xz+pos.y*vec2(.24,.51);
  float large=texture(grain_map,uv*.077).r;
  float small=texture(grain_map,uv*.41).r;
  float detail=texture(grain_map,uv*1.73).r;
  float pebbles=smoothstep(.52,.77,small);
  ALBEDO=COLOR.rgb*(.55+.48*large+.28*small+.17*detail)*mix(.89,1.08,pebbles);
  ROUGHNESS=.83+.15*detail;
  NORMAL=normalize(NORMAL+vec3(dFdx(detail),dFdy(detail),0.)*.095);
 }""")
 mat.set_shader_parameter("grain_map",grain)
 var ds=1.85 if profile<2 else 2.7
 var sections=ceili(length_m/80.0)
 for k in range(sections):
  var d1=length_m*k/sections;var d2=length_m*(k+1)/sections
  if k==0:d1-=16.0
  if k==sections-1:d2+=100.0
  var count=ceili((d2-d1)/ds);var width=X_GRID.size()
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in range(count+1):
   var d=lerpf(d1,d2,float(i)/float(count))
   var base:Vector3=world.position_at(d)
   if d<0.0 or d>length_m:base+=Vector3.FORWARD.rotated(Vector3.UP,world.heading_at(d))*(clampf(d,0,length_m)-d)
   var right:Vector3=world.right_at(d)
   var gap=_depth(d)
   for j in range(width):
    var x:float=X_GRID[j]
    var offset=clampf(x,-7.0,7.0)
    var pos=base+right*offset+Vector3.RIGHT*(x-offset)
    pos.y=_elevation(d,x,base.y,gap)
    var patch=0.44+noise.get_noise_2d(d*.37,x*.57)*.74+0.14*sin(d*.53+x)
    var c=palette[0].lerp(palette[1],clampf(patch,0.0,1.0))
    c=c.lerp(palette[2],.84*maxf(smoothstep(1.8,6.6,absf(pos.y-base.y)),1.0-smoothstep(1.0,1.78,absf(x))))
    if absf(x)>32.0:c=c.lerp(mist,.26)
    st.set_color(c.srgb_to_linear());st.add_vertex(pos)
    if i<count and j<width-1:
     var a=i*width+j
     st.add_index(a);st.add_index(a+1);st.add_index(a+width)
     st.add_index(a+1);st.add_index(a+width+1);st.add_index(a+width)
  st.generate_normals()
  var obj=MeshInstance3D.new();obj.mesh=st.commit();obj.material_override=mat
  obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;obj.visibility_range_end=207.0
  add_child(obj)
  # Rail and foot motion use the same height function without a CPU ray cast.
func _waterways()->void:
 var reach=ceili(length_m/28.0)
 var sheet=PlaneMesh.new();sheet.size=Vector2(59.0,54.0);sheet.subdivide_width=18;sheet.subdivide_depth=14
 for k in range(reach):
  var d=(k+.5)*length_m/reach
  var basin=MeshInstance3D.new();basin.mesh=sheet;basin.material_override=pool_mat
  basin.position=world.position_at(d)+Vector3.DOWN*(2.5 if chapter not in [6,9] else 8.0)
  # Keep water clear of a neighbouring downhill section.
  for q in range(-4,5):basin.position.y=minf(basin.position.y,world.position_at(d+q*7.0).y-1.6)
  basin.visibility_range_end=100.0;basin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(basin)
 var cladding=Color("#665057") if chapter not in [4,5,6] else Color("#bcaa91")
 for v in spans:
  var segs=ceili(v.y*1.4)
  for i in range(segs):
   var d=lerpf(v.x-v.y-1.2,v.x+v.y+1.2,(i+.5)/segs)
   var a:Vector3=world.position_at(d)
   var side:Vector3=world.right_at(d)
   var d_rot:float=world.heading_at(d)
   var slope:float=atan2(world.position_at(d+.51).y-world.position_at(d-.51).y,1.02)
   _put("box",a+Vector3.DOWN*.43,Vector3(9.8,.47,2.52),cladding,d_rot,0,-slope)
   for sign_x in SIDES:
    var end=a+side*sign_x*4.73
    var joint=a+side*sign_x*2.88
    # Planks and inlaid brass strips mark the edge above each ravine.
    _put("box",joint+Vector3.DOWN*.18,Vector3(3.38,.096,.073),cladding.lightened(.23),d_rot,0,-slope)
    _put("box",end-side*sign_x*.22+Vector3.DOWN*.17,Vector3(.099,.094,2.52),palette[8].darkened(.39),d_rot,0,-slope)
    _put("box",end-side*sign_x*3.35+Vector3.DOWN*.165,Vector3(.145,.083,2.25),palette[5].lightened(.28),d_rot,0,-slope)
    _put("box",end+Vector3.UP*.44,Vector3(.13,.12,2.43),palette[5],d_rot,0,-slope)
    _put("box",end+Vector3.UP*.24,Vector3(.13,.09,2.43),palette[8].darkened(.37),d_rot,0,-slope)
    _put("box",end+Vector3.UP*.06,Vector3(.25,1.17,.23),palette[2],d_rot)
    if i%2==0:_put("rock",end+Vector3.UP*.72,Vector3(.15,.16,.15),palette[8],d_rot,1)
    if i%4==0:
     _put("pillar",end+Vector3.DOWN*18.0,Vector3(.65,17.57,.65),cladding,d_rot)
     _beam(end-Vector3.UP*3.7,end-Vector3.UP*.52-side*3.7*sign_x,.44,cladding)
  if chapter in [0,1,2,3,4,5,7,8]:
   var p=_side_pos(v.x,river_edge*12.7)
   var top=rng.randf_range(8.0,15.0)
   _put("cliff",p+Vector3(4.0*river_edge,0,0),Vector3(4.0,top,6.0),palette[2],rng.randf())
   for j in range(3):
    var pour=MeshInstance3D.new();var mesh=QuadMesh.new();mesh.size=Vector2(2.6,top+7.0);mesh.subdivide_width=4;mesh.subdivide_depth=8
    pour.mesh=mesh;pour.material_override=falls_mat;pour.position=p+Vector3(-1.1*river_edge,top*.5-3.8,(j-1)*1.77)
    pour.rotation.y=PI*.5+float(j-1)*.47;pour.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pour.visibility_range_end=100;add_child(pour)
    for i in range(3):
     _put("rock",p+Vector3(-river_edge*1.5,-2.36+rng.randf()*.55,(j-1)*1.75+rng.randf()),Vector3(.85,.71,.65),palette[8].lerp(Color.WHITE,.8) if chapter not in [3,7] else palette[8],0,1)
func _villages()->void:
 for i in range(4):
  var d=length_m*(0.089+float(i)*.261)
  var sign_x=1.0 if i%2==0 else -1.0
  # GLB panoramas are up to 67 m wide and 89 m deep. Keep their entire
  # projected volume beyond every bend they span, including the road shoulders.
  var p:Vector3=world.position_at(d)
  for delta in range(-43,71,3):
   var sample:Vector3=world.position_at(d+delta)
   p.x=sign_x*maxf(p.x*sign_x,sample.x*sign_x)
  p+=Vector3(34.0*sign_x,-.8,-19.0)
  var item=world.spawn_asset(Chapters.world_path(chapter,"Panorama-anime"),self,p,0.0,Vector3.ONE*.65,"Ambiance")
  if item:
   item.name="Panorama_%d"%i;item.set_meta("distance",d);tick_items.append(item)
 for fraction in [0.022,0.23,0.51,0.81,0.971]:
  var d=length_m*fraction
  if _loop_open(d,8.):continue
  var station=world.spawn_asset(Chapters.world_path(chapter,"Gare-anime"),self,_side_pos(d,4.4),world.heading_at(d),Vector3.ONE,"Ambiance")
  if station:
   station.name="Gare_%d"%int(d);station.set_meta("distance",d);tick_items.append(station)

# Radial sections of each cliff (width, height, pigment). Irregular horizontal
# strata are baked into the mesh once. No new texture or depth prepass.
const RIDGES=[
 # Meadows: limestone scarps with hills and grass terraces.
 [[1,-.38,0],[.94,.13,1],[.80,.39,1],[.64,.42,3],[.61,.62,1],[.42,.84,2],[.21,.92,3],[0,1,3]],
 # Giant forest: karst columns under a heavy green crown.
 [[1,-.38,0],[.91,.07,0],[.59,.34,1],[.72,.69,1],[.79,.81,2],[.76,.87,3],[.49,.98,3],[0,1,3]],
 # Mines: long angled amethyst cleavages.
 [[1,-.26,0],[.82,.12,1],[.65,.21,1],[.63,.24,3],[.58,.69,1],[.41,.84,2],[0,1,3]],
 # Ash: heavily eroded red mesas with a hot seam.
 [[1,-.34,0],[.96,.16,0],[.85,.42,1],[.66,.47,2],[.61,.58,1],[.59,.62,3],[.58,.65,1],[.57,.96,2],[.48,1,1],[0,.98,0]],
 # Glass islands: an eroded foot, a flaring lip and a pale rocky cap.
 [[.91,-.44,0],[.82,.04,0],[.45,.31,1],[.58,.54,1],[.8,.72,2],[.95,.77,2],[.68,.92,3],[0,1,3]],
 # Glaciers: steep ridges, moraine and a jagged snow line.
 [[1,-.3,0],[.94,.07,0],[.72,.34,1],[.56,.54,1],[.5,.57,2],[.43,.68,3],[.12,.9,3],[0,1,3]],
 # Sky city: hanging buttresses ending in broad buttressed terraces.
 [[.03,-.42,0],[.28,-.04,1],[.38,.26,0],[.71,.56,1],[.64,.65,2],[.93,.89,1],[.95,.96,2],[.84,1,3],[0,1,3]],
 # Factory: squared, level-cut open pits.
 [[1,-.33,0],[1,.23,1],[.74,.23,2],[.74,.48,1],[.51,.48,2],[.51,.84,1],[.44,.87,3],[.44,1,1],[0,1,2]],
 # Lost road: tall, leaning, caprock-crowned stone chimneys.
 [[1,-.37,0],[.84,.06,1],[.44,.23,2],[.38,.54,1],[.26,.75,0],[.51,.8,2],[.62,.92,1],[.54,.99,3],[0,1,2]],
 # Horizon: broken, slanted, cobalt basalt blades.
 [[.92,-.4,0],[.92,.1,1],[.75,.28,0],[.72,.29,3],[.62,.53,1],[.61,.77,1],[.44,.78,2],[.16,.975,2],[0,1,3]]
]
const STRATA=[
 ["303949","77796f","b9a67c","94bd48"],["102d39","28655b","4c9570","78ca54"],
 ["171435","3a3278","8063bd","55e5ff"],["2e1831","793132","ae5035","ff9d30"],
 ["075a7b","278aa1","8cddd6","a7e98a"],["2b4069","4b689c","a7bfeb","f7faff"],
 ["252e59","5362a2","e0b35d","a1c788"],["241a31","4b4151","966344","ffb840"],
 ["301c46","704263","b56473","e19a8c"],["0b1236","202c5c","38599f","7affff"]]
const SLANT=[.13,.14,.36,.065,.09,.19,.06,.0,.32,.38]
const FACETS=[10,9,6,9,8,11,7,5,7,5]
const LEDGE_HEIGHT=[13.5,23.,18.,22.,14.,28.,14.,18.,21.,17.]
func _new_crag()->ArrayMesh:
 var rings:Array=RIDGES[chapter]
 var count:int=FACETS[chapter]
 var lean:float=SLANT[chapter]
 var broken:float=[.071,.058,.24,.036,.061,.16,.017,.0,.035,.28][chapter]
 var verts=PackedVector3Array()
 var tints=PackedColorArray()
 for row in rings.size():
  var ring:Array=rings[row]
  for j in count:
   var theta=TAU*float(j)/float(count)
   var teeth=sin(float(j)*8.71+chapter*2.39)
   var r=float(ring[0])*(1.+.139*teeth+.048*sin(float(j)*3.953+row*.88))
   var y=float(ring[1])+broken*r*(.61*sin(j*4.8+chapter)+.26*teeth)
   var x=cos(theta)*r+y*lean
   var z=sin(theta)*r+(y*.075*sin(chapter+.54))
   verts.append(Vector3(x,y,z))
   var tint=Color("#"+STRATA[chapter][int(ring[2])]).srgb_to_linear()
   tints.append(tint)
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 for row in range(rings.size()-1):
  for j in count:
   var a=row*count+j;var b=row*count+(j+1)%count
   var shade=.84+.132*sin(j*3.47+row*.37)
   var ids=[a,b,a+count] if row==rings.size()-2 else [a,b,a+count,b,b+count,a+count]
   for idx in ids:
    var shade_col:Color=tints[idx]*shade;shade_col.a=1
    st.set_color(shade_col);st.add_vertex(verts[idx])
 st.generate_normals()
 return st.commit()

func _loop_open(d:float,buffer:float=0.)->bool:
 if not world.has_method("loop_clearance"):return false
 if world.loop_clearance(d):return true
 return buffer>0 and (world.loop_clearance(d-buffer) or world.loop_clearance(d+buffer))

func _cliffs()->void:
 var density:float=[1.0,0.86,0.72,0.58][profile]
 var far_count=ceili(length_m*.117*density)
 var key="crag"+str(chapter)
 if not library.has(key):library[key]=_new_crag()
 # Distinct massif profile per chapter, with clusters and open passes.
 for i in range(far_count):
  var d=length_m*i/far_count
  var sign_x:float=SIDES[i%2]
  var span=rng.randf_range(42.,78.)
  var p=_side_pos(d,sign_x*span)
  p.y-=9.5 if chapter!=6 else -7.0
  var w=minf(span*.335,rng.randf_range(14.0,27.0))
  var h:float=HEIGHTS[chapter]*(0.68+rng.randf()*.78)+6.0
  var yaw=rng.randf_range(-PI,PI)
  var tint=Color.WHITE.lerp(palette[4],rng.randf_range(.04,.31))
  _put(key,p,Vector3(w,h,w*1.02),tint,yaw)
  if chapter in [0,5] and i%2==1:
   var snow_scale=.29 if chapter==0 else .44
   _put("peak",p+Vector3.UP*h*(1.-snow_scale),Vector3(w*.42,h*snow_scale*1.24,w*.42),Color("#eaf3ff"),yaw)
  if chapter==2:
   _put("cliff",_side_pos(d,sign_x*23.0),Vector3(rng.randf_range(6.2,8.0),rng.randf_range(15.0,23.0),7.6),palette[2],yaw)
 # Bring the distant skyline past the last rail.
 var terminus:Vector3=world.position_at(length_m)
 for i in range(11):
  var far_pos=terminus+Vector3((i-5)*19.0,-11,rng.randf_range(58,91))
  _put(key,far_pos,Vector3(23.,HEIGHTS[chapter]*rng.randf_range(.87,1.56),24.),Color("#cfd8f5"),rng.randf()*TAU)
 # Alternate cliff faces and valley views. Each bench carries a sloping spine
 # and a lower rock spur on the same MultiMesh, with open views of waterfalls.
 var shelf_count=ceili(length_m*.186*density)
 for i in range(shelf_count):
  var d=clampf((i+.5)*length_m/shelf_count+rng.randf_range(-2.2,2.2),5.,length_m-3.)
  var sign_x:float=SIDES[i%2]
  if _depth(d)>.4 and sign_x==river_edge:continue
  var gorge=sin(d*.043+phase)*sign_x
  if chapter!=2 and gorge<-.13 and i%5!=1:continue
  var x=rng.randf_range(12.1,25.5)*sign_x
  var p=_site(d,x)
  var h:float=LEDGE_HEIGHT[chapter]*rng.randf_range(.43,1.15)
  if chapter==6:p.y=world.position_at(d).y+rng.randf_range(-1.,9.)
  var w=minf(absf(x)*.278,rng.randf_range(3.2,7.8))
  var yaw=rng.randf()*TAU
  var tint=Color.WHITE.lerp(palette[1],rng.randf()*.25)
  _put(key,p+Vector3.DOWN*1.15,Vector3(w,h,w*1.17),tint,yaw)
  if profile<2 and i%3!=0:
   var spur=p+Vector3(w*.43*sign_x,-.33,w*.87)
   _put(key,spur,Vector3(w*.72,h*.63,w*.92),tint.lerp(mist,.24),yaw+.56)
  if chapter in [1,4] and i%3==0:
   _put("rock",p+Vector3.UP*(h*.93-.8),Vector3(w*.49,.74,w*.46),palette[6],yaw)
  if chapter in [2,3,4,5,9]:
   _crystals(p,w*.58,palette[7 if i%2==0 else 8],yaw)
func _tree(p:Vector3,h:float,heading:float,i:int)->void:
 var timber=palette[5].lerp(palette[2],rng.randf()*.24)
 var leaf=palette[6].lerp(palette[1],rng.randf()*.56)
 var radius=h*.047
 if chapter==1:radius*=1.65
 _put("bark",p,Vector3(radius,h*.92,radius),timber,heading)
 if chapter==5 or (chapter==0 and i%6==4):
  for j in range(4):
   var r=h*(.28-j*.045)
   var crown=p+Vector3.UP*h*(.24+j*.162)
   _put("pine",crown,Vector3(r,h*.47,r),palette[6].lerp(Color("#9ddca3"),j*.083),heading+j*.5)
   if chapter==5:_put("pine",crown+Vector3.UP*h*.067,Vector3(r*.94,h*.45,r*.94),Color("#eafaff"),heading+j*.5)
  return
 if chapter==0 and i%9 in [2,3]:leaf=Color("#ffac36").lerp(Color("#e65132"),rng.randf()*.65)
 if chapter==8:leaf=Color("#d64a72").lerp(Color("#6348b4"),rng.randf())
 if chapter==4:
  for j in range(8):
   var k=heading+j*TAU/8
   var branch=p+Vector3.UP*h*.89+Vector3.RIGHT.rotated(Vector3.UP,k)*h*.19
   _put("leaf",branch,Vector3(h*.25,h*.049,h*.082),leaf,k,0,0,-.31)
  return
 for j in range(4):
  var k=heading+j*2.39
  var factor=h*(.21 if chapter!=1 else .185)
  var base=p+Vector3.UP*h*(.64+j*.094)
  var branch=base+Vector3.RIGHT.rotated(Vector3.UP,k)*factor*(.89 if j<3 else .06)
  if j<3:_beam(base-Vector3.UP*h*.21,branch,radius*.76,timber)
  _put("leaf",branch,Vector3(factor*1.3,factor*.96,factor*1.27),leaf.lerp(palette[1],.12*j),k)
  if profile<2 and chapter in [0,1,8] and j<3:
   var offset=Vector3.RIGHT.rotated(Vector3.UP,k-.68)*factor*.89
   var accent=leaf.lerp(palette[1],.17+j*.12)
   _put("leaf",branch+offset,Vector3(factor*.71,factor*.52,factor*.73),accent,k+.42)
   if chapter!=1:
    _put("leaf",branch-offset*.58+Vector3.UP*factor*.69,Vector3(factor*.87,factor*.58,factor*.73),accent.lightened(.084),k-.69)
  if chapter in [1,8] and j<3:
   var tip=branch+Vector3.RIGHT.rotated(Vector3.UP,k)*factor*.68
   _beam(tip,tip-Vector3.UP*h*.22,radius*.13,leaf)
   _put("rock",tip-Vector3.UP*h*.22,Vector3.ONE*radius*.44,palette[8],heading,1)
func _crystals(p:Vector3,h:float,c:Color,yaw:float)->void:
 for j in range(3):
  var a=yaw+float(j)*TAU/3.0
  var base=p+Vector3.RIGHT.rotated(Vector3.UP,a)*h*.18
  var scale_v=Vector3(.155*h,(1.25-j*.24)*h,.165*h)
  _put("quartz",base,scale_v,c.lerp(palette[2],j*.18),a,1 if j==0 else 0,0,-.23-j*.16)
func _edges()->void:
 var quality:float=[1.0,.82,.59,.42][profile]
 var count=ceili(length_m*quality*(.61 if chapter in [0,1,5,8] else .36))
 for i in range(count):
  var d=rng.randf_range(1.0,length_m-2.0)
  var x:float=rng.randf_range(6.7,18.3)*SIDES[i%2]
  if over_bridge(d) or _loop_open(d,4.):continue
  var p=_site(d,x)
  if p.y<world.position_at(d).y-1.6:continue
  var yaw=rng.randf()*TAU
  var h=rng.randf_range(3.1,7.3)
  if chapter in [0,1,4,5,8]:
   if chapter==1:h*=1.75
   if chapter==8:h*=.87
   _tree(p,h,yaw,i)
  elif chapter==3:
   _put("spire",p,Vector3(.94,h*.78,.92),palette[2],yaw)
   _put("quartz",p,Vector3(.33,h*.78,.29),palette[8],yaw,1,0,.24)
  elif chapter in [2,9]:
   _crystals(p,h*.55,palette[7] if i%2==0 else palette[8],yaw)
  elif chapter==6:
   _put("pine",p,Vector3(.83,h,.83),palette[6],yaw)
  elif chapter==7:
   _put("pillar",p,Vector3(.64,h,.64),palette[2],yaw)
   _put("pillar",p+Vector3.UP*h,Vector3(.69,.17,.69),palette[8],yaw,1)
 var group_count=ceili(length_m*quality*1.32)
 for i in range(group_count):
  var d=rng.randf_range(0.0,length_m)
  if over_bridge(d):continue
  var x:float=rng.randf_range(2.15,7.4)*SIDES[i%2]
  if absf(x)<4.96 and absf(world.bypass(d,1))>.2:continue
  var p=_site(d,x)
  var h=rng.randf_range(.11,.47)
  var yaw=rng.randf()*TAU
  var grey=palette[2].lerp(palette[1],rng.randf()*.39)
  if i%4==0 or chapter in ROCKS:
   _put("rock",p,Vector3(h*1.44,h*.84,h*1.05),grey,yaw)
   if chapter in ROCKS and i%3==0:_crystals(p,h*1.33,palette[7 if i%9!=0 else 8],yaw)
  elif chapter in [1,8] and i%5==1:
   h*=1.65
   _put("bark",p,Vector3(.22*h,h,.22*h),palette[1],yaw)
   _put("fungus",p+Vector3.UP*.85*h,Vector3(h*.69,h*.76,h*.69),palette[7],yaw,1)
  elif chapter in [0,1,4,5,6,8]:
   _put("leaf",p+Vector3.UP*h*.35,Vector3(h*1.42,h*.91,h),palette[6].lerp(palette[1],rng.randf()*.53),yaw)
  if chapter in ROCKS:continue
  for j in range(3 if profile<2 else 1):
   var at=d+(j-1)*.39;var xx=x+rng.randf_range(-.42,.62)
   var point=_site(at,xx)
   var weight=rng.randf_range(.28,.65)
   _put("grass",point,Vector3(weight*1.22,weight,weight*1.22),palette[6].lerp(palette[1],rng.randf()),yaw+j,2)
   if i%3==2:
    var bloom=point+Vector3.UP*weight*.86
    var c=palette[7] if i%2==0 else palette[8]
    _put("petals",bloom,Vector3.ONE*weight*.48,c,yaw+j,2)
    if j==0:_put("rock",bloom+Vector3.UP*.058,Vector3.ONE*.064,c.lightened(.7),yaw,1)
func _tower(p:Vector3,h:float,heading:float,iron:bool)->void:
 var c=Color("#b79c72") if not iron else Color("#67576c")
 var r=1.1+h*.065
 _put("pillar",p,Vector3(r,h,r),c,heading)
 for i in range(5):
  var y=p+Vector3.UP*(.20+i*.17)*h
  _put("pillar",y,Vector3(r*1.1,.19,r*1.1),palette[2],heading)
  if i%2==0:
   for j in range(5):
    var a=heading+j*TAU/5.0
    var g=y+Vector3.RIGHT.rotated(Vector3.UP,a)*r
    _put("box",g+Vector3.UP*.74,Vector3(.12,.83,.47),palette[8],a,1)
 _put("pillar",p+Vector3.UP*(h-.32),Vector3(r*1.14,.36,r*1.14),palette[8],heading,1)
 if not iron:
  _put("pine",p+Vector3.UP*h,Vector3(r*1.48,h*.32,r*1.48),palette[6],heading)
  _put("quartz",p+Vector3.UP*h*1.31,Vector3(.17,1.42,.17),palette[8],heading,3)
 else:
  _put("pillar",p+Vector3.UP*h,Vector3(r*.73,h*.42,r*.73),palette[2],heading)
  for j in range(3):_put("pillar",p+Vector3.UP*(h*1.41-.72*j),Vector3(r*.82,.23,r*.82),palette[7],heading,1)
func _mill(p:Vector3,yaw:float,d:float)->void:
 # One shared cube mesh for the entire rotating sail assembly.
 var rotor=MultiMeshInstance3D.new()
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true
 mm.mesh=library["box"];mm.instance_count=13
 mm.set_instance_transform(0,Transform3D(Basis().scaled(Vector3(.56,.56,.67)),Vector3.ZERO))
 mm.set_instance_color(0,Color("#b17636").srgb_to_linear())
 for j in range(4):
  var r=Basis(Vector3.BACK,j*PI*.5)
  for k in range(3):
   var size_v:Vector3=[Vector3(2.7,.12,.17),Vector3(1.86,.51,.10),Vector3(.17,.57,.126)][k]
   var center:Vector3=[Vector3(1.36,0,0),Vector3(1.73,.27,0),Vector3(2.37,.27,0)][k]
   var c:Color=[palette[5],Color("#fff4d8"),Color("#e9623d")][k]
   var n=j*3+k+1
   mm.set_instance_transform(n,Transform3D(r.scaled_local(size_v),r*center));mm.set_instance_color(n,c.srgb_to_linear())
 rotor.multimesh=mm;rotor.material_override=stone_mat;rotor.position=p;rotor.rotation.y=yaw
 rotor.set_meta("distance",d);rotor.visibility_range_end=110;rotor.custom_aabb=AABB(Vector3(-3,-3,-.6),Vector3(6,6,1.2))
 add_child(rotor);rotors.append(rotor)
func _landmarks()->void:
 # Each district has a different silhouette visible before, during and after a turn.
 var count=ceili(length_m/43.0)
 for i in range(count):
  var d=clampf(17.0+i*43.0+sin(phase+i)*4.0,12.0,length_m-7.0)
  if _loop_open(d,24. if chapter==2 else 6.):continue
  var sign_x:float=SIDES[(i+absi(route))%2];var heading:float=world.heading_at(d)
  var side:Vector3=world.right_at(d)
  var p=_site(d,sign_x*8.6)
  var center:Vector3=world.position_at(d)
  var h=rng.randf_range(6.8,11.8)
  match chapter:
   0:
    if i%3==0:
     _tower(p,6.7,heading,false)
     var wing=p+Vector3.UP*5.2+Vector3(0,0,-1.92).rotated(Vector3.UP,heading)
     _mill(wing,heading,d)
    else:
     _tree(p,h,heading,i*9+2)
     _tree(p+Vector3(.91,.03,3.8)*sign_x,h*.76,heading,i*9+3)
   1:
    for s in SIDES:
     var a=center+side*6.6*s;var b=center+side*4.4*s+Vector3.UP*h*.73;var c=center+Vector3.UP*h*.89
     _beam(a-Vector3.UP,b,1.55,palette[5]);_beam(b,c,1.41,palette[5])
     _put("leaf",b,Vector3(4.4,2.4,4.0),palette[6],heading)
     _put("leaf",c+Vector3.UP,Vector3(3.1,1.9,3.2),palette[6].lightened(.09),heading)
     for j in range(4):
      var q=c+side*(1.9+.55*j)*s
      var end=q-Vector3.UP*rng.randf_range(1.7,3.05)
      _beam(q,end,.085,palette[6])
      _put("quartz",end,Vector3(.17,.48,.17),palette[8],heading,1)
   2:
    var roof=center+Vector3.UP*(h+6.6)
    _put("cliff",roof,Vector3(17,7,28),palette[2],heading)
    for j in range(8):
     var q=roof+side*rng.randf_range(-10,10)+Vector3(0,-1.3,rng.randf_range(-9,9)).rotated(Vector3.UP,heading)
     _put("quartz",q,Vector3(.77,rng.randf_range(2.2,5.1),.77),palette[7 if j%2==0 else 8],heading,1 if j%3==0 else 0,PI)
    _crystals(p,7.7,palette[8],heading)
   3:
    var volcano=_side_pos(d,sign_x*29.0)
    _put("peak",volcano,Vector3(11,h*1.65,11),palette[2],heading)
    for j in range(5):
     var v=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5)
     var start=volcano+Vector3.UP*h*1.56+v*1.34
     var knee=volcano+Vector3.UP*h*.92+v*5.5
     _beam(start,knee,.47,palette[8],3);_beam(knee,volcano+v*9.5+Vector3.UP*2.1,.68,palette[9],1)
    _put("rock",volcano+Vector3.UP*h*1.59,Vector3(2.43,.57,2.48),palette[8],heading,3)
   4:
    var reef=p+Vector3.UP*(7.5+h*.35)
    _put("spire",reef,Vector3(5,6.2,5),palette[2],heading,0,PI)
    _put("rock",reef+Vector3.UP*.55,Vector3(5.5,1.35,5.4),palette[6],heading)
    _crystals(reef+Vector3.UP*1.2,4.1,palette[8],heading)
    _put("loop",reef-Vector3.UP*.71,Vector3.ONE*6.35,palette[7],heading,1,.26)
   5:
    _crystals(p,h*.88,palette[7],heading)
    for s in SIDES:
     var post=center+side*5.9*s
     _put("bark",post,Vector3(.28,6.5,.28),palette[5],heading)
     for j in range(4):
      var start=post+Vector3.UP*5.95-side*s*1.475*j
      _beam(start,start-side*1.52*s,.065,palette[5])
      _put("box",start+Vector3.DOWN*.36-side*s*.62,Vector3(.62,.67,.054),Color("#e23651") if j%2==0 else Color("#ffb433"),heading)
   6:
    var island=_side_pos(d,sign_x*17.0)+Vector3.UP*(3.5+sin(phase+i)*4.0)
    _put("spire",island,Vector3(6.7,12.7,6.7),palette[2],heading,0,PI)
    _put("pillar",island,Vector3(6.55,.65,6.55),palette[1],heading)
    _tower(island+Vector3.UP*.65,h*1.34,heading,false)
    _tower(island+side*3.1+Vector3.UP*.65,h*.82,heading,false)
    _put("loop",island,Vector3.ONE*7.0,palette[8],heading,1,.11)
   7:
    _tower(p,h,heading,true)
    var a=center+side*6.2;var b=center-side*6.2
    for q in [a,b]:
     _put("pillar",q-Vector3.UP,Vector3(.48,8.8,.48),palette[2],heading)
     _put("pillar",q+Vector3.UP*6.45,Vector3(.59,.43,.59),palette[8],heading,1)
    _beam(a+Vector3.UP*7.32,b+Vector3.UP*7.32,.71,palette[5])
    _beam(a+Vector3.UP*7.85,b+Vector3.UP*7.85,.13,palette[7],1)
   8:
    for s in SIDES:
     var q=center+side*s*5.95
     var limit=8.5 if s==sign_x else 4.1
     _put("pillar",q-Vector3.UP,Vector3(.93,limit,.93),palette[2].lightened(.1),heading)
     _put("pillar",q+Vector3.UP*(limit-1),Vector3(1.12,.42,1.12),palette[1],heading)
     _put("pillar",q+Vector3.UP*(limit-1.42),Vector3(.95,.12,.95),palette[7],heading,1)
    var arc=center+Vector3.UP*7.32
    _beam(arc+side*sign_x*6.81,arc+side*sign_x*.84,.97,palette[2])
    if i%3==1:_put("loop",arc,Vector3.ONE*2.2,palette[8],heading,1,PI*.5)
   9:
    var halo=center+Vector3.UP*1.2
    _put("loop",halo,Vector3.ONE*7.1,palette[2].lightened(.17),heading,0,PI*.5)
    _put("loop",halo+Vector3.UP*.35,Vector3.ONE*6.55,palette[8 if i%3!=1 else 7],heading,1,PI*.5)
    for s in SIDES:
     var plinth=center+side*s*6.8
     _put("box",plinth,Vector3(2.0,3.65,2.8),palette[2],heading)
     _put("box",plinth+Vector3.UP*1.68,Vector3(2.11,.22,2.91),palette[7],heading,1)
func _weather()->void:
 # A drifting field follows the observer. Vertices wrap, so there is no reset burst.
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.instance_count=96 if profile<2 else 40
 var motes=SphereMesh.new();motes.radius=1.0;motes.height=2.0;motes.radial_segments=5;motes.rings=2;mm.mesh=motes
 for i in range(mm.instance_count):
  var r=rng.randf_range(.017,.048)
  var v=Vector3(rng.randf_range(-12,12),rng.randf_range(.0,10.0),rng.randf_range(-9,18))
  mm.set_instance_transform(i,Transform3D(Basis().scaled(Vector3(r*1.25,r*.80,r)),v))
 debris=MultiMeshInstance3D.new();debris.multimesh=mm;debris.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var bloom=_mat("""shader_type spatial;
 render_mode unshaded, cull_disabled;
 uniform vec4 hue:source_color;
 uniform float flow;
 void vertex(){
  float i=float(INSTANCE_ID);
  MODELVIEW_MATRIX[3].xyz += (VIEW_MATRIX*vec4(sin(.86*TIME+i)*.76,mod(i*1.32+TIME*flow,6.)-3.,cos(.39*TIME+i)*1.12,0.)).xyz;
  VERTEX*=.74+.28*sin(TIME*3.+i);
 }
 void fragment(){ ALBEDO=hue.rgb*1.85; }""")
 bloom.set_shader_parameter("hue",Color.WHITE if chapter==5 else palette[8]);bloom.set_shader_parameter("flow",-1.36 if chapter==5 else .61 if chapter in [2,3,7,9] else -.36)
 debris.material_override=bloom;add_child(debris)
 _skyline()
func _distant_range()->void:
 # One continuous silhouette around the observer. Per-vertex atmospheric
 # perspective keeps the horizon readable beyond the local fog/culling radius.
 var count=192 if profile<2 else 128
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var tint=Color("#"+STRATA[chapter][1]).lerp(palette[4],.37)
 var ice=Color("#"+STRATA[chapter][3])
 if chapter==0 or chapter==5:ice=Color("#f8f6ff")
 var jagged:float=[.15,.22,.29,.12,.19,.34,.23,.09,.16,.29][chapter]
 var gain:float=[43.,50.,39.,55.,27.,65.,28.,35.,44.,29.][chapter]
 for k in range(count+1):
  var t=TAU*float(k)/float(count)
  var crest=.72+.21*sin(t*9.+phase)+.14*cos(t*17.+chapter*2.7)+jagged*sin(t*43.+phase)
  if chapter in [3,7]:crest=floorf(crest*6.)/6.+.12
  var h=gain*crest*.79
  var p=Vector3(sin(t),0,cos(t))
  var side=Vector3(p.z,0,-p.x)
  var width=6.*sin(t*16.+phase)
  var slope=sin(t*21.+chapter)
  for j in range(4):
   var r:float=[175.,195.,209.,218.][j]
   var y:float=[-50.,h*.39,h*(.78+slope*.056),h][j]
   var val=ice if j==3 else tint
   var haze:float=[.29,.49,.59,.56][j]
   if chapter in [2,8,9]:haze*=.59
   var col=val.lerp(mist,haze+.15).darkened(.041+.037*slope)
   st.set_color(col);st.add_vertex(p*r+Vector3.UP*y+side*width*(j*.31))
   if k<count and j<3:
    var n=k*4+j
    for a in [n,n+4,n+1,n+1,n+4,n+5]:st.add_index(a)
 var obj=MeshInstance3D.new();obj.mesh=st.commit();obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=false;mat.disable_fog=true;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 obj.material_override=mat;sky_dial.add_child(obj)
func _skyline()->void:
 sky_dial=Node3D.new();sky_dial.name="Firmament";add_child(sky_dial)
 _distant_range()
 var luna=SphereMesh.new();luna.radius=1;luna.height=2;luna.radial_segments=36;luna.rings=18
 var moon=MeshInstance3D.new();moon.mesh=luna;moon.position=Vector3(24.0,29.0,135.0)
 moon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var orb=_mat("""shader_type spatial;
 render_mode unshaded, fog_disabled;
 uniform sampler2D spots:repeat_enable,filter_linear_mipmap_anisotropic;
 uniform vec4 albedo:source_color;
 uniform vec4 atmosphere:source_color;
 uniform float planet;
 uniform float earth;
 void fragment(){
  float edge=pow(1.0-clamp(dot(NORMAL,VIEW),0.,1.),1.8);
  float level=texture(spots,UV*vec2(2.5,2.5)+vec2(TIME*.003,0.)).r;
  vec3 clouds=mix(albedo.rgb,atmosphere.rgb,.55*smoothstep(.43,.58,level));
  if(earth>.5){
   float sea=texture(spots,UV*vec2(1.62,1.11)+vec2(TIME*.001,0.)).r;
   float cloud=texture(spots,UV*vec2(3.21,6.99)+vec2(TIME*.002,0.)).r;
   vec3 planet_tint=mix(albedo.rgb,vec3(.16,.53,.27),smoothstep(.495,.529,sea));
   clouds=mix(planet_tint,vec3(.91,.97,.99),smoothstep(.55,.69,cloud)*.89);
  }
  float lit=clamp(.65-dot(NORMAL,normalize(vec3(.64,-.77,.13)))*.5,.08,1.0);
  ALBEDO=mix(albedo.rgb*1.44,clouds*lit,planet)+edge*atmosphere.rgb*.84;
 }""")
 orb.set_shader_parameter("spots",grain);orb.set_shader_parameter("albedo",Color("#488be0") if chapter==9 else palette[8] if chapter in [2,3,7,8] else Color("#ffe985"))
 orb.set_shader_parameter("atmosphere",Color("#91f5ff") if chapter==9 else palette[3])
 orb.set_shader_parameter("planet",1.0 if chapter in [8,9] else 0.0)
 orb.set_shader_parameter("earth",1.0 if chapter==9 else 0.0)
 moon.material_override=orb;moon.scale=Vector3.ONE*(21.0 if chapter==9 else 13.0 if chapter==8 else 7.6);sky_dial.add_child(moon)
 if chapter==2:moon.hide()
 if chapter in [0,1,4,5,6]:
  var clouds=MultiMesh.new();clouds.transform_format=MultiMesh.TRANSFORM_3D;clouds.mesh=library["leaf"];clouds.instance_count=56
  for i in range(56):
   var x=-163.0+int(i/8)*45.0+rng.randf_range(-12,12)
   var y=23.0+11*sin(floori(i/8)*4.34+phase)+rng.randf_range(0,5)
   var base=Vector3(x,y,rng.randf_range(106,122))
   clouds.set_instance_transform(i,Transform3D(Basis().scaled(Vector3(rng.randf_range(5,14),rng.randf_range(3,8),8)),base))
  near_cloud=MultiMeshInstance3D.new();near_cloud.multimesh=clouds
  var cm=StandardMaterial3D.new();cm.albedo_color=Color("#fff8ed");cm.vertex_color_use_as_albedo=true
  cm.cull_mode=BaseMaterial3D.CULL_DISABLED;cm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  near_cloud.material_override=cm;near_cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;sky_dial.add_child(near_cloud)
 elif chapter in [8,9]:
  var stars=MultiMesh.new();stars.transform_format=MultiMesh.TRANSFORM_3D;stars.mesh=library["rock"];stars.instance_count=264
  for i in range(stars.instance_count):
   var base=Vector3(rng.randf_range(-145,145),rng.randf_range(1.0,90.0),rng.randf_range(105,138))
   stars.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*rng.randf_range(.076,.29)),base))
  var st=MultiMeshInstance3D.new();st.multimesh=stars;st.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var sm=StandardMaterial3D.new();sm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;sm.disable_fog=true;sm.albedo_color=Color("#f4fdff");st.material_override=sm;sky_dial.add_child(st)
func tick(dt:float,distance:float)->void:
 if not is_instance_valid(world):return
 clock+=dt
 var p:Vector3=world.position_at(distance)
 if is_instance_valid(sky_dial):sky_dial.position=p
 if is_instance_valid(near_cloud):near_cloud.position.x=sin(clock*.041)*18.0
 for rotor in rotors:
  if absf(float(rotor.get_meta("distance"))-distance)<126.0:rotor.rotation.z=.51+clock*.61
 if is_instance_valid(debris):
  debris.position=p
  debris.visible=profile!=3
 if absf(distance-last_d)<2.0:return
 last_d=distance
 for item in tick_items:
  if not is_instance_valid(item):continue
  var shown=absf(float(item.get_meta("distance"))-distance)<136.0
  item.visible=shown
  item.process_mode=Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
