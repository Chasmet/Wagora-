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
# La section reste plus étroite que le rayon des virages. Un éventail
# de terrain de 68 m par côté se repliait sur les rails des grands lacets.
const X_GRID=[-8.3,-8.1,-7.8,-7.4,-7.0,-6.6,-6.1,-5.7,-4.7,-3.5,-2.5,-1.7,-1.1,0.,1.1,1.7,2.5,3.5,4.7,5.7,6.1,6.6,7.0,7.4,7.8,8.1,8.3]
const DECK=3.35
var basin_y:=0.
var bounds:AABB
var lane=PackedVector2Array()
var lane_width=PackedFloat32Array()
var crest_d:=-100.
var plunge:=0.
# Les lieux suivent les huit étapes nommées dans Story.NAMES. Le chapitre
# choisit les matières, le lieu choisit le relief, les repères et les vues.
enum { DEPOT, PRAIRIE, MILL, PASSAGE, QUARRY, RAVINE, QUAY, ARENA,
 WATER, GROVE, LANTERNS, CONVOY, SIGNALS, FOUNDRY, GEYSERS, RINGS, TOWERS }
const PLACES=[
 [DEPOT,PRAIRIE,MILL,PASSAGE,QUARRY,RAVINE,QUAY,ARENA],
 [WATER,PRAIRIE,GROVE,LANTERNS,RAVINE,CONVOY,QUAY,ARENA],
 [DEPOT,LANTERNS,SIGNALS,PASSAGE,QUARRY,FOUNDRY,RINGS,ARENA],
 [WATER,PRAIRIE,GEYSERS,RAVINE,FOUNDRY,QUAY,SIGNALS,ARENA],
 [QUAY,DEPOT,WATER,PASSAGE,GROVE,CONVOY,MILL,ARENA],
 [PRAIRIE,QUAY,DEPOT,QUARRY,RAVINE,CONVOY,SIGNALS,ARENA],
 [RAVINE,TOWERS,GROVE,QUAY,SIGNALS,RINGS,DEPOT,ARENA],
 [FOUNDRY,WATER,DEPOT,RINGS,SIGNALS,CONVOY,PASSAGE,ARENA],
 [RAVINE,WATER,QUARRY,DEPOT,RINGS,QUAY,CONVOY,ARENA],
 [DEPOT,PASSAGE,QUAY,TOWERS,LANTERNS,PRAIRIE,RINGS,ARENA]
]
var place:int
var stations:Array[float]=[]
var grove_scale:=1.0
var ridge_scale:=1.0
var crest_scale:=1.0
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
var habitat_time:=-1.
static var grain:ImageTexture
static var shared_meshes:Dictionary={}
func populate(w,ch:int,seed_id:int,quality:int)->void:
 world=w;chapter=clampi(ch,0,9);route=seed_id;profile=clampi(quality,0,3)
 length_m=w.total
 phase=fmod(absf(float(seed_id))*0.6154+ch*1.381,TAU)
 rng.seed=60013+seed_id*7527+ch*607
 noise.seed=827+seed_id*277+ch*404;noise.frequency=0.13;noise.fractal_octaves=3
 for c in PAL[chapter]:palette.append(Color("#"+c))
 place=PLACES[chapter][route]
 river_edge=1.0 if cos(phase)>=0.0 else -1.0
 _district()
 _survey()
 mist=palette[3].lerp(palette[4],0.35)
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

# Le tablier se termine avant la séparation et reprend après la jonction.
# Le rayon est calculé dans l’espace disponible, même sur les routes courtes.
func _crossing(from_m:float,to_m:float)->void:
 var a=maxf(3.,from_m);var b=minf(length_m-31.,to_m)
 if a<world.branch_start:b=minf(b,world.branch_start-6.)
 else:a=maxf(a,world.branch_start+30.)
 if world.loop.index>=0:b=minf(b,world.loop.mid-24.)
 if b-a>=15.:spans.append(Vector2((a+b)*.5,(b-a)*.5))

