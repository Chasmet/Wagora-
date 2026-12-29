extends SceneTree
# godot --headless --path <copie> -s distance.gd
# La copie contient ce script, project.godot et game/Route.gd.
# Même convention que World.build_rails : les événements sont placés par
# rapport au rail entier, y compris les marges de départ et de fin.
const Route = preload("res://game/Route.gd")
const CHAPTERS := 10
const SECTORS := 8
const EPS := 0.001
const TYPES := ["simple", "switch", "repair", "rescue"]

var failures := 0
var here := ""
var shapes := {}
var no_gate: PackedStringArray = []
var loops=0
var first_margin := INF
var last_margin := INF
var gap := INF
var shortest := INF
var longest := 0.0

func check(ok:bool, reason:String) -> void:
 if not ok:
  failures += 1
  printerr("ÉCHEC ",here," — ",reason)

func clock(seconds:float) -> String:
 var ticks := roundi(seconds)
 return "%d:%02d" % [floori(float(ticks)/60.0),ticks%60]

func measure(c:int,s:int,stats:Dictionary) -> void:
 here="CH%02d/S%d" % [c+1,s+1]
 var rail := Route.layout(c,s)
 check(not rail.is_empty(),"rail absent")
 if rail.is_empty():return
 check(rail==Route.layout(c,s),"tracé instable à la reprise")
 # Recalcul de la longueur et des raccords. Si z progresse partout,
 # aucun croisement du rail central ne permet de couper un lacet.
 var point := Vector3.ZERO
 var angle := 0.0
 var total := 0.0
 var signature := ""
 var up := 0
 var down := 0
 var turns := 0
 for seg in rail:
  var curve := int(seg.curve)
  var slope := float(seg.slope)
  var origin:Vector3=seg.p
  check(absf(float(seg.start)-total)<EPS,"abscisse discontinue")
  check(point.distance_to(origin)<EPS,"rail disjoint")
  check(absf(float(seg.angle)-angle)<EPS,"mauvais cap de raccordement")
  check(curve in [-1,0,1] and slope in [-1.25,0.0,1.25],"géométrie inconnue")
  check(curve==0 or slope==0,"courbe et rampe sur le même élément")
  var length := 8.0 if curve==0 else Route.RADIUS*Route.ARC
  check(length>0 and absf(length-float(seg.length))<EPS,"longueur incorrecte")
  var offset := Vector3(0,slope,8)
  if curve!=0:
   offset=Vector3(curve*Route.RADIUS*(1.0-cos(Route.ARC)),0,Route.RADIUS*sin(Route.ARC))
   turns+=1
  elif slope>0:up+=1
  elif slope<0:down+=1
  point=origin+offset.rotated(Vector3.UP,angle)
  angle+=curve*Route.ARC
  check(point.is_finite() and point.z>origin.z and absf(angle)<PI*0.5,"retour ou croisement du tracé")
  total+=length
  signature+="%d" % (2+curve+2*signi(roundi(slope)))
 check(up>0 and down>0 and turns>0,"absence de relief ou de virages")
 check(not shapes.has(signature),"tracé identique à un autre secteur")
 shapes[signature]=true
 var finish := total-Route.STOP
 var meters := finish-Route.START
 check(absf(meters-Route.distance_of(c,s))<EPS,"écart avec Route.distance_of")
 check(0<Route.START and Route.START<finish and finish<total,"marges d’arrivée impossibles")
 check(meters>=600,"secteur raccourci sous 600 m")
 var loop=preload("res://game/Loop.gd").new()
 loop.prepare(rail,total,c,s)
 if s in loop.SCHEDULE[c]:
  check(loop.index>0,"looping absent")
  loops+=1
  var ax=loop.mid
  var dt=Route.START
  var len3d=0.0
  while dt<finish-0.0001:
   var step=minf(1.35,loop.physical(finish)-loop.physical(dt))
   var nxt=loop.advance(dt,step)
   check(nxt>dt and absf(loop.physical(nxt)-loop.physical(dt)-step)<0.00001,"avance")
   dt=nxt;len3d+=step
  check(absf(len3d-meters-loop.extra)<0.01,"métrage en boucle")
  check(loop.point(ax-12).distance_to(rail[loop.index-1].p)<0.002,"raccord amont")
  check(loop.point(ax+12).distance_to(rail[loop.index+2].p)<0.002,"raccord aval")
  check(loop.frame(ax).y.y<-.93,"pas d’inversion")
  for k in 241:
   var frame=loop.frame(ax-12+0.1*k)
   check(absf(frame.determinant()-1.0)<0.01,"orientation instable")
  meters+=loop.extra
 shortest=minf(shortest,meters)
 longest=maxf(longest,meters)
 var fork := total*0.43
 check(Route.START<fork and fork+24.0<finish,"aiguillage hors trajet")
 var events := Route.events(c,s,total)
 check(events==Route.events(c,s,total),"événements instables à la reprise")
 check(events.size()>=8,"trop peu d’événements")
 var prev := Route.START
 var gates := 0
 var kinds := {}
 for ev in events:
  var at := float(ev.d)
  check(Route.START<at and at<finish,"événement après l’arrivée ou avant le départ")
  check(absf(loop.mid-at)>17,"obstacle dans le looping")
  check(at-prev>=30.0,"événements inversés ou trop proches")
  check(at<=fork-22.0 or at>=fork+48.0,"obstacle dans le détour")
  check(not ev.done and not ev.armed and not ev.warning and ev.node==null,"événement déjà actif ou passé")
  check(ev.kind in ["jump","brake","attack","gate"],"commande inconnue")
  check(ev.side in [-1,1] and ev.type in TYPES,"côté ou mécanisme inconnu")
  if ev.kind=="gate":gates+=1
  else:check(ev.type=="simple","mécanisme hors barrière")
  if prev>Route.START:gap=minf(gap,at-prev)
  else:first_margin=minf(first_margin,at-prev)
  prev=at
  kinds[ev.kind]=true
 check(kinds.size()>=3,"moins de trois actions distinctes")
 check(finish-prev>=40.0,"dernier obstacle trop près de la sortie")
 last_margin=minf(last_margin,finish-prev)
 if gates==0:no_gate.append(here)
 stats.meters+=meters
 stats.events+=events.size()
 stats.gates+=gates
 stats.turns+=turns
 stats.ramps+=up+down

