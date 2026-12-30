extends RefCounted
# Inversions du Sillage. L'abscisse de sauvegarde reste celle du terrain.
# L'arc réellement suivi est mesuré en mètres à partir de la courbe 3D.
const Route=preload("res://game/Route.gd")
const SCHEDULE=Route.LOOP_SECTORS
const HEIGHT=[8.5,10.5,8.0,12.5,10.0,14.0,12.0,10.0,13.2,15.0]
const WIDTH=[8.5,9.5,8.5,10.0,11.0,10.3,9.5,8.0,11.0,11.4]
const COLORS=["72ffbd","b2ff84","cf8aff","ff8334","6eeeff","b4ecff","ffc75c","ff9846","a38fff","6fffea"]
const STEPS=384
var index=-1
var mid=-1000.0
var length=24.0
var extra=0.0
var coords=PackedVector3Array()
var lengths=PackedFloat32Array()
var side=Vector3.RIGHT
var front=Vector3.BACK
var light_color:Color
var local_h=0.0
var relief=preload("res://game/Heights.gd").new()
# L'abscisse de sauvegarde reste mesurée sur le plan. Le compteur, les
# distances d'alerte et le déplacement intègrent aussi la pente du rail.
var meters=PackedFloat32Array()
const RATE=4
func prepare(segments:Array,total:float,ch:int,sector:int)->void:
 relief.configure(ch,sector,Route.fork_at(ch,sector,total),total,sector in SCHEDULE[ch])
 meters.resize(ceili(total*RATE)+1)
 var previous=relief.sample(0)
 var distance=0.0
 for i in range(1,meters.size()):
  var altitude=relief.sample(float(i)/RATE)
  distance+=Vector2(1.0/RATE,altitude-previous).length()
  meters[i]=distance
  previous=altitude
 if sector not in SCHEDULE[ch]:return
 # Trois rails droits réservés par Route.layout, après la bifurcation.
 index=segments.size()-6
 mid=float(segments[index].start)+4.0
 var seg=segments[index]
 var start:Vector3=segments[index-1].p+Vector3.UP*relief.sample(mid)
 side=Vector3.RIGHT.rotated(Vector3.UP,seg.angle)
 front=Vector3.BACK.rotated(Vector3.UP,seg.angle)
 var mirror=1.0 if (ch+sector)%2==0 else -1.0
 var radius=float(WIDTH[ch])+sin(sector*2)*0.43
 local_h=float(HEIGHT[ch])+0.44*cos(sector)
 length=0
 light_color=Color("#"+COLORS[ch])
 for k in STEPS+1:
  var s=24.0*k/STEPS
  var angle=TAU*clampf((s-8.0)/8.0,0.0,1.0)
  var x=mirror*2.35*(-smoothstep(0.0,8.0,s)+2.0*smoothstep(8.0,16.0,s)-smoothstep(16.0,24.0,s))
  var z=s+radius*sin(angle)
  var y=local_h*(1.0-cos(angle))
  for j in 3:y+=segments[index+j-1].slope*clampf((s-j*8.0)/8.0,0,1)
  var p=start+side*x+front*z+Vector3.UP*y
  if k:length+=coords[-1].distance_to(p)
  coords.append(p);lengths.append(length)
 extra=length-24.0
func contains(d:float)->bool:return index>=0 and absf(mid-d)<=12.0
func measured(d:float)->float:
 var i=clampi(floori(d*RATE),0,meters.size()-2)
 return lerpf(meters[i],meters[i+1],d*RATE-i)
func physical(d:float)->float:
 return measured(d)+extra*clampf((d-mid+12.0)/24.0,0,1)
func advance(d:float,ds:float)->float:
 if ds<=0:return d
 var next=physical(d)+ds
 if index>=0:next-=extra*clampf((next-measured(mid-12.0))/length,0,1)
 var i=clampi(meters.bsearch(next),1,meters.size()-1)
 return (i-1+(next-meters[i-1])/(meters[i]-meters[i-1]))/RATE
func point(d:float)->Vector3:
 var m=clampf((d-mid+12)*length/24.0,0,length)
 var i=clampi(lengths.bsearch(m),1,STEPS)
 return coords[i-1].lerp(coords[i],clampf((m-lengths[i-1])/(lengths[i]-lengths[i-1]),0,1))
func frame(d:float)->Basis:
 var v=(point(d+0.07)-point(d-0.07)).normalized()
 var y=v.cross(side).normalized()
 return Basis(y.cross(v).normalized(),y,v)
func build(w)->void:
 if index<0:return
 var beams:Array[Transform3D]=[]
 var ties:Array[Transform3D]=[]
 var lights:Array[Transform3D]=[]
 var slices=ceili(length/0.49)
 for i in slices:
  var d=mid-12+24.0*i/slices
  var end=mid-12+24.0*(i+1)/slices
  var a=point(d);var b=point(end);var base=frame((d+end)/2.0)
  var p=(a+b)*0.5
  for x in [-.55,.55]:
   beams.append(Transform3D(base.scaled_local(Vector3(.19,.2,a.distance_to(b)+0.04)),p+base.x*x))
   lights.append(Transform3D(base.scaled_local(Vector3(0.052,0.055,a.distance_to(b)+0.035)),p+base.x*(x*1.08)+base.y*0.093))
   if i%4==0:lights.append(Transform3D(base.scaled_local(Vector3(0.15,0.095,0.15)),p+base.x*(x*1.51)-base.y*0.105))
  if i%2==0:ties.append(Transform3D(base.scaled_local(Vector3(2.28,0.16,0.32)),p-base.y*0.16))
 var cube=BoxMesh.new()
 w.multimesh(cube,w.material(Color("#ac895c"),0.35,0.65),beams)
 w.multimesh(cube,w.material(Color("#163241"),0.44,0.33),ties)
 w.multimesh(cube,w.material(light_color,0.2,0.1,1.25),lights,false)

