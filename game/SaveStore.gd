extends RefCounted
const PREFIX="user://wagora-v2-slot-"
const OLD="user://wagora-slot-"

static func valid(data:Dictionary)->bool:
 if data.get("schema")!=2:return false
 for field in ["chapter","sector","cleared","distance","driving","boss_stage","coins","health","energy","saved_at"]:
  if typeof(data.get(field)) not in [TYPE_INT,TYPE_FLOAT]:return false
 for field in ["events","collected"]:
  if not data.get(field) is Array:return false
 if data.has("boost_pads"):
  if not data.boost_pads is Array:return false
  for id in data.boost_pads:
   if typeof(id) not in [TYPE_INT,TYPE_FLOAT] or float(id)<0 or float(id)>1 or int(id)!=float(id):return false
 if data.has("upgrades"):
  if not data.upgrades is Dictionary:return false
  for key in ["hull","boost","nim"]:
   var level=data.upgrades.get(key,0)
   if typeof(level) not in [TYPE_INT,TYPE_FLOAT] or float(level)<0 or float(level)>3 or int(level)!=float(level):return false
 if data.has("gear"):
  if not data.gear is Dictionary:return false
  for key in data.gear:
   var n=data.gear[key]
   if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or n!=int(n) or n<0 or n>3:return false
   if key=="weapon" and n>2:return false
 for key in ["boss_hp","reward","chest_at"]:
  if data.has(key) and (typeof(data[key]) not in [TYPE_INT,TYPE_FLOAT] or data[key]<0 or data[key]>300):return false
 if data.has("claimed") and typeof(data.claimed)!=TYPE_BOOL:return false
 var c=int(data.chapter)
 var s=int(data.sector)
 var b=int(data.boss_stage)
 if c<0 or c>9 or s<0 or s>7 or b<0 or b>3:return false
 if data.get("phase") not in ["flag","drive","pending","complete"]:return false
 if data.phase=="flag" and (s!=0 or data.distance>3.01):return false
 if data.phase=="complete" and c!=9:return false
 if data.phase=="pending" and c==9:return false
 var won=data.phase in ["pending","complete"]
 if won!=(b==3) or (b>0 and s!=7):return false
 if data.cleared!=c+int(won):return false
 if data.driving<0 or data.distance<3 or data.health<=0:return false
 if data.has("route_seed"):
  var seed=data.route_seed
  if typeof(seed) not in [TYPE_INT,TYPE_FLOAT] or seed<1 or seed>2147483646 or seed!=int(seed):return false
 if data.has("legacy_junction") and typeof(data.legacy_junction)!=TYPE_BOOL:return false
 if data.has("route_version") and data.route_version!=5 and data.route_version!=6:return false
 for key in ["boss_intro_seen","victory_seen"]:
  if data.has(key) and typeof(data[key])!=TYPE_BOOL:return false
 return true

static func count_old()->int:
 var n=0
 for i in range(1,11):
  if FileAccess.file_exists(OLD+str(i)+".json") or FileAccess.file_exists(OLD+str(i)+".bak"):n+=1
 return n
static func load_slot(slot:int)->Dictionary:
 if slot<1 or slot>10:return {}
 for suffix in [".json",".bak"]:
  var p=PREFIX+str(slot)+suffix
  if not FileAccess.file_exists(p):continue
  var parsed=JSON.parse_string(FileAccess.get_file_as_string(p))
  if parsed is Dictionary and valid(parsed):return parsed
 return {}
static func save(slot:int,state:Dictionary)->bool:
 if slot<1 or slot>10:return false
 var p=PREFIX+str(slot)
 var data=state.duplicate(true)
 data.schema=2
 data.saved_at=Time.get_unix_time_from_system()
 if not valid(data):return false
 var f=FileAccess.open(p+".tmp",FileAccess.WRITE)
 if f==null:return false
 f.store_string(JSON.stringify(data));f.flush()
 var ok=f.get_error()==OK
 f.close()
 if not ok:return false
 if FileAccess.file_exists(p+".json"):
  var previous=JSON.parse_string(FileAccess.get_file_as_string(p+".json"))
  if previous is Dictionary and valid(previous):
   if DirAccess.rename_absolute(p+".json",p+".bak")!=OK:return false
 return DirAccess.rename_absolute(p+".tmp",p+".json")==OK
static func latest()->int:
 var best=0
 var stamp=0.0
 for i in range(1,11):
  var data=load_slot(i)
  if data.get("phase")=="complete" and data.get("victory_seen",true):continue
  if float(data.get("saved_at",0))>stamp:
   best=i;stamp=float(data.saved_at)
 return best
