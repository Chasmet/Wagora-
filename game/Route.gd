extends RefCounted
# Les abscisses sont mesurées à plat. Les pentes et les voies de détour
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

# 80 empreintes au sol indépendantes, une par lieu du récit.
# L/R = virage de 45° à gauche/droite à l’écran, . = droit de 8 m.
# | = trois rails d’aiguillage et une reprise droite pour l’accélérateur.
# Les cinq rails d’arrivée sont droits, sans reculer vers le départ.
# Les altitudes sont calculées en fonction de la distance dans le monde.
const TRACKS=[
 # Verrebois • traverses douces et départ progressif
 ["......LRRL|R.LR", "R.....LR.L|R.LL", "L.....RRLR|.L..", "..R...LLR.|R..L.",
  "......L..RRL|L.R.R", "..L.....RL|RL..R", "R.L....L.R|LR.R.L", "..R....LRL|R.L.LR"],
 # Soran • diagonales forestières et changements de rive
 ["R.L....L..|RR.RLL", "L.....RRL..L|.RLR", "L.....L.R.RR.|L.L", "R.L...R.LR|L.LLRR",
  "R.L...RLL.|R.L.R.", "L.R...RRL.LL|R...R", "R.....RLLRLL|RLR.L", "..L...RR.L|LR..LLR"],
 # Quartz • galeries coudées et renversements
 ["..L...RRR..LL|.LR", "R.....RLL.|LLRR..", ".......RLRL|RR.LL.", "R.L....R..|RL.RLL",
  "..R...LRL.|LLRLRR", "..L...R.R.|LLLRRL", "......LR..LR|RLRLR", "R.L...RRL.RL|LLLR.R"],
 # Braise • grands détours autour des cratères
 ["..R...R.LL.R|..LL", "R.....R.LL.L|..R", "L......R.L|LR.LR", "..L...R..L|R.RLL",
  "......RLR..L|LL..R.", "R.L...L..RR|RL..", "L.R...RRL.LR|LL.R.L", "..L...LRRR|.RL.LRL"],
 # Opale • sauts de rive entre les îles
 ["L......R..RL|RRL.", "..R...L..L.|LRLRR", "R.......RL|LL..RL", "......L..RL|LR..R",
  "R.....LR.LL|R.RL.R", "..L...LR..|RR...RL.", "..L...RLRR|L..LRR.", "R.L...LRL.|R.LR.R."],
 # Givrelac • corniches à angle droit et grands lacets
 ["R.L...RL..|RR..LLL", "L......R.LLRR|LL.R", "R.....LL.LR|.L.RRR", "L.....R.R.L|R.R.LL",
  "......LLRLR|RRRL..", "..R...RLL.R|L...LLR", "L.R...R.L.|LRRRLRL", "..R....LL.|LRL.RRL"],
 # Azur • diagonales aériennes et deux inversions
 ["..R....L.L|RLRR", "..L...RLLR|RR..", "L.R.....R.|RLL.L", "R......R.LLR|LRLLR",
  "..L...L.RR|LLR.R", "......LRRLL|R.L..", "..L...LR.R|RLLRRL", "R.L...R...|L.R.L.R"],
 # Forge • chicanes serrées entre les ateliers
 ["..L...RRLLR|LR.R.", "..R....RLL|L.RRLR", ".......RL.LR|LRR.LR", "L.R....LR.|RL.RRLL",
  "R.L...R.L.|R.LRRLL", "L.....R..L.R|RRLL.L", "..L...RL.R|..LRRLR.", "R.L.......R|L.RLRLL"],
 # Nacre • croisements de l’axe et dévers successifs
 ["......L.LR|RLLRRR", "R.....RLLL|R.RL.L", "..L...RR..|LLLRLR", "......LLRRR|RL.LL..",
  "L.R...R...L|.RR.LLL", "L.....R.RRL|R.LRL", "R.L...RRLL|RLLL.R.", "..R....LL.RL|RRLL.R"],
 # Horizon • enchaînements de trois courbes et relances
 ["R.L....RLL|RRR..L", "L.R...R.RL|.LLL.R", "R.L....LLR|LRRRL..", "..L...LRLR|RR..LL",
  "L.....R..R|RL.LLRRL", "..R...L.R.LL|RRRLL", "..L...RRLR|R.LLLR", "R.L...RL..LR|L.LRRR"],
]
const LOOP_SECTORS=[[2],[],[1],[5],[],[4],[1,5],[],[3],[2]]
const ORDER=["jump","attack","jump","gate","jump","brake","attack","jump","gate","attack","brake","jump","gate","attack","jump"]
const ROUTE_VERSION=6
const FORK_LENGTH=24.0