func _district()->void:
 var fork:float=world.branch_start
 var departure=7.0
 var arrival=length_m-33.
 match place:
  DEPOT:
   stations.assign([departure,38.])
   _crossing(fork+36.,fork+58.)
   palette[3]=palette[3].lerp(Color("#ffd499"),.21)
  PRAIRIE:
   # Horizon dégagé, sans ouvrage au ras de la voie.
   grove_scale=.44;ridge_scale=.34;crest_scale=.60
   palette[0]=palette[0].lerp(palette[1],.38)
   palette[6]=palette[6].lerp(palette[1],.26)
  MILL:
   _crossing(40.,68.);grove_scale=.58;ridge_scale=.53
   palette[6]=palette[6].lerp(palette[7],.28)
  PASSAGE:
   ridge_scale=1.22;grove_scale=.36
   palette[3]=palette[3].lerp(palette[4],.56)
   palette[0]=palette[0].lerp(palette[2],.54)
  QUARRY:
   grove_scale=.17;ridge_scale=1.34;crest_scale=1.19
   if chapter==0:
    palette[2]=Color("#ddd6bd");palette[0]=Color("#c1b990")
  RAVINE:
   _crossing(13.,fork-6.)
   ridge_scale=.71;grove_scale=.25;crest_scale=1.23
  QUAY:
   stations.assign([departure,22.,arrival])
   _crossing(38.,64.)
   _crossing(fork+30.,arrival-10.)
   grove_scale=.32;ridge_scale=.5
   palette[3]=palette[3].lerp(palette[9],.25)
  WATER:
   _crossing(4.,33.);_crossing(49.,fork-6.);_crossing(fork+30.,arrival)
   grove_scale=.46;ridge_scale=.44;crest_scale=.66
   palette[4]=palette[4].lerp(palette[9],.30)
  GROVE:
   grove_scale=1.12;ridge_scale=.48
   palette[3]=palette[3].lerp(palette[6],.23)
  LANTERNS:
   _crossing(25.,49.)
   palette[3]=palette[3].lerp(palette[2],.49)
   palette[4]=palette[4].darkened(.36)
  CONVOY:
   _crossing(fork+31.,arrival-5.)
   stations.assign([arrival]);grove_scale=.47
  SIGNALS:
   _crossing(12.,32.);_crossing(fork-32.,fork-6.)
   grove_scale=.32;crest_scale=.71
  FOUNDRY:
   stations.assign([departure])
   _crossing(38.,fork-6.)
   palette[3]=palette[3].lerp(palette[9],.4)
   grove_scale=.18
  GEYSERS:
   _crossing(14.,42.);_crossing(fork+32.,arrival)
   grove_scale=.31;ridge_scale=.66
  RINGS:
   grove_scale=.44;ridge_scale=.40;crest_scale=.72
   palette[3]=palette[3].lerp(palette[7],.28)
  TOWERS:
   _crossing(44.,fork-6.);stations.assign([departure])
   grove_scale=.26;ridge_scale=.49
  ARENA:
   # Arrière-plan épuré à l'approche du boss.
   grove_scale=.22;crest_scale=1.14;ridge_scale=.67
   palette[3]=palette[3].lerp(Color("#f3705c"),.36)
   palette[4]=palette[4].darkened(.25)
   palette[0]=palette[0].lerp(palette[2],.48)

func _survey()->void:
 # Un seul fond de vallée sous le point le plus bas du tracé. Il reste
 # horizontal en virage, même lorsque la voie suivante se trouve 30 m plus bas.
 bounds=AABB(world.position_at(0.),Vector3.ZERO)
 for i in range(ceili(length_m*.5)+1):
  var d=minf(2.*i,length_m)
  var p:Vector3=world.position_at(d)
  bounds=bounds.expand(p)
  lane.append(Vector2(p.x,p.z))
  lane_width.append(7. if absf(d-world.branch_start-12.)<16. else 5. if _loop_open(d) else 3.8)
  var drop:float=world.position_at(d-15.).y-world.position_at(d+15.).y
  if drop>plunge:
   plunge=drop;crest_d=d
 basin_y=bounds.position.y-(36. if chapter in [5,6,9] else 21. if place in [WATER,QUAY] else 29.)
 if plunge<9.:return
 # Créer un viaduc autour de la plongée. Les portées voisines ne doivent
 # jamais se superposer ni mordre sur la zone réservée aux aiguillages.
 var a=maxf(5.,crest_d-15.);var b=minf(crest_d+16.,length_m-29.)
 if crest_d<world.branch_start:b=minf(b,world.branch_start-6.)
 else:a=maxf(a,world.branch_start+30.)
 if world.loop.index>=0:b=minf(b,world.loop.mid-24.)
 if b-a<15.:return
 for i in range(spans.size()-1,-1,-1):
  var v=spans[i]
  if b<v.x-v.y-5. or a>v.x+v.y+5.:continue
  a=minf(a,v.x-v.y);b=maxf(b,v.x+v.y);spans.remove_at(i)
 _crossing(a,b)

func _clear_lane(p:Vector3,radius:float)->bool:
 # Test au chargement du secteur, jamais par image. Une falaise peut
 # sembler à bonne distance ici et couper la voie 40 m plus loin.
 var q=Vector2(p.x,p.z)
 for i in lane.size():
  var r=radius+lane_width[i]
  if q.distance_squared_to(lane[i])<r*r:return false
 return true

func _vista(d:float)->bool:
 return absf(d-crest_d)<26. or absf(world.position_at(d+5.).y-world.position_at(d-5.).y)>4.4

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
 if over_bridge(d) and absf(x)<=DECK:return rail_y-0.18
 return _elevation(d,x,rail_y,_depth(d))
