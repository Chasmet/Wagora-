extends SceneTree
# Test every sector without loading the GLB scenery or writing saves.
const Route=preload("res://game/Route.gd")
const Loop=preload("res://game/Loop.gd")
const Adventure=preload("res://game/Adventure.gd")
const Saves=preload("res://game/SaveStore.gd")
class Planner:
 var total:float
 var branch_start:float
var errors=0
var migrated=0
var checks=0
var signatures={}
var long_sections={}
var bend_orders={}
var smallest_gap=INF
var closest_routes=INF
var closest_in_chapter=INF
var context=""
func check(ok:bool,reason:String):
 checks+=1
 if not ok:
  errors+=1
  push_error(context+" "+reason)

func check_legacy(c:int,s:int,total:float,events:Array,pads:Array,v5:bool):
 var previous=-1.0
 var old_total=Route.v5_total(c,s) if v5 else Route.START+Route.legacy_distance_of(c,s)+Route.STOP
 var old_end=old_total-Route.STOP
 var fork=old_total*.43
 var new_fork=Route.fork_at(c,s,total)
 var positions=[Route.START,12.,45.,61.49,61.51,fork-1.,fork,fork+11.5,fork+12.0,fork+24.0,old_end-1.0,old_end]
 for position in positions:
  var old={"schema":2,"chapter":c,"sector":s,"cleared":c,"distance":position,"coins":656,"health":88.0,"energy":93.0,"upgrades":{"boost":2},"events":[],"collected":[],"side":-1,"fork_paid":position>=fork,"driving":3.0,"phase":"drive","boss_stage":0,"saved_at":1}
  if v5:
   old.route_version=5.0
   old.gear={"weapon":2,"motor":1}
   old.chest_at=61.5
   old.claimed=position>=old.chest_at
   if position>=45.0:old.events=[0.0]
   if position>=61.5:old.collected=[0.0,1.0,2.0]
  var copy=old.duplicate(true)
  var save=Route.migrate_save(old)
  check(Saves.valid(old) and Saves.valid(save),"Invalid legacy or migrated save")
  check(save.route_version==Route.ROUTE_VERSION and old==copy and Route.migrate_save(save)==save,"Migration changes its input or repeats")
  check(save.coins==656 and save.health==88.0 and save.upgrades.boost==2,"Lost resources")
  check(save.distance>=previous and save.distance>=Route.START and save.distance<=total-Route.STOP+.001,"Out-of-order migration")
  if v5:
   check(save.gear==old.gear and save.claimed==old.claimed,"Equipment changed")
   if s in [0,2,4,6]:check((save.distance>=save.chest_at)==save.claimed,"Lost or repeated chest")
   for id in old.events:check(int(id) in save.events,"Repeated event")
   for id in old.collected:check(int(id) in save.collected,"Repeated item")
  if position==Route.START:check(is_equal_approx(save.distance,Route.START),"Wrong start")
  if position==old_end:check(is_equal_approx(save.distance,total-Route.STOP),"Lost finish")
  if position>=fork and position<=fork+24:
   check(is_equal_approx(save.distance-new_fork,position-fork) and save.side==-1 and save.fork_paid,"Lost fork")
   check(save.gold_done==(position>=fork+12),"Duplicated gold reward")
  for i in events.size():
   if events[i].d<=save.distance:check(i in save.events,"Repeated obstacle")
  for i in pads.size():
   if pads[i]<=save.distance:check(i in save.boost_pads,"Repeated boost")
  previous=save.distance
  migrated+=1

# Comparer les rails en plan indépendamment du miroir. Contrôler aussi les
# séquences de virages seules, sans tenir compte des longueurs de ligne droite.
func canonical(pattern:String)->String:
 var mirror=pattern.replace("L","X").replace("R","L").replace("X","R")
 return pattern if pattern<mirror else mirror

func check_sections(plan:String,count:int,registry:Dictionary):
 for first in range(plan.length()-count+1):
  var part=canonical(plan.substr(first,count))
  check(not registry.has(part) or registry[part]==context,"Shared %d-tile stretch with "%count+str(registry.get(part,"")))
  registry[part]=context

func sample(segments:Array,d:float)->Vector2:
 var seg=segments.back()
 for candidate in segments:
  if candidate.start+candidate.length>d:
   seg=candidate
   break
 var t=clampf(d-seg.start,0.,seg.length)
 var p=Vector3(0,0,t)
 if seg.curve!=0:
  var h=t/Route.RADIUS
  p=Vector3(seg.curve*Route.RADIUS*(1.0-cos(h)),0,Route.RADIUS*sin(h))
 p=seg.p+p.rotated(Vector3.UP,seg.angle)
 return Vector2(p.x,p.z)