static func layout(ch:int,sector:int)->Array[Dictionary]:
 var pieces:String=TRACKS[ch][sector].replace("|","....")+"....."
 var list:Array[Dictionary]=[]
 var distance=0.0
 var origin=Vector3.ZERO
 var angle=0.0
 for piece in pieces:
  var curve=1 if piece=="L" else -1 if piece=="R" else 0
  var length=8.0 if curve==0 else RADIUS*ARC
  list.append({"start":distance,"length":length,"p":origin,"angle":angle,"curve":curve,"slope":0.0})
  var delta=Vector3(0,0,8) if curve==0 else Vector3(curve*RADIUS*(1-cos(ARC)),0,RADIUS*sin(ARC))
  origin+=delta.rotated(Vector3.UP,angle)
  angle+=curve*ARC;distance+=length
 return list

static func fork_at(ch:int,sector:int,_total:float)->float:
 var before:String=TRACKS[ch][sector].get_slice("|",0)
 var distance=0.0
 for piece in before:distance+=8.0 if piece=="." else RADIUS*ARC
 return distance

static func distance_of(ch:int,sector:int)->float:
 var last=layout(ch,sector)[-1]
 return float(last.start)+float(last.length)-START-STOP

static func events(ch:int,sector:int,total:float)->Array[Dictionary]:
 var out:Array[Dictionary]=[]
 var offset=2*sector
 for s in LOOP_SECTORS[ch]:
  if s<sector:offset-=1
 var slots=1 if sector in LOOP_SECTORS[ch] else 2
 for i in slots:
  var action=(offset+i+ch*3)%ORDER.size()
  var kind=ORDER[action]
  var at=44.0+float((sector+2*ch)%3)-1.0 if i==0 else total-36.0-float((sector+ch)%3)
  var side=1 if (action+ch)%2==0 else -1
  var mechanism="simple"
  if kind=="gate":mechanism=["switch","repair","rescue","simple"][(ch+action)%4]
  out.append({"d":at,"kind":kind,"variant":(action+int(action/4))%2,"side":side,"type":mechanism,"done":false,"warning":false,"node":null,"armed":false})
 return out

static func pad_positions(total:float,fork:float=-1.0)->Array[float]:
 var entry=total*.43 if fork<0 else fork
 return [11.0,entry+28.0]

static func coin_positions(ch:int,sector:int,total:float)->Array[float]:
 # Ne rien placer sur le rail central absent, dans le looping, sous
 # le coffre ou sur les deux accélérateurs.
 var fork=fork_at(ch,sector,total)
 var drift=0.5*float((ch+sector)%4)
 var groups=[23.5+drift,32.0+drift,49.0+drift,fork+34.0+drift]
 if fork>84.0:groups.append(fork-9.0)
 else:groups.push_front(15.0)
 if sector not in LOOP_SECTORS[ch]:groups.append(total-50.0)
 groups.append(total-29.0)
 groups.sort()
 var positions:Array[float]=[]
 for start in groups:
  for i in 3:positions.append(float(start)+2.6*i)
 return positions

# Nombre de virages des 80 tracés 0.3/0.4. Conserver cette table rend
# la migration indépendante du générateur aléatoire du moteur installé.
const OLD_BENDS=[
 [23,25,22,27,25,26,24,25],[24,28,26,26,25,26,28,26],
 [25,26,27,26,24,28,27,23],[27,25,28,27,25,28,25,27],
 [29,29,27,28,27,30,29,30],[25,29,28,29,30,27,34,27],
 [30,27,29,30,29,29,32,32],[31,29,29,31,30,26,33,31],
 [36,32,30,34,34,32,31,33],[31,30,35,32,29,34,32,32]]