func _elevation(d:float,x:float,rail_y:float,gap:float)->float:
 var a=absf(x)
 # Un ballast commun empêche la pente du talus de masquer la voie extérieure.
 if a<=5.7 and absf(d-world.branch_start-12.)<=15.:return rail_y-.33
 var roll=sin(d*0.095+x*0.21+phase)*0.46+cos(d*0.15-x*0.15)*0.3
 var n=noise.get_noise_2d(d,x)
 var floor_y=rail_y-0.33+smoothstep(1.6,5.0,a)*(0.18+0.18*roll+0.17*n)
 # Une lèvre irrégulière porte la végétation, suivie d’une paroi à pic.
 # Au centre d’un viaduc le relief disparait complètement sous l’eau.
 if a>5.7:
  var lip=6.9+.38*sin(d*.19+phase)*signf(x)+.23*n
  floor_y+=smoothstep(5.7,6.8,a)*(.45+.57*roll+.72*n)
  var fall=smoothstep(lip,8.3,a)
  floor_y=lerpf(floor_y,basin_y-3.,fall)
 return lerpf(floor_y,basin_y-3.,gap)
func _side_pos(d:float,x:float)->Vector3:
 return world.position_at(d)+world.right_at(d)*x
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
# Fréquence du sol, relief, densité des strates et vitesse du courant.
# Les teintes restent celles du chapitre et du secteur.
const SURFACES=[
 Vector4(.097,.82,.39,.84), Vector4(.079,1.04,.26,.56),
 Vector4(.113,1.18,.79,.42), Vector4(.094,1.22,.56,.25),
 Vector4(.132,.67,.91,1.25), Vector4(.081,.58,.31,.36),
 Vector4(.069,.71,.64,.65), Vector4(.148,1.09,.98,.18),
 Vector4(.104,1.13,.48,.51), Vector4(.062,.88,.18,.35)
]
var relief_map:Texture2D
func _surface_mat(code:String,finish:String)->ShaderMaterial:
 # Compiler le shader initial seul sur les profils Équilibré et Performance.
 if profile>=2:return _mat(code)
 if not relief_map:relief_map=preload("res://game/SurfaceDetail.gd").terrain()
 if not relief_map:return _mat(code)
 var uniforms="""
 uniform sampler2D relief_map:repeat_enable,filter_linear_mipmap;
 uniform vec4 surface_style;
 void fragment(){"""
 var mat=_mat(code.trim_suffix("}").replace("void fragment(){",uniforms)+finish+"}")
 mat.set_shader_parameter("relief_map",relief_map)
 mat.set_shader_parameter("surface_style",SURFACES[chapter])
 return mat

