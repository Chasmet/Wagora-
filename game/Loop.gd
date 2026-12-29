extends RefCounted
# Inversions du Sillage. L'abscisse de sauvegarde reste celle du terrain.
# L'arc réellement suivi est mesuré en mètres à partir de la courbe 3D.
const Route=preload("res://game/Route.gd")
const SCHEDULE=[[0,2,5],[1,3,6],[0,1,7],[2,4,6],[0,3,5],[1,4,7],[0,5,6],[1,3,7],[2,5,7],[0,4,6]]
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
func prepare(segments:Array,total:float,ch:int,sector:int)->void:
 if sector not in SCHEDULE[ch]:return
 var events=Route.events(ch,sector,total)
 var best=-INF
 for i in range(3,segments.size()-5):
  if segments[i].curve or segments[i-1].curve or segments[i+1].curve:continue
  var x=float(segments[i].start)+4.0
  if x<94 or x>total-85 or (x>total*.43-55 and x<total*.43+60):continue
  var gap=100.0
  for ev in events:gap=minf(gap,absf(ev.d-x))
  if gap<=17:continue
  var score=gap+4.0*sin(i*1.1+ch*1.8+sector)-2.5*absf(segments[i].slope)
  if score>best:best=score;index=i;mid=x
 if index<0:return
 var seg=segments[index]
 var start:Vector3=segments[index-1].p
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
func physical(d:float)->float:
 return d+extra*clampf((d-mid+12.0)/24.0,0,1)
func advance(d:float,ds:float)->float:
 if index<0 or d>mid+12 or d+ds<mid-12:return d+ds
 var s=physical(d)+ds
 return s-extra*clampf((s-mid+12.0)/length,0,1)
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
  for x in [-0.73,0.73]:
   beams.append(Transform3D(base.scaled_local(Vector3(0.147,0.18,a.distance_to(b)+0.04)),p+base.x*x))
   lights.append(Transform3D(base.scaled_local(Vector3(0.052,0.055,a.distance_to(b)+0.035)),p+base.x*(x*1.08)+base.y*0.093))
   if i%4==0:lights.append(Transform3D(base.scaled_local(Vector3(0.15,0.095,0.15)),p+base.x*(x*1.51)-base.y*0.105))
  if i%2==0:ties.append(Transform3D(base.scaled_local(Vector3(2.28,0.16,0.32)),p-base.y*0.16))
 var cube=BoxMesh.new()
 w.multimesh(cube,w.material(Color("#ac895c"),0.35,0.65),beams)
 w.multimesh(cube,w.material(Color("#163241"),0.44,0.33),ties)
 w.multimesh(cube,w.material(light_color,0.2,0.1,1.25),lights,false)