func check_geometry(segments:Array,fork:float,loop,chapter_plans:Dictionary,local_sections:Dictionary):
 var plan=""
 var at_fork=0
 var previous_z=-1.0
 for i in segments.size():
  var seg:Dictionary=segments[i]
  var flat=seg.curve==0 and seg.slope==0
  check(seg.p.z>=previous_z-.0001 and absf(seg.angle)<=PI/2+.001,"Track turns back")
  check(seg.slope==0 and seg.p.y==0,"Height belongs to World")
  previous_z=seg.p.z
  # The landmark spans 26–40 m. All three tiles under its frame must be flat.
  if seg.start<40. and seg.start+seg.length>26.:check(flat,"Portal intersects a curve or a ramp")
  if seg.start>=fork-.001 and seg.start<fork+Route.FORK_LENGTH-.001:
   if at_fork==0:check(is_equal_approx(seg.start,fork),"Switch not aligned to rail")
   check(flat and absf(seg.angle)<=PI/4+.001,"Unsafe switch")
   at_fork+=1
  if loop.index>=0 and absi(i-loop.index)<=1:check(flat,"Loop on a curve or ramp")
  if i>=segments.size()-5:check(flat,"Unsafe finish")
  plan+="L" if seg.curve>0 else "R" if seg.curve<0 else "."
 check(at_fork==3,"Missing switch segments")
 var key=canonical(plan)
 check(not key in signatures,"Repeated or mirrored map")
 var order=plan.replace(".","")
 var direct=canonical(order)
 var reverse=canonical(order.reverse())
 check(not direct in bend_orders and not reverse in bend_orders,"Repeated sequence of turns")
 bend_orders[direct]=true
 check_sections(plan,12,long_sections)
 check_sections(plan,10,local_sections)
 # Wings of the same route must keep both terrain shoulders clear.
 var total:float=segments[-1].start+segments[-1].length
 var cloud=PackedVector2Array()
 var clearance=INF
 for d in range(0,ceili(total),2):
  var p=sample(segments,d)
  for j in range(cloud.size()-11):
   clearance=minf(clearance,p.distance_to(cloud[j]))
  cloud.append(p)
 check(clearance>17.,"Folded terrain")
 smallest_gap=minf(smallest_gap,clearance)
 # Two plans should still look distinct after scaling the travelled length
 # to a common 0–100% axis. Compare both their original and mirrored paths.
 var points=PackedVector2Array()
 for i in 26:points.append(sample(segments,total*i/25.))
 for other_key in signatures:
  var other:PackedVector2Array=signatures[other_key]
  var same=0.
  var flipped=0.
  for i in points.size():
   same+=points[i].distance_squared_to(other[i])
   flipped+=points[i].distance_squared_to(Vector2(-other[i].x,other[i].y))
  var deviation=sqrt(minf(same,flipped)/points.size())
  check(deviation>5.0,"Plan too close to another chapter")
  closest_routes=minf(closest_routes,deviation)
  if chapter_plans.has(other_key):
   check(deviation>9.0,"Plan too close in chapter")
   closest_in_chapter=minf(closest_in_chapter,deviation)
 signatures[key]=points
 chapter_plans[key]=true

func _initialize():
 var count=0
 var obstacles=0
 var inversions=0
 var gaps=[]
 for c in 10:
  var meters=0.0
  var previous=0.0
  var chapter_plans={}
  var local_sections={}
  var chapter_loops=0
  for s in 8:
   context="CH%02d/%d"%[c+1,s+1]
   var p=Planner.new()
   var segments=Route.layout(c,s)
   p.total=segments[-1].start+segments[-1].length
   p.branch_start=Route.fork_at(c,s,p.total)
   var loop=Loop.new()
   loop.prepare(segments,p.total,c,s)
   check_geometry(segments,p.branch_start,loop,chapter_plans,local_sections)
   if loop.index>=0:
    inversions+=1
    chapter_loops+=1
   meters+=loop.physical(p.total-Route.STOP)-loop.physical(Route.START)
   previous+=Route.legacy_distance_of(c,s)
   var events=Route.events(c,s,p.total)
   obstacles+=events.size()
   check(not events.is_empty(),"No obstacles")
   var a=Adventure.new();a.world=p
   var pads=a.plan_pads();a.free()
   count+=pads.size()
   check(pads.size()==2,"Missing accelerator")
   for at in pads:
    var gap:float=p.total-Route.STOP-at
    for e in events:
     check(not loop.contains(e.d) and e.d>Route.START and e.d<p.total-Route.STOP,"Unsafe obstacle")
     if e.d>at:gap=minf(gap,e.d-at)
    check(gap>=24 and not loop.contains(at) and absf(at-p.branch_start-12.)>14.,"Accelerator in blocked zone")
    gaps.append(gap)
   var last=0.0
   for coin in Route.coin_positions(c,s,p.total):
    check(coin-last>2.45 and coin<p.total-Route.STOP,"Item overlap or beyond finish")
    check(not loop.contains(coin) and absf(coin-p.branch_start-12.)>12.,"Item on switch or loop")
    for e in events:check(absf(coin-e.d)>2.0,"Item on obstacle")
    for pad in pads:check(absf(coin-pad)>2.0,"Item on accelerator")
    last=coin
   for v5 in [false,true]:check_legacy(c,s,p.total,events,pads,v5)
  check(meters<=previous*.5,"Route not sufficiently shortened")
  check(chapter_loops<=2 and chapter_plans.size()==8,"Chapter reuse")
  print("CH%02d %.1f m, %.1f%% de l’ancien tracé hors loopings"%[c+1,meters,100.0*meters/previous])
 check(inversions==8 and count==160 and obstacles==152 and signatures.size()==80,"Route counts")
 print("clearance=",smallest_gap," closest=",closest_routes," closest_in_chapter=",closest_in_chapter)
 print("PLAN checks=",checks," unique=",signatures.size()," pads=",count," obstacles=",obstacles," loops=",inversions," min_gap=",gaps.min()," max_gap=",gaps.max()," migrated=",migrated," errors=",errors)
 quit(0 if errors==0 else 1)