func _materials()->void:
 if not is_instance_valid(grain):
  var tex=FastNoiseLite.new();tex.frequency=0.043;tex.fractal_octaves=5;tex.seed=410
  var img=tex.get_seamless_image(512,512,false,false,0.25)
  img.generate_mipmaps();grain=ImageTexture.create_from_image(img)
 stone_mat=StandardMaterial3D.new();stone_mat.vertex_color_use_as_albedo=true
 stone_mat.vertex_color_is_srgb=false;stone_mat.roughness=0.8;stone_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 crag_mat=_surface_mat("""shader_type spatial;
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
  vec3 rock_tint=COLOR.rgb*(.47+.40*weathering+.14*grain+.13*micro)*mix(.77,1.05,fissures);
  ALBEDO=rock_tint;
  ROUGHNESS=.97;
 }""","""
  float near_field=1.-smoothstep(24.,104.,length(VERTEX));
  vec2 face_uv=vec2(pos.x*.92-pos.z*.41,pos.y+pos.z*.19);
  float relief=texture(relief_map,face_uv*surface_style.x*.79).r-.5;
  float seam=fract((pos.y+weathering*1.65+relief*.42)*surface_style.z);
  float layer=smoothstep(.04,.18,seam)*(1.-smoothstep(.72,1.,seam));
  float ridge=relief*.73+(layer-.56)*.19;
  ALBEDO=rock_tint*(1.+ridge*surface_style.y*near_field);
  NORMAL=normalize(NORMAL-vec3(dFdx(ridge),dFdy(ridge),0.)*(.54*near_field));
 """)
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
 pool_mat=_surface_mat("""shader_type spatial;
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
  vec3 shimmer=water*(.14+thermal*.86)+crest.rgb*foam*.28;
  ALBEDO=water; EMISSION=shimmer;
  NORMAL=normalize(NORMAL+vec3(ripple-.5,0.,swell-.5)*.24);
  ROUGHNESS=.28;
 }""","""
  float near_field=1.-smoothstep(42.,123.,length(VERTEX));
  vec2 stream=vec2(p.x*.054+p.y*.021,p.y*.108-p.x*.036);
  stream+=vec2(.014,-.026)*TIME*surface_style.w+vec2(ripple,swell)*.037;
  float wake=texture(relief_map,stream).r-.5;
  float glint=smoothstep(.10,.31,wake+.32*(swell-.5))*near_field;
  vec3 froth=crest.rgb*glint*(.16+.42*foam);
  ALBEDO=water*(1.+wake*.36*near_field)+froth;
  EMISSION=shimmer+froth*(.15+.86*thermal);
  NORMAL=normalize(NORMAL-vec3(dFdx(wake),dFdy(wake),0.)*(.32*near_field));
  ROUGHNESS=.28+near_field*(.11*wake-.06*glint);
 """)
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
 var mat=_surface_mat("""shader_type spatial;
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
  vec3 earth=COLOR.rgb*(.55+.48*large+.28*small+.17*detail)*mix(.89,1.08,pebbles);
  float matte=.83+.15*detail;
  ALBEDO=earth; ROUGHNESS=matte;
  NORMAL=normalize(NORMAL+vec3(dFdx(detail),dFdy(detail),0.)*.095);
 }""","""
  float near_field=1.-smoothstep(9.,44.,length(VERTEX));
  vec2 stone_uv=pos.xz+pos.y*vec2(-.34,.27);
  float relief=texture(relief_map,stone_uv*surface_style.x+vec2(large,small)*.013).r-.5;
  float grain=relief*(.75+.48*pebbles)*surface_style.y;
  ALBEDO=earth*(1.+grain*near_field);
  ROUGHNESS=clamp(matte-.23*grain*near_field,.62,1.);
  NORMAL=normalize(NORMAL-vec3(dFdx(relief),dFdy(relief),0.)*(.62*surface_style.y*near_field));
 """)
 mat.set_shader_parameter("grain_map",grain)
 var ds=1.05 if profile<2 else 1.4
 var sections=ceili(length_m/80.0)
 for k in range(sections):
  var d1=length_m*k/sections;var d2=length_m*(k+1)/sections
  if k==0:d1-=10.0
  if k==sections-1:d2+=12.0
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
    var pos=base+right*x
    pos.y=_elevation(d,x,base.y,gap)
    var patch=0.44+noise.get_noise_2d(d*.37,x*.57)*.74+0.14*sin(d*.53+x)
    var c=palette[0].lerp(palette[1],clampf(patch,0.0,1.0))
    c=c.lerp(palette[2],.84*maxf(smoothstep(1.8,6.6,absf(pos.y-base.y)),1.0-smoothstep(1.0,1.78,absf(x))))
    c=c.lerp(mist,.24*smoothstep(8.,45.,base.y-pos.y))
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
 var sheet=PlaneMesh.new()
 sheet.size=Vector2(bounds.size.x+470.,bounds.size.z+470.)
 sheet.subdivide_width=48;sheet.subdivide_depth=48
 var basin=MeshInstance3D.new();basin.mesh=sheet;basin.material_override=pool_mat
 basin.position=Vector3(bounds.get_center().x,basin_y,bounds.get_center().z)
 basin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(basin)
 var cladding=Color("#665057") if chapter not in [4,5,6] else Color("#bcaa91")
 for v in spans:
  # Le tablier est un ruban continu. Une même largeur de poutre sur
  # chaque côté laissait des trous à l’extérieur des virages serrés.
  var segs=ceili((v.y+1.)*2.)
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var prev:Array[Vector3]=[]
  for i in range(segs+1):
   var d=lerpf(v.x-v.y-1.,v.x+v.y+1.,float(i)/segs)
   var c:Vector3=world.position_at(d)
   var side:Vector3=world.right_at(d)
   var row:Array[Vector3]=[c-side*DECK,c+side*DECK]
   # En virage incliné la diagonale d'une dalle unique traversait
   # les rails. Quatre bandes épousent la pente et les deux rives.
   var top=.36 if i==0 or i==segs else .18
   for x in [-DECK,-1.7,0.,1.7,DECK]:
    st.set_color(cladding.srgb_to_linear());st.add_vertex(c+side*x-Vector3.UP*top)
   for j in [1,0]:
    st.set_color(cladding.srgb_to_linear());st.add_vertex(row[j]-Vector3.UP*.66)
   if i:
    var k=(i-1)*7
    for j in 7:
     var left=k+j;var right=k+(j+1)%7
     for idx in [left,right,left+7,right,right+7,left+7]:st.add_index(idx)
    for j in 2:
     _beam(prev[j]+Vector3.UP*.46,row[j]+Vector3.UP*.46,.11,palette[5])
     _beam(prev[j]-Vector3.UP*.18,row[j]-Vector3.UP*.18,.12,palette[8])
   if i%2==0:
    _beam(row[0]-Vector3.UP*.18,row[1]-Vector3.UP*.18,.063,cladding.lightened(.3))
    for end in row:
     _beam(end-Vector3.UP*.53,end+Vector3.UP*.51,.17,palette[2])
     if i%4==0:_put("rock",end+Vector3.UP*.6,Vector3(.14,.16,.14),palette[8],0.,1)
   if i%9==4:
    var height=c.y-basin_y+1.
    _put("pillar",c-Vector3.UP*height,Vector3(.86,height-.47,.86),cladding)
    for end in row:_beam(c-Vector3.UP*5.,end-Vector3.UP*.49,.45,cladding)
   prev=row
  st.generate_normals()
  var deck=MeshInstance3D.new();deck.mesh=st.commit();deck.material_override=stone_mat
  deck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(deck)
  if chapter not in [6,9] and place in [MILL,RAVINE,WATER,GEYSERS] and v==spans[0]:
   var p=_side_pos(v.x,river_edge*18.)
   if not _clear_lane(p,8.):continue
   var height=p.y-basin_y+rng.randf_range(5.,14.)
   p.y=basin_y
   var yaw:float=world.heading_at(v.x)
   var axis:Vector3=world.right_at(v.x)*river_edge
   _put("cliff",p+axis*4.,Vector3(5.,height,6.),palette[2],yaw)
   for j in range(3):
    var pour=MeshInstance3D.new();var mesh=QuadMesh.new();mesh.size=Vector2(2.6,height+1.);mesh.subdivide_width=4;mesh.subdivide_depth=8
    var lip=p-axis*1.1+Vector3.BACK.rotated(Vector3.UP,yaw)*(j-1)*1.77
    pour.mesh=mesh;pour.material_override=falls_mat;pour.position=lip+Vector3.UP*(height*.5-.66)
    pour.rotation.y=yaw+PI*.5+float(j-1)*.47;pour.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pour.visibility_range_end=132;add_child(pour)
    _put("rock",lip-1.6*axis,Vector3(1.7,.58,1.25),palette[8].lerp(Color.WHITE,.8) if chapter not in [3,7] else palette[8],yaw,1)
