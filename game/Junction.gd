extends RefCounted
## Chaque campagne possède son tirage. Les 8 aiguillages d'un chapitre
## ont 8 silhouettes différentes et 4 trésors de chaque côté.
const NAMES=["Grand éventail","Virage extérieur","Voie rapide","Éventail décalé","Détour en S","Contournement","Double courbe","Croisement serré"]
const PROFILES=[
 [3.95,3.55,-.12,.10],[2.25,4.0,.22,-.18],[4.0,2.1,-.20,.20],
 [3.7,3.35,.27,.25],[3.85,2.65,-.27,.14],[2.65,3.8,.12,-.27],
 [3.2,3.85,-.16,-.25],[2.1,2.35,.17,-.16]]
const DEFAULT_SEED=63015

static func rng_for(seed:int,ch:int,stream:int)->RandomNumberGenerator:
 var r=RandomNumberGenerator.new()
 r.seed=(seed*48271+(ch+1)*104729+(stream+1)*99991)%2147483647
 return r

static func deck(r:RandomNumberGenerator,values:Array)->Array:
 var a=values.duplicate()
 for i in range(a.size()-1,0,-1):
  var j=r.randi_range(0,i)
  var v=a[i];a[i]=a[j];a[j]=v
 return a

static func plan(seed:int,ch:int,sector:int,legacy:bool=false)->Dictionary:
 if legacy:return {"legacy":true,"shape":-1,"name":"Aiguillage","treasure":-1,"base":12,"bonus":18,"challenge":"jump","gold_at":12.0,"support":"repair","repair":28,"gift_shift":8,"weapon_roll":1}
 var r=rng_for(seed,ch,0)
 var sides=deck(r,[1,1,1,1,-1,-1,-1,-1])
 # Équilibre sans longue répétition du même côté.
 for attempt in 12:
  var valid=true
  for i in range(2,8):
   if sides[i]==sides[i-1] and sides[i]==sides[i-2]:valid=false
  if valid:break
  sides=deck(r,[1,1,1,1,-1,-1,-1,-1])
 for i in range(2,8):
  if sides[i]==sides[i-1] and sides[i]==sides[i-2]:
   sides=[1,-1,1,1,-1,1,-1,-1] if r.randi()%2==0 else [-1,1,-1,-1,1,-1,1,1]
   break
 var shapes=deck(r,[0,1,2,3,4,5,6,7])
 var supports=deck(r,["repair","repair","repair","repair","shield","shield","potion","potion"])
 var challenges=deck(r,["jump","jump","jump","jump","jump","jump","free","free"])
 r=rng_for(seed,ch,sector+1)
 var kind:String=challenges[sector]
 return {"legacy":false,"shape":shapes[sector],"name":NAMES[shapes[sector]],"treasure":sides[sector],"base":r.randi_range(8,15),"bonus":r.randi_range(15,24) if kind=="jump" else r.randi_range(5,11),"challenge":kind,"gold_at":float(r.randi_range(10,14)),"support":supports[sector],"repair":r.randi_range(24,36),"gift_shift":r.randi_range(0,14),"weapon_roll":r.randi_range(1,2),"width_scale":r.randf_range(.92,1.0),"hazard_flip":r.randi_range(0,1),"hazard_side":1 if r.randi()%2==0 else -1}

static func offset(p:Dictionary,t:float,side:int,ch:int,sector:int)->float:
 if t<=0.0 or t>=1.0 or side==0:return 0.0
 if bool(p.legacy):
  var bend=sin(float(8*ch+sector)*2.31)*.17*side
  var wave=sin(t*PI)*(1.+bend*sin(TAU*t))
  var width=2.8+float((sector+ch)%3)*.36 if side==1 else 3.94+.16*sin(float(ch+sector*3))
  return wave*wave*width*float(side)
 var row:Array=PROFILES[int(p.shape)]
 var index=0 if side==1 else 1
 var u=t+float(row[index+2])*.65*sin(PI*t)
 var wave=pow(sin(PI*u),2)
 match int(p.shape):
  1,3,5:wave*=1.0+.7*(1.0-wave)
  2,6:wave*=.7+.3*wave
  4:wave*=1.0+.5*(1.0-wave)*sin(2.0*TAU*t)
 return wave*float(row[index])*float(side)*float(p.get("width_scale",1.0))

static func support_reward(p:Dictionary,inventory:Dictionary)->String:
 var kind:String=p.support
 if kind=="shield" and int(inventory.get("shield",0))<3:return kind
 if kind=="potion" and int(inventory.get("potions",0))<3:return kind
 return "repair"

static func label(p:Dictionary,side:int,inventory:Dictionary)->String:
 if side==int(p.treasure):return ("Trésor" if p.challenge=="jump" else "Cadeau")+" +"+str(p.base)
 match support_reward(p,inventory):
  "shield":return "Bouclier +1"
  "potion":return "Potion +1"
 return "Réparer +"+str(p.repair)

static func sign(p:Dictionary,side:int,inventory:Dictionary={})->String:
 if side==int(p.treasure):return "+%d"%int(p.base)
 match support_reward(p,inventory):
  "shield":return "◆"
  "potion":return "♥"
 return "+%d PV"%int(p.repair)

static func advice(p:Dictionary,hp:float,bag:Dictionary)->int:
 var safe=-int(p.treasure)
 var kind=support_reward(p,bag)
 if hp<=55 and kind=="repair":return safe
 if hp<=65 and kind=="potion":return safe
 if kind=="shield" and int(bag.get("shield",0))==0:return safe
 if hp<=70 and kind=="repair":return safe
 if kind=="potion" and int(bag.get("potions",0))==0 and hp<85:return safe
 return int(p.treasure)
