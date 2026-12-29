# Élytron — vaisseau-observatoire orbital du Conseil des Cinq
**28 décembre 2026 — Préproduction.** Conception originale de WAGORA. L'Élytron est un vaisseau-station d'environ 175 m de long, autour duquel tourne un anneau gravitationnel à cinq modules. L'intérieur est une ressource séparée à l'échelle humaine (diamètre de la salle environ 19 m), destinée à la dernière cinématique.
 
| Ressource | Triangles | Animations |
|---|---:|---|
| WAGORA-Elytron-Exterieur-animated.glb | 105 652 | 4 |
| WAGORA-Elytron-Salle-du-Conseil-animated.glb | 57 144 | 2 |

## Fonctionnalités animées
- Extérieur : Gravity_Ring_Rotation, Drive_Pulse, Sensor_Sweep, Docking_Gates. Deux hangars latéraux, moteurs et feux en matériaux émissifs.
- Intérieur : Chamber_Doors, Renaissance_Hologram. Cinq sièges, consoles, table décagonale stylisée, baie orbitale réellement translucide et plafond fermé. Les positions Socket_Doyen_<nom> sont prévues pour les personnages debout et orientées vers la table (avant +Z des modèles du Conseil). Les positions Socket_Seat_<nom> servent à ajuster les clips d'assise ; les pieds et hanches doivent encore être retouchés dans la future cinématique. Les points caméra et Terre sont des repères, non un montage prêt à diffuser.
- Cinq doyens : Veyran, Dorian-Vale, Sareth, Odran, Malken, V2 acceptées par le créateur. V1 conservées comme archive, V2 à utiliser dans les scènes futures. Chaque V2 conserve 46 os, 20 clips et 10 morphs. Pas cinq nouveaux personnages : il s'agit des mêmes identités.

## Contrôle
Godot 4.8 : 7 fichiers GLB importés, les six clips du vaisseau/salle ont un mouvement réel échantillonné, les 100 clips des cinq doyens se chargent/jouent, 230 os et 50 morphs reconnus, cinq acteurs positionnés et correctement orientés vers la table. Bilan du test automatisé : 0 erreur. Voir qa/glb_elytron/RESULTS.txt. Aperçus Blender : qa/glb_elytron/renders/. Source de la modélisation : tools/build_elytron.py. Générer avec `WAGORA_ELYTRON_OUT=./exports/elytron blender -b -P tools/build_elytron.py`.

## À faire pour la production
Ajouter la Terre visible par les baies, l'environnement spatial, les voix, bruitages, déclencheur et bouton Passer, les plans caméra définitifs et la synchronisation labiale. Les animations du ring et du radar doivent être ralenties dans la scène finale si nécessaire. Mesurer la mémoire et le FPS Android, ajouter LOD/collisions si une séquence jouable intérieure est prévue. Le vaisseau n'est pas encore pilotable. L'aperçu autonome de recette ne remplace pas le futur jeu ni la cinématique finale.