func _villages()->void:
 var vistas=1 if place in [PRAIRIE,RAVINE,ARENA] else 3 if place in [DEPOT,QUAY,FOUNDRY] else 2
 for i in vistas:
  var d=length_m*(.34+.20*sin(phase)+i)/vistas
  var sign_x=1.0 if (i+route)%2==0 else -1.0
  # GLB panoramas are up to 67 m wide and 89 m deep. Keep their entire
  # projected volume beyond every bend they span, including the road shoulders.
  var p:Vector3=world.position_at(d)
  p.x=bounds.end.x+34.0 if sign_x>0. else bounds.position.x-34.0
  p.y=basin_y-.12;p.z-=19.
  var item=world.spawn_asset(Chapters.world_path(chapter,"Panorama-anime"),self,p,0.0,Vector3.ONE*.65,"Ambiance")
  if item:
   item.name="Panorama_%d"%i;item.set_meta("distance",d);tick_items.append(item)
 # Une gare est orientée de face et centrée sur ses 8 m de quai.
 for i in stations.size():
  var d=stations[i]
  if _loop_open(d,8.) or over_bridge(d) or _vista(d):continue
  var sign_x:float=SIDES[(chapter+route+i)%2]
  if not _clear_lane(_side_pos(d,8.6*sign_x),4.4):
   sign_x=-sign_x
   if not _clear_lane(_side_pos(d,8.6*sign_x),4.4):continue
  var yaw:float=world.heading_at(d)+(PI if sign_x<0. else 0.)
  var pos:Vector3=_side_pos(d,5.6*sign_x)-Vector3.BACK.rotated(Vector3.UP,yaw)*4.
  var station=world.spawn_asset(Chapters.world_path(chapter,"Gare-anime"),self,pos,yaw,Vector3.ONE,"Ambiance")
  if station:
   # Les gares se prolongent sur pilotis sur les terrains bas.
   for offset in [1.,7.]:
    var pier=pos+Vector3(4.5,0.,offset).rotated(Vector3.UP,yaw)
    _foundation(pier,yaw,.32)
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
  p.y=basin_y+2.
  var w=minf(span*.335,rng.randf_range(14.0,27.0))
  if not _clear_lane(p,w*1.6):continue
  var h:float=HEIGHTS[chapter]*(0.68+rng.randf()*.78)*crest_scale+bounds.size.y*.85+23.
  var yaw=rng.randf_range(-PI,PI)
  var tint=Color.WHITE.lerp(palette[4],rng.randf_range(.04,.31))
  _put(key,p,Vector3(w,h,w*1.02),tint,yaw)
  if chapter in [0,5] and i%2==1:
   var snow_scale=.29 if chapter==0 else .44
   _put("peak",p+Vector3.UP*h*(1.-snow_scale),Vector3(w*.42,h*snow_scale*1.24,w*.42),Color("#eaf3ff"),yaw)
  if chapter==2:
   var q=_side_pos(d,sign_x*23.)
   if not _clear_lane(q,11.):continue
   var height=q.y-basin_y+rng.randf_range(15.,23.)
   q.y=basin_y
   _put("cliff",q,Vector3(rng.randf_range(6.2,8.0),height,7.6),palette[2],yaw)
 # Bring the distant skyline past the last rail.
 var terminus:Vector3=world.position_at(length_m)
 for i in range(11):
  var far_pos=terminus+Vector3((i-5)*19.0,-11,rng.randf_range(58,91))
  far_pos.y=basin_y+1.
  _put(key,far_pos,Vector3(23.,HEIGHTS[chapter]*rng.randf_range(.87,1.56)*crest_scale+bounds.size.y*.75+25.,24.),Color("#cfd8f5"),rng.randf()*TAU)
 # Alternate cliff faces and valley views. Each bench carries a sloping spine
 # and a lower rock spur on the same MultiMesh, with open views of waterfalls.
 var shelf_count=ceili(length_m*.186*density*ridge_scale)
 for i in range(shelf_count):
  var d=clampf((i+.5)*length_m/shelf_count+rng.randf_range(-2.2,2.2),5.,length_m-3.)
  var sign_x:float=SIDES[i%2]
  if _depth(d)>.4 and sign_x==river_edge:continue
  var gorge=sin(d*.043+phase)*sign_x
  if chapter!=2 and gorge<-.13 and i%5!=1:continue
  var x=rng.randf_range(12.1,25.5)*sign_x
  var p=_side_pos(d,x)
  var h:float=LEDGE_HEIGHT[chapter]*rng.randf_range(.43,1.15)
  if _vista(d) or over_bridge(d):h=-rng.randf_range(9.,22.)
  h=maxf(5.,h+p.y-basin_y)
  p.y=basin_y
  var w=minf(absf(x)*.278,rng.randf_range(3.2,7.8))
  if not _clear_lane(p,w*1.65):continue
  var yaw=rng.randf()*TAU
  var tint=Color.WHITE.lerp(palette[1],rng.randf()*.25)
  _put(key,p+Vector3.DOWN*1.15,Vector3(w,h,w*1.17),tint,yaw)
  if profile<2 and i%3!=0:
   var spur=p+Vector3(w*.43*sign_x,-.33,w*.87)
   if _clear_lane(spur,w*1.34):_put(key,spur,Vector3(w*.72,h*.63,w*.92),tint.lerp(mist,.24),yaw+.56)
  if chapter in [1,4] and i%3==0:
   _put("rock",p+Vector3.UP*(h*.93-.8),Vector3(w*.49,.74,w*.46),palette[6],yaw)
  if chapter in [2,3,4,5,9]:
   _crystals(p+Vector3.UP*(h*.84-1.),w*.58,palette[7 if i%2==0 else 8],yaw)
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
func _near_station(d:float)->bool:
 for stop in stations:
  if absf(stop-d)<9.:return true
 return false
