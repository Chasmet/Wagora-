extends Node3D
## Un spectacle local, sans collision ni nouvelle commande. Les distances sont
## celles du parcours, les effets sont orientés dans le repère du rail.
signal warning(text:String)
const CUES = [
 "Kovi — La falaise cède ! Nim, dégage la voie !",
 "Kovi — Regarde ! Les Luméoles nous ouvrent un passage.",
 "Radio — Un écho… Les cristaux répondent !",
 "Maïa — Trois jets de vapeur. Compte avec moi !",
 "Kovi — Des raies de verre ! Elles sautent par-dessus nous !",
 "Kovi — Nim, fends la glace !",
 "Luma — Les paratonnerres ! Reste entre les deux !",
 "Kovi — Des drones de surveillance ! On nous suit.",
 "Kovi — Deux étoiles, une pause, une étoile… Le code de Mara !",
 "Mara — Un tir depuis l’orbite ! Nim, protège le convoi !"]
const SPECIAL = [5,3,4,2,4,5,5,3,1,6]
var world
var chapter:int
var marker:float = -1.0
var _age:float = -1.0
var _done:=false
var _hit:=false
var _parts:Array[Node3D]=[]
var _rng:=RandomNumberGenerator.new()
var _meshes:Dictionary={}
var _paints:Dictionary={}
var _mirror:=1.0

func prepare(w,ch:int,sector:int)->void:
 world=w;chapter=ch;hide()
 if not sector in [0,2,5,SPECIAL[ch]]:return
 _rng.seed=38417+ch*173+sector*101
 _mirror=1.0 if (sector+ch)%2 else -1.0
 # Les voies libres sont évaluées APRÈS la génération de tous les obstacles.
 var best:=-INF
 var target:=0.08 if sector==0 else _rng.randf_range(0.16,0.82)
 for m in range(36,int(w.total)-48):
  if m>=w.branch_start-34 and m<=w.branch_start+40:continue
  if w.has_method("loop_clearance") and (w.loop_clearance(m) or w.loop_clearance(m-15) or w.loop_clearance(m+4)):continue
  var back:=minf(m,60.0);var front:=minf(w.total-m,60.0)
  for e in w.world_events:
   if e.d<=m:back=minf(back,m-e.d)
   else:front=minf(front,e.d-m)
  if minf(front,back)<26.0:continue
  var straight:=cos(w.heading_at(m)-w.heading_at(m-13.0))
  var score:=minf(37,front)+minf(35,back)+straight*16.0-absf(m/w.total-target)*35.0
  if score>best:best=score;marker=m
 if marker<0:return
 position=w.position_at(marker);rotation.y=w.heading_at(marker)
 if not world.safe_mobile:_build()

func tick(d:float,dt:float)->void:
 if _done or marker<0:return
 var left:=marker-d
 if left>15.0:return
 if left< -3.0 or (_age<0 and left<2.0) or (world.has_method("loop_clearance") and world.loop_clearance(d)):
  _end();return
 if _age<0:
  _age=0.0;show()
  warning.emit(CUES[chapter])
 _age+=dt
 # L'événement se joue aussi à vitesse réduite. On dégage toujours la vue
 # avant que le wagon n'arrive, même si le joueur accélère.
 var t:=maxf(_age*0.45,1.0-left/15.0)
 if t>=1.15:
  _end();return
 if not _hit and t>=0.40:
  _hit=true
  if chapter in [0,3,5,6,9]:
   if chapter in [0,5,9] and world.has_method("fire_at"):
    world.fire_at(position+Vector3.UP*3.0)
   world.impact(0.38 if chapter!=9 else 0.62)
   if not world.safe_mobile:world.burst(position+Vector3.UP*3.0,true)
 if not world.safe_mobile:_animate(t)

func _end()->void:
 _done=true;hide()
 # Hide and retain these small meshes until the sector is unloaded.
 process_mode=Node.PROCESS_MODE_DISABLED

func _model(parent:Node3D,kind:String,color:String,size:Vector3,at:Vector3=Vector3.ZERO,glow:float=0.0)->MeshInstance3D:
 if not _meshes.has(kind):
  var mesh
  match kind:
   "sphere":
    mesh=SphereMesh.new();mesh.radius=0.5;mesh.height=1.0;mesh.radial_segments=10;mesh.rings=5
   "rock":
    mesh=SphereMesh.new();mesh.radius=0.5;mesh.height=1.0;mesh.radial_segments=5;mesh.rings=2
   "ring":
    mesh=TorusMesh.new();mesh.outer_radius=.5;mesh.inner_radius=.46;mesh.rings=32;mesh.ring_segments=5
   "gem":
    mesh=PrismMesh.new()
   _:
    mesh=BoxMesh.new()
  _meshes[kind]=mesh
 var key:=color+str(glow)
 if not _paints.has(key):
  var mat:=StandardMaterial3D.new()
  mat.albedo_color=Color(color);mat.roughness=0.52
  if glow>0:
   mat.emission_enabled=true;mat.emission=Color(color);mat.emission_energy_multiplier=glow
  _paints[key]=mat
 var obj:=MeshInstance3D.new()
 obj.mesh=_meshes[kind];obj.material_override=_paints[key]
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(obj);obj.scale=size;obj.position=at
 return obj

