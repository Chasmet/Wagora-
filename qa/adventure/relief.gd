extends SceneTree
# Contrôle des courbes, du métrage et des raccordements, sans GPU.
const World=preload("res://game/World.gd")
const Story=preload("res://game/Story.gd")
const Chapters=preload("res://game/Chapters.gd")
var errors=0
var samples=0
func check(ok:bool,why:String):
 if not ok:
  errors+=1
  if errors<8:push_error(why)
func _initialize():call_deferred("go")
func go():
 if not OS.get_cmdline_user_args().has("--test"):quit(2);return
 var catalog=[]
 var biggest=0.0
 var slope=0.0
 var unique={}
 for ch in 10:
  for sec in 8:
   var w=World.new()
   root.add_child(w)
   w.chapter=ch;w.sector=sec;w.safe_mobile=true
   w.scenery=Node3D.new();w.add_child(w.scenery)
   w.build_rails()
   var history=[]
   var crest=-100.0
   var drop=0.0
   var shape=[]
   var prev=0.0
   var fork=w.branch_start
   for k in floori((w.total-19.)*4.):
    var d=k*.25
    var p=w.position_at(d)
    var hd=w.heading_at(d)
    if k%4==0:
     history.append([snappedf(p.x,.01),snappedf(p.z,.01),snappedf(p.y,.01)])
     shape.append(roundi(p.y*10))
    crest=maxf(crest,p.y)
    drop=maxf(drop,crest-p.y)
    slope=maxf(slope,absf(w.loop.relief.sample(d+.5)-w.loop.relief.sample(d-.5)))
    if d>=fork and d<=fork+24.:check(absf(p.y-w.position_at(fork).y)<.001,"Aiguille en pente")
    var delta=w.loop.physical(d)
    if k>0:
     check(delta>prev and absf(w.loop.advance(d-.25,delta-prev)-d)<.001,"Dérive du métrage")
    prev=delta
    var frame=w.track_frame(d)
    check(p.is_finite() and is_finite(hd) and absf(frame.determinant()-1.0)<.0002,"Repère de voie")
    samples+=1
   if w.loop.index>=0:
    for edge in [w.loop.mid-12.,w.loop.mid+12.]:
     check(w.loop.point(edge).distance_to(w.position_at(edge))<.002,"Raccord du looping")
   check(not unique.has(shape),"Profil répété")
   unique[shape]=true
   biggest=maxf(biggest,drop)
   catalog.append({"chapter":ch+1,"sec":sec+1,"world":Chapters.TITLES[ch],"name":Story.NAMES[ch][sec],"loop":w.loop.index>=0,"points":history,"drop":drop,"fork":fork,"length":w.loop.physical(w.total-19.)-w.loop.physical(3.)})
   w.free()
  await process_frame
 if OS.get_environment("WAGORA_MAPS")!="":
  var file=FileAccess.open(OS.get_environment("WAGORA_MAPS"),FileAccess.WRITE)
  file.store_string(JSON.stringify(catalog));file.close()
 print("RELIEF profils=",unique.size()," mesures=",samples," descente_max=",biggest," angle_max=",rad_to_deg(atan(slope))," erreurs=",errors)
 quit(1 if errors else 0)