func _edges()->void:
 var quality:float=[1.0,.82,.59,.42][profile]
 var count=ceili(length_m*quality*grove_scale*(.34 if chapter in [0,1,5,8] else .22))
 for i in range(count):
  var d=rng.randf_range(1.0,length_m-2.0)
  var x:float=rng.randf_range(5.96,6.6)*SIDES[i%2]
  if over_bridge(d) or _vista(d) or _loop_open(d,4.) or _near_station(d):continue
  if place==MILL and absf(x)<14. and (absf(d-27.)<7. or absf(d-63.)<7.):continue
  if place==CONVOY and d<39. and x*river_edge>0. and absf(x)<12.:continue
  if absf(d-world.branch_start-12.)<18. and absf(x)<10.:continue
  var p=_site(d,x)
  if p.y<world.position_at(d).y-1.6:continue
  var yaw=rng.randf()*TAU
  var h=rng.randf_range(3.1,7.3)
  if chapter in [0,1,4,5,8]:
   if chapter==1:h*=1.25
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
  var x:float=rng.randf_range(2.15,6.3)*SIDES[i%2]
  if absf(x)<6.5 and absf(d-world.branch_start-12.)<14.:continue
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
# Silhouettes propres aux lieux du récit, assemblées en lots existants.
# Les portiques restent à plus de six mètres au-dessus de la voie.
func _foundation(p:Vector3,yaw:float,radius:float)->void:
 var height=maxf(.1,p.y-basin_y+1.)
 _put("pillar",p-Vector3.UP*height,Vector3(radius,height,radius),palette[2],yaw)

