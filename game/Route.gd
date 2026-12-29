extends RefCounted
# Les distances sont celles du centre des rails importés. Les voies de détour
# sont légèrement plus longues. Aucune cinématique n'entre dans ce budget.
const SPEED = 13.5
const SECTORS = 8
const RADIUS = 9.5
const START = 3.0
const STOP = 19.0
const ARC = PI / 4.0
const WORDS = ["racines", "lianes", "cristaux", "braises", "écueils", "blocs de glace", "arcs", "pistons", "ombres", "ondes"]
const BOSS_MOVES = [
 ["jump","brake","attack"], ["brake","jump","interact"], ["attack","brake","jump"],
 ["jump","attack","brake"], ["brake","interact","jump"], ["jump","brake","interact"],
 ["attack","jump","attack"], ["interact","brake","attack"], ["jump","attack","interact"], ["brake","jump","attack"]]
const MOVES={"jump":"Saute au-dessus de l’onde","attack":"Attaque le cœur lumineux","brake":"Appuie sur Freiner","interact":"Agis sur le verrou"}
const SLUGS=["saut","attaque","frein","gauche","droite","agir","saut","attaque","agir","frein"]
static func layout(ch:int,sector:int)->Array[Dictionary]:
 var generator=RandomNumberGenerator.new()
 generator.seed=341551+ch*4799+sector*591
 var count=84+ch*3+(sector*7+ch*11)%10
 var direction=1 if (ch+sector)%2==0 else -1
 var side=0
 var switchback=generator.randi_range(2,5)
 var level=0
 var target=generator.randi_range(3,6)
 var rise=1 if sector%3!=2 else -1
 var list:Array[Dictionary]=[]
 var distance=0.0
 var origin=Vector3.ZERO
 var angle=0.0
 var slopes=0
 for i in count:
  var curve=0;var slope=0.0
  if i==switchback:
   if side==0:
    curve=direction;side=direction;switchback+=generator.randi_range(2,5)
   else:
    curve=-side;side=0;switchback+=generator.randi_range(2,5)
    if generator.randf()<0.84:direction*=-1
  elif i>1 and i<count-5:
   if slopes<=0 and generator.randf()<0.42:slopes=generator.randi_range(2,5)
   if slopes>0:
    if level>=target:rise=-1;target=generator.randi_range(4,6)
    elif level<=-target:rise=1;target=generator.randi_range(3,6)
    slope=rise*1.25;level+=rise;slopes-=1
  var length=8.0 if curve==0 else RADIUS*ARC
  list.append({"start":distance,"length":length,"p":origin,"angle":angle,"curve":curve,"slope":slope})
  var delta=Vector3(0,slope,8) if curve==0 else Vector3(curve*RADIUS*(1-cos(ARC)),0,RADIUS*sin(ARC))
  origin+=delta.rotated(Vector3.UP,angle)
  angle+=curve*ARC;distance+=length
 return list
static func distance_of(ch:int,sector:int)->float:
 var last=layout(ch,sector)[-1]
 return float(last.start)+float(last.length)-START-STOP
static func events(ch:int,sector:int,total:float)->Array[Dictionary]:
 var out:Array[Dictionary]=[]
 var generator=RandomNumberGenerator.new();generator.seed=8492+ch*31+sector*733
 # One lesson at a time in Verrebois. Dynamic spacing, signal cabins, ambushes,
 # cliff jumps and timed runs elsewhere. Never place a hazard inside a switch.
 var modes=[
  ["jump","attack","gate","jump","attack","gate","brake","attack","jump","attack"],
  ["attack","jump","attack","gate","jump","attack","gate","brake","attack","jump"],
  ["gate","brake","jump","gate","attack","attack","jump","brake","gate","attack"],
  ["jump","brake","attack","jump","attack","brake","jump","gate","attack","jump"],
  ["attack","gate","attack","brake","jump","attack","gate","jump","brake","jump"],
  ["brake","jump","gate","attack","jump","brake","gate","attack","jump","attack"],
  ["attack","jump","attack","brake","jump","attack","jump","attack","gate","jump"],
  ["jump","attack","gate","brake","attack","jump","brake","attack","jump","gate"]]
 var events_count=11+ch/3+sector%3
 var previous=""
 for i in events_count:
  var ratio=(i+1.0)/(events_count+1.0)
  var at=roundf(ratio*(total-66.0)+20.0+generator.randf_range(-6,6))
  if at>total*0.43-22 and at<total*0.43+48:continue
  var kind=modes[sector][(i+ch*3)%10]
  if kind=="gate" and previous=="gate":kind="attack"
  if sector==0 and ch==0 and i<4:kind=["jump","attack","gate","brake"][i]
  if ch+sector>0 and i%4==1 and kind!="gate":kind=["jump","attack","brake"][(i+ch+sector)%3]
  var side=1 if generator.randf()>=0.5 else -1
  var mechanism="simple"
  if kind=="gate" and (sector>0 or ch>0):
   mechanism=["switch","repair","rescue","simple"][(ch+sector+i)%4]
  out.append({"d":at,"kind":kind,"side":side,"type":mechanism,"done":false,"warning":false,"node":null,"armed":false})
  previous=kind
 return out

