extends SceneTree
# Construire hors ligne les cartes répétables utilisées par SurfaceDetail.
# godot --headless --path . -s res://tools/prepare_materials.gd
const N=1024
func noise_map(seed_value:int,freq:float,octaves:int,stones:bool=false)->Image:
 var source=FastNoiseLite.new()
 source.seed=seed_value;source.frequency=freq;source.fractal_octaves=octaves
 if stones:
  source.noise_type=FastNoiseLite.TYPE_CELLULAR
  source.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB
  source.fractal_type=FastNoiseLite.FRACTAL_NONE
 return source.get_seamless_image(N,N,false,false,.25)
func write(id:String,img:Image):
 var data=img.save_webp_to_buffer(true,.93)
 var f=FileAccess.open("res://assets/textures/"+id+".wtx",FileAccess.WRITE)
 f.store_buffer(data);f.close()
 print(id," ",data.size())
func _initialize():
 var fines=noise_map(539,.305,3)
 var broad=noise_map(289,.014,5)
 var stone=noise_map(977,.049,1,true)
 var soil=Image.create(N,N,false,Image.FORMAT_RGB8)
 var plank=Image.create(N,256,false,Image.FORMAT_RGB8)
 var fabric=Image.create(N,N,false,Image.FORMAT_RGB8)
 var glaze=Image.create(N,N,false,Image.FORMAT_RGB8)
 var metal=Image.create(256,N,false,Image.FORMAT_RGB8)
 for y in N:
  for x in N:
   var n=fines.get_pixel(x,y).r-.5
   var wav=broad.get_pixel(x,y).r-.5
   var crack=stone.get_pixel(x,y).r
   var grit=clampf(.50+.49*n+.40*wav+.24*(smoothstep(.02,.18,crack)-.7),.02,.98)
   soil.set_pixel(x,y,Color(grit,grit,grit))
   var thread=.034*sin(TAU*x/8.+wav*.57)+.036*cos(TAU*y/8.+wav*.47)
   var weave=.925+thread+.048*n+.084*wav+.036*cos(TAU*(x+y)/16.)
   fabric.set_pixel(x,y,Color(weave,weave*.99,weave*.97))
   var fleck=.925+.12*wav+.075*n+.044*sin(wav*18.+.4*sin(TAU*y/64.))
   glaze.set_pixel(x,y,Color(fleck*.99,fleck,clampf(fleck+.021*wav,0.,1.)))
   if y<256:
    var knot=Vector2((x-432.)/78.,(y-138.)/25.).length()
    var fiber=y*.37+wav*.6+3.*broad.get_pixel(x/5,y*3).r+6.*exp(-knot*knot)
    var age=sin(fiber)*.043+sin(fiber*4.)*.044+sin(fiber*8.)*.02
    var stain=.93+age+wav*.14+n*.13-.21*exp(-knot*knot*2.)
    var plate=smoothstep(.096,.12,absf(absf(float(x)/N-.5)-.28))
    stain*=.73+.27*plate
    plank.set_pixel(x,y,Color(stain,stain*.955,stain*.88))
   if x<256:
    var edge=absf(float(x)/255.-.5)
    var brush=fines.get_pixel(x,y/14).r-.5
    var iron=.95+brush*.11+.08*n-.25*smoothstep(.25,.48,edge)
    metal.set_pixel(x,y,Color(iron,iron*.995,iron*(1.-smoothstep(.31,.5,edge)*.14)))
 write("terrain",soil);write("bois",plank);write("acier",metal);write("tissu",fabric);write("patine",glaze)
 quit()