func _district_landmarks()->void:
 var origin:float=world.branch_start
 var accent=palette[8]
 var stone=palette[2]
 var timber=palette[5]
 var warm=palette[7]
 match place:
  PASSAGE:
   # Galerie à claire-voie. Les six travées suivent la courbe du relief.
   for i in 7:
    var d=14.+6.*i
    if _vista(d) or over_bridge(d):continue
    var c:Vector3=world.position_at(d)
    var right:Vector3=world.right_at(d)
    var yaw:float=world.heading_at(d)
    var height=7.8+.6*cos(i*.9)
    for side in SIDES:
     var post=c+right*side*6.2
     var knee=post+Vector3.UP*(height-1.6)
     var ridge=c+right*side*3.6+Vector3.UP*height
     _beam(post-Vector3.UP*2.,knee,.70,stone)
     _beam(knee,ridge,.65,timber)
     _put("box",knee-right*side*.4,Vector3(.32,.54,.42),warm if i%3==2 else accent,yaw,1)
    _put("box",c+Vector3.UP*height,Vector3(8.1,.43,6.6),stone,yaw)
    _put("box",c+Vector3.UP*(height-.24),Vector3(6.6,.08,.19),accent,yaw,1)
  QUARRY:
   for i in 13:
    var d=11.+4.7*i
    var sign_x:float=SIDES[i%2]
    var p=_side_pos(d,10.*sign_x)-Vector3.UP*2.
    var yaw:float=world.heading_at(d)
    if not _clear_lane(p,5.6):continue
    _foundation(p,yaw,2.4)
    var h=7.+4.3*sin(.68*i)
    if chapter==0:
     _put("cliff",p,Vector3(3.2,h,4.),stone,yaw)
     _put("rock",p+Vector3.UP*h*.92,Vector3(1.9,.52,1.8),palette[1],yaw)
    else:_crystals(p,h,accent if i%3 else warm,yaw)
  RAVINE:
   # Câbles du grand viaduc, avec suspentes de longueurs différentes.
   for side in SIDES:
    var previous=Vector3.ZERO
    for i in 15:
     var t=i/14.
     var d=lerpf(14.,origin-7.,t)
     var root:Vector3=world.position_at(d)+world.right_at(d)*DECK*side
     var tip=root+Vector3.UP*(1.9+7.*pow(2.*t-1.,2.))
     _beam(root-Vector3.UP*.13,tip,.45 if i in [0,14] else .067,stone)
     if i:_beam(previous,tip,.15,timber)
     if i in [0,14]:_put("quartz",tip,Vector3(.51,1.38,.51),accent,0.,1)
     previous=tip
  RINGS,LANTERNS,SIGNALS:
   for i in (5 if place==RINGS else 9):
    var d=15.+i*(11. if place==RINGS else 6.)
    var c:Vector3=world.position_at(d)
    var side:Vector3=world.right_at(d)*SIDES[i%2]
    var yaw:float=world.heading_at(d)
    var h=4.+1.9*sin(i*1.1)
    if place==RINGS:
     _put("loop",c+Vector3.UP,Vector3.ONE*6.8,stone,yaw,0,PI*.5)
     _put("loop",c+Vector3.UP,Vector3.ONE*6.5,warm if i==2 else accent,yaw,1,PI*.5)
    elif place==LANTERNS:
     for j in 4:
      var p=c+side*(4.5+.25*j)+Vector3.UP*(h+.53*j)
      _put("rock",p,Vector3(.31,.44,.28),warm if j%2 else accent,yaw,1)
      _put("box",p+Vector3.UP*.33,Vector3(.46,.13,.46),timber,yaw)
    else:
     var post=c+side*5.7
     _foundation(post,yaw,.18)
     _beam(post,post+Vector3.UP*h,.33,stone)
     _put("loop",post+Vector3.UP*h,Vector3.ONE*1.34,accent,yaw,1,PI*.5)
     _put("rock",post+Vector3.UP*h,Vector3.ONE*.44,warm,yaw,1)
  CONVOY:
   for i in 5:
    var d=10.+i*5.6
    var p=_side_pos(d,7.3*river_edge)
    var yaw:float=world.heading_at(d)
    _foundation(p-Vector3.UP*.15,yaw,1.3)
    _put("box",p-Vector3.UP*1.29,Vector3(3.4,2.4,5.6),stone,yaw)
    _put("box",p+Vector3.UP*1.1,Vector3(2.5,1.46,4.6),timber,yaw)
    _put("box",p+Vector3.UP*1.84,Vector3(2.66,.19,4.74),accent,yaw)
    _put("rock",p+Vector3.UP*2.06,Vector3(1.15,.85,1.79),palette[6] if chapter==1 else palette[1],yaw)
    for j in [-1.,1.]:
     _put("box",p+Vector3.UP*1.1+Vector3.BACK.rotated(Vector3.UP,yaw)*j*1.23,Vector3(2.59,1.52,.23),stone,yaw)
  GEYSERS,FOUNDRY,TOWERS,ARENA:
   for i in (3 if place==GEYSERS else 2):
    var d=22.+i*16. if place==GEYSERS else (14.+i*39. if place!=ARENA else length_m-62.+i*31.)
    if absf(d-origin-12.)<21.:continue
    for side in SIDES:
     var p=_side_pos(d,side*9.5)-Vector3.UP*1.9
     var yaw:float=world.heading_at(d)
     _foundation(p,yaw,1.55 if place!=GEYSERS else 1.4)
     if place==GEYSERS:
      _put("pillar",p,Vector3(1.4,2.1,1.4),stone,yaw)
      _put("quartz",p+Vector3.UP*1.68,Vector3(.7,8.+4.*sin(i+side),.7),accent,yaw,3)
     elif place==ARENA:
      _put("pillar",p,Vector3(1.5,9.,1.5),stone,yaw)
      _put("pillar",p+Vector3.UP*8.74,Vector3(1.68,.22,1.68),warm,yaw,1)
      _put("quartz",p+Vector3.UP*9.,Vector3(.8,2.7,.8),accent,yaw,1)
     else:_tower(p,9.+i*4.,yaw,place==FOUNDRY)
  MILL:
   for i in 2:
    var d=27.+i*36.
    var yaw:float=world.heading_at(d)
    var p=_side_pos(d,SIDES[i]*9.7)
    p.y-=1.3
    _foundation(p,yaw,1.65)
    _tower(p,6.7,yaw,false)
    _mill(p+Vector3.UP*5.2+Vector3.FORWARD.rotated(Vector3.UP,yaw)*1.92,yaw,d)