func _build()->void:
 var count:int=[24,17,13,3,4,22,2,5,3,7][chapter]
 for i in count:
  var n:=Node3D.new();add_child(n);_parts.append(n)
  match chapter:
   0: # La paroi se fracture, le souffle repousse les blocs de part et d'autre.
    _model(n,"rock",["865944","c68750","514143","f7b348"][i%4],Vector3(1,.75,.88)*_rng.randf_range(.44,1.86),Vector3.ZERO,.6 if i%4==3 else 0)
   1: # Les ailes battent indépendamment des deux spirales de lumière.
    _model(n,"sphere","fff194",Vector3(.23,.36,.25),Vector3.ZERO,2.1)
    for s in [-1,1]:
     _model(n,"sphere","60ffb3" if i%2 else "b6a2ff",Vector3(.38,.17,.13),Vector3(s*.23,.09,0),1.0)
   2: # Quartz qui sort de terre et propage des cercles sonores.
    if i<10:
     _model(n,"gem","7041aa",Vector3(.64,3,.54),Vector3.UP*1.5,.25)
     _model(n,"gem","5cf3ff",Vector3(.12,2.75,.57),Vector3.UP*1.6,1.25)
    else:
     _model(n,"ring","70ffff",Vector3.ONE,Vector3.ZERO,1.6).rotation.x=PI*.5
   3: # Trois colonnes brûlantes, avec une gerbe de cendres.
    _model(n,"sphere","ff651a",Vector3(.91,7,.91),Vector3.UP*2.85,1.05)
    for j in 8:
     var a:=j*TAU/8
     _model(n,"rock","ffd765" if j%2 else "ffaa49",Vector3(.45,1.1,.45),Vector3(cos(a),4.3+j*.31,sin(a)),1.0)
   4: # Raies d'Opale et leur double queue luminescente.
    _model(n,"sphere","26739b",Vector3(1.0,.47,1.67))
    for s in [-1,1]:
     var wing:=_model(n,"gem","49ddd9",Vector3(1.82,1.43,.17),Vector3(s*.96,0,0),.35)
     wing.rotation.x=PI*.5;wing.rotation.z=-s*.91
    for s in [-1,1]:
     _model(n,"sphere","e3ffae",Vector3.ONE*.15,Vector3(.23*s,.04,-.7),1.4)
     _model(n,"sphere","9effee",Vector3(.064,.074,2.19),Vector3(s*.14,-.04,1.26),1.25)
   5: # Deux rideaux de glace cèdent sous la pression de Nim.
    _model(n,"gem","89d7fe" if i%3 else "e5ffff",Vector3(.55,1.8+i%4*.43,.5),Vector3.ZERO,.32)
   6: # Deux éclairs ramifiés conduits vers des bornes d'Azur.
    _model(n,"box","244764",Vector3(.32,3.8,.32),Vector3.UP*1.7)
    _model(n,"sphere","dafffd",Vector3.ONE*.65,Vector3.UP*3.61,1.25)
    for j in 12:_model(n,"box","9ecfff" if j%2 else "faedff",Vector3.ONE,Vector3.ZERO,2.6)
   7: # Les drones balayent la voie puis rompent leur formation.
    _model(n,"box","253249",Vector3(.88,.52,.65))
    _model(n,"sphere","ff4a38",Vector3(.33,.31,.21),Vector3(0,0,-.34),2.1)
    _model(n,"box","ff6025",Vector3(.034,4,.034),Vector3(0,-2,0),1.5)
    for s in [-1,1]:
     _model(n,"ring","b58b69",Vector3(.72,.72,.72),Vector3(s*.64,0,0),.25)
   8: # Le code secret des deux enfants, dans le ciel.
    _model(n,"sphere","fff7ad",Vector3.ONE*.57,Vector3.ZERO,2.1)
    for j in 8:
     _model(n,"sphere","ffbf5b" if i!=2 else "e898fa",Vector3.ONE*(.45-.055*j),Vector3(-.44*j,.21*j,0),1.25)
   9: # Cinq rayons du Conseil contre la double onde de protection.
    if i<5:
     _model(n,"box","ff4642",Vector3(.11,21,.11),Vector3.UP*10.5,2.25)
     _model(n,"sphere","ffb758",Vector3.ONE*.41,Vector3.ZERO,1.0)
    else:
     _model(n,"ring","b292ff" if i==5 else "68ffff",Vector3.ONE,Vector3.ZERO,1.45).rotation.x=PI*.5

