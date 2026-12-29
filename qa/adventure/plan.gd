extends SceneTree
const Route=preload("res://game/Route.gd")
const Loop=preload("res://game/Loop.gd")
const Adventure=preload("res://game/Adventure.gd")
class Planner:
 var segments:Array
 var world_events:Array
 var total:float
 var branch_start:float
 var loop
 func heading_at(d:float)->float:
  for s in segments:
   if d<=s.start+s.length:return s.angle+s.curve*PI/4*clampf((d-s.start)/s.length,0,1)
  return segments[-1].angle
func _initialize():
 var counts=0;var empty=0;var long=0;var gaps=[]
 for c in 10:
  var row=[]
  for s in 8:
   var p=Planner.new();p.segments=Route.layout(c,s)
   p.total=p.segments[-1].start+p.segments[-1].length
   p.branch_start=p.total*.43;p.loop=Loop.new();p.loop.prepare(p.segments,p.total,c,s);p.world_events=Route.events(c,s,p.total)
   var a=Adventure.new();a.world=p
   var pads=a.plan_pads();a.free()
   counts+=pads.size()
   if pads.is_empty():empty+=1
   row.append(pads.size())
   for at in pads:
    var g:float=p.total-19-at
    for e in p.world_events:
     if e.d>at:g=minf(g,e.d-at)
    gaps.append(g)
    if g>=100:long+=1
  print("ch",c+1," pads ",row)
 print("PADS ",counts," empty=",empty," full safe ",long," min ",gaps.min()," max ",gaps.max())
 quit(0 if empty==0 else 1)