static func legacy_distance_of(ch:int,sector:int)->float:
 var count=84+ch*3+(sector*7+ch*11)%10
 return 8.0*count+float(OLD_BENDS[ch][sector])*(RADIUS*ARC-8.0)-START-STOP

# Géométrie des versions 0.5.0 et 0.6.0. Les distances enregistrées ne
# comprennent pas la longueur supplémentaire des anciennes inversions.
const V5_LOOPS=[[0,2,5],[1,3,6],[0,1,7],[2,4,6],[0,3,5],[1,4,7],[0,5,6],[1,3,7],[2,5,7],[0,4,6]]
static func v5_total(ch:int,sector:int)->float:
 var loop=sector in V5_LOOPS[ch]
 var variation=(ch*11+sector*7)%6
 var count=(23 if loop else 24)+variation%2
 if not loop and ch in [5,8,9]:count-=1
 var bends=1+int(variation%3!=2)+(0 if loop else 2)
 return 8.0*count+float(bends)*(RADIUS*ARC-8.0)

static func migrate_save(data:Dictionary)->Dictionary:
 if data.get("schema")!=2 or (data.has("route_version") and data.route_version!=5):return data
 var ch=int(data.chapter)
 var sector=int(data.sector)
 var result=data.duplicate(true)
 var v5=data.has("route_version")
 var old_total=v5_total(ch,sector) if v5 else legacy_distance_of(ch,sector)+START+STOP
 var total=distance_of(ch,sector)+START+STOP
 var old_fork=old_total*.43
 var fork=fork_at(ch,sector,total)
 var old_d=clampf(float(data.distance),START,old_total-STOP)
 var d=START
 var chest=float(data.get("chest_at",0.0))
 # L’aiguillage et le coffre gardent la même largeur. Préserver la place
 # exacte sur cette portion empêche de payer deux fois les récompenses.
 if int(data.get("boss_stage",0))>0 or old_d>=old_total-STOP-.01:
  d=total-STOP
 elif old_d<old_fork:
  if v5 and chest>=57.0 and chest<=70.0 and sector in [0,2,4,6]:
   d=old_d if old_d<=chest else remap(old_d,chest,old_fork,chest,fork)
  else:
   d=remap(old_d,START,old_fork,START,fork)
 elif old_d<=old_fork+FORK_LENGTH:
  d=fork+(old_d-old_fork)
 else:
  d=remap(old_d,old_fork+FORK_LENGTH,old_total-STOP,fork+FORK_LENGTH,total-STOP)
 result.distance=d
 result.route_version=ROUTE_VERSION
 result.fork_paid=bool(data.get("fork_paid",false)) or d>=fork
 # L’ancienne assistance choisissait seule la gauche dans les 3 derniers
 # mètres. Redemander le choix tant que le wagon n'est pas engagé.
 if not result.fork_paid and old_d>=old_fork-3.0 and int(data.get("side",0))==1:result.side=0
 if result.fork_paid and int(data.get("side",0))==0:result.side=1
 result.gold_done=bool(data.get("gold_done",false)) or d>=fork+12.0
 result.gold_armed=not result.gold_done and bool(data.get("gold_armed",false))
 # Les identifiants sont propres au nouveau tracé. Au redémarrage, ne
 # jamais imposer une épreuve si le temps de réaction est insuffisant.
 result.events=[]
 var obstacles=events(ch,sector,total)
 for i in obstacles.size():
  if obstacles[i].d<=d+12.0 or (v5 and i in data.get("events",[])):result.events.append(i)
 result.collected=[]
 var coins=coin_positions(ch,sector,total)
 for i in coins.size():
  if coins[i]<=d+1.17 or (v5 and i in data.get("collected",[])):result.collected.append(i)
 result.boost_pads=[]
 var pads=pad_positions(total,fork)
 for i in pads.size():
  if pads[i]<=d or (v5 and i in data.get("boost_pads",[])):result.boost_pads.append(i)
 return result