func _animate(t:float)->void:
 var envelope:=maxf(.001,smoothstep(0,.15,t)*(1.0-smoothstep(.86,1.13,t)))
 var burst:=smoothstep(.31,.82,t)
 for i in _parts.size():
  var n:=_parts[i]
  var side:=1.0 if i%2 else -1.0
  var a:=i*2.39996
  n.scale=Vector3.ONE*envelope
  match chapter:
   0:
    n.position=Vector3(side*(.33+(1.45+5.0*burst)*absf(sin(a))),3.74+cos(a)*1.35+.59*sin(i*1.52)+burst*(3.25-7.5*burst),sin(a)*1.8)
    n.rotation=Vector3(a+t*4,a*2,t*6)
   1:
    var angle:=a+4.4*t
    n.position=Vector3(cos(angle)*(1.45+t*1.8),3.2+sin(angle)*1.87+t*1.5,-2.1+i*.24)
    for j in [1,2]:n.get_child(j).rotation.z=sin(_age*27+a)*(.85 if j==1 else -.85)
   2:
    if i<10:
     n.position=Vector3(side*(2.5+.34*cos(a)),0,(int(i/2)-2)*1.2)
     n.scale.y*=.4+sin(t*PI)*.74+.28*sin(a+8*t)
     n.rotation.z=-side*.29
    else:
     var p:=clampf(t*1.48-(i-10)*.22,0,1)
     n.position=Vector3(0,2.35,-p*2.8)
     n.scale*=maxf(.001,p*8.6*(1.0-smoothstep(.8,1,p)))
   3:
    var p:=clampf((t-.203*i)*1.7,0,1)
    n.position=Vector3(_mirror*side*2.96,0,(i-1)*2.1)
    n.scale.y*=maxf(.001,sin(p*PI))
    n.rotation.y=p*3.5
   4:
    var p:=t*1.44-i*.15
    n.position=Vector3(_mirror*lerpf(-6,6,p),1.0+(4.0+.45*i)*sin(clampf(p,0,1)*PI),i-1.6)
    n.rotation.y=-_mirror*PI*.5;n.rotation.x=cos(p*PI)*.55
    for j in [1,2]:n.get_child(j).rotation.y=(.27+sin(_age*6+i)*.37)*(1 if j==1 else -1)
   5:
    n.position=Vector3(side*(1.81+.185*float(i/2)+3.6*burst),1.1+i%3*.38+burst*(7.1-9.9*burst),sin(a)*2.4)
    n.rotation.z=side*(.21+burst*(1.42+.2*(i%5)))
    n.rotation.x=burst*4.8
   6:
    n.position=Vector3(side*3.1,0,0)
    var prev:=Vector3.UP*3.61
    for j in 12:
     var x:=.66*sin(j*9.34+i+floor(t*8.0))
     var next:=Vector3(x,4.52+j*.91,0)
     var rod:=n.get_child(2+j) as MeshInstance3D
     rod.position=(prev+next)*.5
     rod.rotation.z=-atan2(next.x-prev.x,next.y-prev.y)
     rod.scale=Vector3(.105,prev.distance_to(next)+.06,.105)
     prev=next
   7:
    n.position=Vector3((i-2)*(1.5+burst*1.87),3.35+abs(i-2)*.64+burst*3.9+sin(a+t*6)*.3,-1+cos(a)*.95)
    n.rotation.z=sin(a+t*7)*.4
   8:
    var p:=clampf((t-[0.0,.20,.63][i])*2.4,0,1)
    n.position=Vector3(lerpf(-6,6,p),7.3-4.1*p+sin(p*PI)*.64+i*.41,i-1)
    n.scale*=maxf(.001,sin(p*PI))
   9:
    if i<5:
     n.position=Vector3((i-2)*(.72+burst*1.42),3.68+.54*sin(t*4.0)+burst*2.2,0)
     n.rotation.z=(i-2)*(.13+.29*burst)
    else:
     n.position=Vector3(0,1.05,(i-5)*.51)
     n.scale*=4.74+i*.26+.77*sin(7.5*t+i)
