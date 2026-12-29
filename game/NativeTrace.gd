extends RefCounted
# Compact, local report for REASON_CRASH_NATIVE. Called only on demand.
# The kernel log, raw memory, registers, command line, paths and device
# fingerprint in the tombstone never enter the exported diagnostic.
# Schema: android.googlesource.com/platform/system/core/+/refs/heads/main/debuggerd/proto/tombstone.proto
const LIMIT = 4194304
const MAX_FRAMES = 16
const FIELD_BUDGET = 60000

static func read_record(record, bridge) -> Dictionary:
 # Android returns tombstones since API 31. InputStream.readNBytes(int)
 # is available starting with API 33 and returns PackedByteArray via JNI.
 var pipe = record.getTraceInputStream()
 if pipe == null:
  return {"status":"unavailable" if bridge.get_exception()==null else "open_failed"}
 var data = pipe.readNBytes(LIMIT + 1)
 var read_failed:bool = bridge.get_exception()!=null
 pipe.close()
 if read_failed or not data is PackedByteArray:return {"status":"read_failed"}
 return parse(data)

static func parse(data:PackedByteArray) -> Dictionary:
 if data.is_empty():return {"status":"empty"}
 var reader = Decoder.new()
 reader.buf = data
 return reader.decode()

class Decoder:
 var buf:PackedByteArray
 var pos:int = 0
 var budget:int = FIELD_BUDGET
 var bad:bool = false
 var number:int = 0
 var wire:int = 0
 var value:int = 0
 var start:int = 0
 var end:int = 0

 func varint(stop:int) -> int:
  var total:int = 0
  for i in range(10):
   if pos>=stop:
    bad=true
    return 0
   var octet:int = buf[pos]
   pos+=1
   if i==9 and octet>1:
    bad=true
    return 0
   total |= (octet & 127) << (7*i)
   if (octet & 128)==0:return total
  bad=true
  return 0

 # Record byte spans, avoiding copies of nested thread/memory payloads.
 func advance(stop:int) -> bool:
  if bad or pos>=stop:return false
  budget-=1
  if budget<0:
   bad=true
   return false
  var key:int=varint(stop)
  if bad or key<8 or key>4294967295:
   bad=true
   return false
  wire=key&7
  number=key>>3
  value=0
  var length:int=0
  match wire:
   0:value=varint(stop)
   1:length=8
   2:length=varint(stop)
   5:length=4
   _:
    bad=true
    return false
  if bad or length<0 or length>stop-pos:
   bad=true
   return false
  start=pos
  pos+=length
  end=pos
  return true

 func text(max_bytes:int) -> String:
  # Machine identifiers only. Skip arbitrary binary or non-ASCII names.
  if end-start>max_bytes:return ""
  for j in range(start,end):
   if buf[j]<32 or buf[j]>126:return ""
  return buf.slice(start,end).get_string_from_ascii()

 func signal_info(a:int,b:int) -> Dictionary:
  var info:Dictionary={}
  pos=a
  while advance(b):
   if number==1 and wire==0:info["signal"]=value
   if number==3 and wire==0:info["code"]=value
   if number==4 and wire==2:
    var name=text(32)
    if name in ["SEGV_MAPERR","SEGV_ACCERR","SEGV_MTEAERR","SEGV_MTESERR","BUS_ADRALN","BUS_ADRERR","SI_TKILL","SI_USER"]:
     info["code_name"]=name
  return info

 func role(raw:String) -> String:
  var lower=raw.to_lower()
  for tag in ["audio","aaudio","oboe","render","glthread","godot","vulkan","mali","adreno","worker","binder","main","wagora"]:
   if lower.contains(tag):return tag
  return "other"

 func module_name(raw:String) -> String:
  var f=raw.get_file()
  if f=="base.apk":return f
  if not f.ends_with(".so") or f.length()>88:return "other"
  for c in f:
   if not "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-+.".contains(c):return "other"
  return f

 func frame(a:int,b:int) -> Dictionary:
  var out={"module":"other","rel_pc":"0x0"}
  var fn=""
  var offset:int=0
  pos=a
  while advance(b):
   if number==1 and wire==0:out.rel_pc="0x%x"%value
   if number==6 and wire==2:out.module=module_name(text(512))
   if number==4 and wire==2:
    fn=text(512).get_slice("(",0).left(96)
    if fn.contains("/") or fn.contains("\\") or fn.contains("@"):fn=""
   if number==5 and wire==0:offset=value
   if number==8 and wire==2:
    var build=text(80)
    if build.length()>=8 and build.is_valid_hex_number(false):out["build_id"]=build
  if not fn.is_empty() and out.module!="other":
   out["symbol"]=fn
   out["offset"]=offset
  return out

 func thread_info(a:int,b:int) -> Dictionary:
  var frames:Array[Dictionary]=[]
  var builds:Dictionary={}
  var thread_role="other"
  pos=a
  while advance(b):
   if number==2 and wire==2:thread_role=role(text(64))
   if number==4 and wire==2 and frames.size()<MAX_FRAMES:
    var entry=frame(start,end)
    if entry.has("build_id"):
     if entry.module!="other":builds[entry.module]=entry.build_id
     entry.erase("build_id")
    frames.append(entry)
  return {"thread_role":thread_role,"frames":frames,"build_ids":builds}

 func decode() -> Dictionary:
  var stop:int=mini(buf.size(),LIMIT)
  var tid:int=0
  var info:Dictionary={}
  var threads:Dictionary={}
  while advance(stop):
   if number==6 and wire==0:tid=value
   if number==10 and wire==2:info=signal_info(start,end)
   if number==16 and wire==2:
    var entry_end=end
    pos=start
    var key:int=0
    var limits=Vector2i(-1,-1)
    while advance(entry_end):
     if number==1 and wire==0:key=value
     if number==2 and wire==2:limits=Vector2i(start,end)
    if key>0 and limits.x>=0 and threads.size()<1024:threads[key]=limits
   if tid>0 and threads.has(tid) and info.has("signal"):break
  if bad:return {"status":"truncated" if buf.size()>LIMIT else "malformed"}
  if tid<=0 or not threads.has(tid):return {"status":"too_large" if buf.size()>LIMIT else "thread_missing"}
  var section:Vector2i=threads[tid]
  var result=thread_info(section.x,section.y)
  if bad:return {"status":"malformed_thread"}
  result.merge(info)
  result["status"]="ok" if not result.frames.is_empty() else "no_frames"
  return result