func _landmarks()->void:
 _district_landmarks()
 # Préserver des trouées dans le décor et l’approche des aiguillages.
 var count=4 if place in [GROVE,WATER] else 2 if place in [QUAY,DEPOT,PRAIRIE] else 1
 for i in count:
  var d=length_m*(i+.33+.12*sin(phase+i))/count
  if count==1:d=length_m-41.
  if place==ARENA or _vista(d) or over_bridge(d) or _near_station(d) or absf(d-world.branch_start-12.)<23.:continue
  if _loop_open(d,24. if chapter==2 else 6.):continue
  var sign_x:float=SIDES[(i+absi(route))%2];var heading:float=world.heading_at(d)
  var side:Vector3=world.right_at(d)
  var p=_site(d,sign_x*6.3)
  var center:Vector3=world.position_at(d)
  var h=rng.randf_range(6.8,11.8)
  match chapter:
   0:
    if place!=QUARRY and not over_bridge(d) and p.y>=center.y-1.6:
     _tree(p,h*.8,heading,i*9+2)
     _tree(_site(d+4.,sign_x*6.2),h*.63,heading,i*9+3)
   1:
    h=maxf(9.0,h)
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
    if not _clear_lane(volcano,15.):continue
    _foundation(volcano,heading,8.)
    _put("peak",volcano,Vector3(11,h*1.65,11),palette[2],heading)
    for j in range(5):
     var v=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5)
     var start=volcano+Vector3.UP*h*1.56+v*1.34
     var knee=volcano+Vector3.UP*h*.92+v*5.5
     _beam(start,knee,.47,palette[8],3);_beam(knee,volcano+v*9.5+Vector3.UP*2.1,.68,palette[9],1)
    _put("rock",volcano+Vector3.UP*h*1.59,Vector3(2.43,.57,2.48),palette[8],heading,3)
   4:
    var reef=_side_pos(d,sign_x*15.)+Vector3.UP*(7.5+h*.35)
    if not _clear_lane(reef,7.):continue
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
    if not _clear_lane(island,9.):continue
    _put("spire",island,Vector3(6.7,12.7,6.7),palette[2],heading,0,PI)
    _put("pillar",island,Vector3(6.55,.65,6.55),palette[1],heading)
    _tower(island+Vector3.UP*.65,h*1.34,heading,false)
    _tower(island+side*3.1+Vector3.UP*.65,h*.82,heading,false)
    _put("loop",island,Vector3.ONE*7.0,palette[8],heading,1,.11)
   7:
    p.y=maxf(center.y-1.8,p.y)
    _foundation(p,heading,1.84)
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
  var h=gain*crest*.79*crest_scale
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
 var moon=MeshInstance3D.new();moon.mesh=luna;moon.position=Vector3(47.*cos(phase),25.+13.*sin(phase),135.0)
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
# La faune choisit ses cibles à 9 m autour de son habitat. Les rives
# sont parfois plus courtes. Conserver chaque groupe sur sa berge.
func _habitats()->void:
 var fauna=world.get("fauna")
 if not is_instance_valid(fauna):return
 for e in fauna.creatures:
  if habitat_time<0.:
   var home:float=e.home
   var best=INF
   for i in range(4,int(length_m)-3):
    if absf(i-home)>=best or _depth(i-2.)>0. or _depth(i+2.)>0.:continue
    e.home=float(i);best=absf(i-home)
   e.home_side=clampf(e.home_side,-5.95,5.95)
   e.d=e.home;e.side=e.home_side
   e.target_d=e.home;e.target_side=e.home_side
   fauna._place(e,0.)
  e.target_side=clampf(e.target_side,-6.,6.)
  for v in spans:
   if e.home<v.x:e.target_d=minf(e.target_d,v.x-v.y-2.5)
   else:e.target_d=maxf(e.target_d,v.x+v.y+2.5)
 habitat_time=clock+.25

func tick(dt:float,distance:float)->void:
 if not is_instance_valid(world):return
 clock+=dt
 if clock>=habitat_time:_habitats()
 var p:Vector3=world.position_at(distance)
 if is_instance_valid(sky_dial):sky_dial.position=p
 if is_instance_valid(near_cloud):near_cloud.position.x=sin(clock*.041)*18.0
 for rotor in rotors:
  if absf(float(rotor.get_meta("distance"))-distance)<126.0:rotor.rotation.z=.51+clock*(-.74 if chapter==0 else .61)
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
