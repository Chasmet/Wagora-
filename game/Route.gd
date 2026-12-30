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

# Deux zones d’action, de part et d’autre de l’aiguillage. Dans 3 secteurs
# par chapitre le looping remplace la deuxième épreuve, sans la cumuler.
const LOOP_SECTORS=[[0,2,5],[1,3,6],[0,1,7],[2,4,6],[0,3,5],[1,4,7],[0,5,6],[1,3,7],[2,5,7],[0,4,6]]
const ORDER=["jump","jump","attack","gate","jump","brake","attack","jump","gate","attack","brake","jump","gate"]
const ROUTE_VERSION=5

static func layout(ch:int,sector:int)->Array[Dictionary]:
 var has_loop=sector in LOOP_SECTORS[ch]
 var variation=(ch*11+sector*7)%6
 var count=(23 if has_loop else 24)+variation%2
 # Les trois plus grands loopings (glace, ombres, orbite) rallongent
 # le trajet. Raccourcir les cinq autres secteurs d’un rail chacun.
 if not has_loop and ch in [5,8,9]:count-=1
 var direction=1 if (ch+sector)%2==0 else -1
 var rise=1.25 if (ch*3+sector)%4<2 else -1.25
 var list:Array[Dictionary]=[]
 var distance=0.0
 var origin=Vector3.ZERO
 var angle=0.0
 for i in count:
  var curve=0;var slope=0.0
  # Le départ et l’aiguillage restent droits. Les virages se terminent
  # avant le looping et les cinq derniers rails sont plats pour le boss.
  if i==6:curve=direction
  elif i==8 and variation%3!=2:curve=-direction
  elif i==7:slope=rise
  elif has_loop and i==15:slope=-rise
  elif not has_loop:
   if i==15:curve=-direction if variation%3 else direction
   elif i==count-6:curve=direction if variation%3 else -direction
   elif i>15 and i<count-6:slope=-rise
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
 var offset=2*sector
 for s in LOOP_SECTORS[ch]:
  if s<sector:offset-=1
 var slots=1 if sector in LOOP_SECTORS[ch] else 2
 for i in slots:
  var action=(offset+i+ch*3)%ORDER.size()
  var kind=ORDER[action]
  var at=clampf(total*.43-35.0,44.0,46.6) if i==0 else total-36.0
  var side=1 if (action+ch)%2==0 else -1
  var mechanism="simple"
  if kind=="gate":mechanism=["switch","repair","rescue","simple"][(ch+action)%4]
  out.append({"d":at,"kind":kind,"variant":(action+int(action/4))%2,"side":side,"type":mechanism,"done":false,"warning":false,"node":null,"armed":false})
 return out

static func pad_positions(total:float)->Array[float]:
 return [11.0,total*.43+29.0]

static func coin_positions(ch:int,sector:int,total:float)->Array[float]:
 # Les chapelets restent sur la voie commune, hors des zones de saut,
 # du passage inversé, des accélérateurs et des deux voies de détour.
 var groups=[24.0,33.0,54.0,65.0,total*.43+35.0]
 if sector not in LOOP_SECTORS[ch]:groups.append(total-49.0)
 groups.append(total-29.0)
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

static func migrate_save(data:Dictionary)->Dictionary:
 if data.has("route_version") or data.get("schema")!=2:return data
 var ch=int(data.chapter)
 var sector=int(data.sector)
 var result=data.duplicate(true)
 var old_total=legacy_distance_of(ch,sector)+START+STOP
 var total=distance_of(ch,sector)+START+STOP
 var old_fork=old_total*.43
 var fork=total*.43
 var old_d=clampf(float(data.distance),START,old_total-STOP)
 var d=START
 # L’aiguillage et le coffre gardent la même largeur. Préserver la place
 # exacte sur cette portion empêche de payer deux fois les récompenses.
 if int(data.get("boss_stage",0))>0 or old_d>=old_total-STOP-.01:
  d=total-STOP
 elif old_d<old_fork:
  d=remap(old_d,START,old_fork,START,fork)
 elif old_d<=old_fork+24.0:
  d=fork+(old_d-old_fork)
 else:
  d=remap(old_d,old_fork+24.0,old_total-STOP,fork+24.0,total-STOP)
 result.distance=d
 result.route_version=ROUTE_VERSION
 result.fork_paid=bool(data.get("fork_paid",false)) or d>=fork
 if result.fork_paid and int(data.get("side",0))==0:result.side=1
 result.gold_done=bool(data.get("gold_done",false)) or d>=fork+12.0
 result.gold_armed=not result.gold_done and bool(data.get("gold_armed",false))
 # Les identifiants sont propres au nouveau tracé. Au redémarrage, ne
 # jamais imposer une épreuve si le temps de réaction est insuffisant.
 result.events=[]
 var obstacles=events(ch,sector,total)
 for i in obstacles.size():
  if obstacles[i].d<=d+12.0:result.events.append(i)
 result.collected=[]
 var coins=coin_positions(ch,sector,total)
 for i in coins.size():
  if coins[i]<=d+1.17:result.collected.append(i)
 result.boost_pads=[]
 var pads=pad_positions(total)
 for i in pads.size():
  if pads[i]<=d:result.boost_pads.append(i)
 return result