func _initialize() -> void:
 here="Campagne"
 check(Route.SECTORS==SECTORS and Route.BOSS_MOVES.size()==CHAPTERS,"format de campagne incohérent")
 check(Route.SPEED>0.0,"vitesse de référence incorrecte")
 if failures>0:
  quit(1)
  return
 var campaign := 0.0
 var encounters := 0
 var barriers := 0
 var turns := 0
 var ramps := 0
 print("WAGORA — Mesures déterministes des parcours dans Godot ",Engine.get_version_info().string)
 print("Distances de progression de Route.gd, du départ jusqu’à l’arrêt, hors marges.")
 print("Temps de conduite calculé à %.1f m/s (%.1f km/h), sans freinage, arrêts, boss ni scènes." % [Route.SPEED,Route.SPEED*3.6])
 print("CH | Secteurs | Distance (m) | Temps (min:s) | Événements | Barrières | Virages | Rampes")
 for c in CHAPTERS:
  here="CH%02d" % (c+1)
  var moves=Route.BOSS_MOVES[c]
  check(moves.size()==3,"enchaînement final incomplet")
  for move in moves:check(Route.MOVES.has(move),"commande finale absente")
  var stats := {"meters":0.0,"events":0,"gates":0,"turns":0,"ramps":0}
  for s in SECTORS:measure(c,s,stats)
  print("%02d | %8d | %12.1f | %13s | %10d | %9d | %7d | %6d" % [c+1,SECTORS,stats.meters,clock(stats.meters/Route.SPEED),stats.events,stats.gates,stats.turns,stats.ramps])
  campaign+=stats.meters
  encounters+=stats.events
  barriers+=stats.gates
  turns+=stats.turns
  ramps+=stats.ramps
 check(shapes.size()==80,"le nombre de tracés uniques diffère de 80")
 print("Total — %d secteurs distincts, %.1f m, %s de conduite à vitesse constante, %d événements dont %d barrières, %d virages et %d rampes." % [shapes.size(),campaign,clock(campaign/Route.SPEED),encounters,barriers,turns,ramps])
 check(loops==30,"loopings")
 print(loops," inversions 3D")
 print("Plage par secteur — %.1f à %.1f m. Distances minimales — départ %.1f m, entre événements %.1f m, avant arrêt %.1f m." % [shortest,longest,first_margin,gap,last_margin])
 if not no_gate.is_empty():print("Sans barrière intermédiaire — ",", ".join(no_gate))
 print("Portée — géométrie, ordre des événements, dégagement des bifurcations et de l’arrivée, séquences des boss.")
 print("Les transitions, les sauvegardes et la durée réelle d’une partie demandent un essai du jeu.")
 print("WAGORA_ROUTE_PASS" if failures==0 else "WAGORA_ROUTE_FAIL %d" % failures)
 quit(0 if failures==0 else 1)
