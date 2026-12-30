extends RefCounted
# Profil en long de chaque lieu de Story.NAMES, en mètres. Chaque ligne
# donne le premier sommet (ou creux), la variation jusqu'à l'aiguille,
# la variation après celle-ci, la position du sommet et une éventuelle
# épaule à mi-versant. Les rampes s'aplatissent avant chaque jonction.
const PROFILES=[
 # Verrebois • découverte des collines, puis la cassure du ravin
 [[4,-8,3,36,0],[7,-13,6,40,-2],[-8,10,-4,30,0],[3,-17,9,26,2],[13,-16,-7,44,0],[17,-32,7,37,0],[-5,14,-13,29,4],[12,-21,6,42,0]],
 # Soran • émergence, canopée et passerelles ondulantes
 [[-6,19,-9,25,0],[5,-15,12,29,5],[14,-7,-13,46,0],[18,-23,6,42,-3],[9,-27,15,34,0],[-10,17,-8,33,3],[8,-13,7,32,-4],[15,-24,-5,45,0]],
 # Quartz • puits de mine et remontées à la surface
 [[-21,6,5,45,0],[-12,-17,9,39,-3],[4,-23,-9,28,0],[-16,22,-9,41,0],[-19,-10,11,45,3],[6,-26,5,34,0],[-10,19,10,26,0],[-14,-18,-7,38,0]],
 # Braise • dunes, cratères et cheminées
 [[6,-19,-5,32,3],[11,-16,10,32,-4],[-7,24,-14,29,0],[18,-33,-8,39,0],[5,11,-17,26,-2],[-11,15,9,36,0],[14,-28,6,37,0],[9,-19,-14,29,4]],
 # Opale • d'île en île, le niveau de la mer réapparaît
 [[10,-12,6,40,0],[14,-19,8,47,0],[-4,12,-10,33,2],[9,-20,11,25,0],[-6,18,-7,28,4],[13,-24,14,39,0],[21,-25,4,48,0],[16,-26,10,42,0]],
 # Givrelac • crêtes étroites et chute sous la corniche
 [[18,-21,12,49,0],[13,-28,11,32,0],[22,-14,-13,50,0],[17,-21,14,34,4],[19,-38,5,38,0],[10,-32,-9,30,0],[-14,27,-16,35,0],[21,-31,10,42,0]],
 # Azur • ascensions entre les terrasses de la ville suspendue
 [[23,10,-20,50,0],[9,16,-14,30,0],[12,-21,16,40,-3],[20,-26,6,46,0],[-9,24,7,30,0],[11,-29,14,34,0],[19,8,-17,43,0],[16,-32,12,38,0]],
 # Forge • étages de l'usine et escaliers mécaniques
 [[-14,-13,8,40,0],[6,-12,13,31,2],[11,8,-14,35,0],[-16,15,-8,38,-3],[7,-22,5,27,3],[15,-14,9,46,0],[5,16,-19,26,0],[12,-24,-9,37,0]],
 # Nacre • brèches successives dans la brume
 [[8,-31,14,29,0],[-8,14,-15,33,-4],[19,-25,9,41,0],[-15,20,7,36,0],[12,-22,8,40,4],[5,14,-18,31,0],[17,-30,6,36,0],[10,-27,11,34,0]],
 # Horizon • les dernières grandes traversées au-dessus du vide
 [[14,-17,11,36,3],[17,-24,-7,42,0],[-9,26,-12,32,0],[13,-31,9,33,0],[9,-20,16,27,4],[21,-35,7,42,0],[-12,23,-14,28,0],[18,-36,12,37,0]]
]
var anchors=PackedVector2Array()
func configure(ch:int,sector:int,fork:float,total:float,inversion:bool)->void:
 var row:Array=PROFILES[ch][sector]
 var end=fork-4.0
 var peak=minf(float(row[3]),end-27.0)
 var altitude=float(row[0])
 var fall=clampf(float(row[1]),-(end-peak)*.94,(end-peak)*.83)
 anchors=PackedVector2Array([Vector2(6,0),Vector2(peak,altitude)])
 if row[4]!=0 and end-peak>32:
  anchors.append(Vector2((peak+end)*.5,altitude+.5*fall+row[4]))
 altitude+=fall
 anchors.append(Vector2(end,altitude))
 var start=fork+26.0
 anchors.append(Vector2(start,altitude))
 var landing=total-(57.0 if inversion else 39.0)
 if landing-start>=12:
  var limit=(landing-start)*.78
  anchors.append(Vector2(landing,altitude+clampf(row[2],-limit,limit)))

func sample(d:float)->float:
 var a=anchors[0]
 if d<=a.x:return a.y
 for i in range(1,anchors.size()):
  var b=anchors[i]
  if d<=b.x:return lerpf(a.y,b.y,smoothstep(a.x,b.x,d))
  a=b
 return a.y
