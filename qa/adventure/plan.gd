extends SceneTree
# Test every sector without loading the GLB scenery or writing saves.
const Route=preload("res://game/Route.gd")
const Loop=preload("res://game/Loop.gd")
const Adventure=preload("res://game/Adventure.gd")
class Planner:
 var total:float
var errors=0
var migrated=0
func check(ok:bool,reason:String):
 if not ok:
  errors+=1
  push_error(reason)
func check_legacy(c:int,s:int,total:float,events:Array,pads:Array):
 var previous=-1.0
 var old_end=Route.START+Route.legacy_distance_of(c,s)
 var fork=(old_end+Route.STOP)*.43
 var new_fork=total*.43
 var positions=[Route.START,fork-1,fork,fork+11.5,fork+12.0,fork+24.0,old_end-1.0,old_end]
 for position in positions:
  var old={"schema":2,"chapter":c,"sector":s,"distance":position,"coins":656,"health":88.0,"upgrades":{"boost":2},"events":[0,1,2],"collected":[0,1,2,3,4,5,6],"side":-1,"fork_paid":position>=fork}
  var copy=old.duplicate(true)
  var save=Route.migrate_save(old)
  check(save.route_version==Route.ROUTE_VERSION and old==copy and Route.migrate_save(save)==save,"Migration changes its input or repeats")
  check(save.coins==656 and save.health==88.0 and save.upgrades.boost==2,"Lost resources")
  check(save.distance>=previous and save.distance>=Route.START and save.distance<=total-Route.STOP+.001,"Out-of-order migration")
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
func _initialize():
 var count=0
 var obstacles=0
 var inversions=0
 var gaps=[]
 for c in 10:
  var meters=0.0
  var previous=0.0
  for s in 8:
   var p=Planner.new()
   var segments=Route.layout(c,s)
   p.total=segments[-1].start+segments[-1].length
   var loop=Loop.new()
   loop.prepare(segments,p.total,c,s)
   if loop.index>=0:inversions+=1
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
    check(gap>=24 and not loop.contains(at),"Accelerator in blocked zone")
    gaps.append(gap)
   check_legacy(c,s,p.total,events,pads)
  check(meters<=previous*.5,"Route not sufficiently shortened")
  print("CH%02d %.1f m, %.1f%% de l’ancien tracé hors loopings"%[c+1,meters,100.0*meters/previous])
 check(inversions==30 and count==160,"Route counts")
 print("PLAN pads=",count," obstacles=",obstacles," loops=",inversions," min_gap=",gaps.min()," max_gap=",gaps.max()," migrated=",migrated," errors=",errors)
 quit(0 if errors==0 else 1)
