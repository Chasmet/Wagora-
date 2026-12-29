# WAGORA — Les dix boss animés

Dix modèles 3D originaux avec maillages, textures PBR intégrées, armatures et 14 animations par modèle. Créés avec Blender; interprétations stylisées des illustrations originales, et non reconstructions exactes.

## Catalogue

| Chapitre | Boss | Articulations | Triangles | Taille |
|---|---|---:|---:|---:|
| 1 | Gardien des Traverses | 27 | 79,116 | 4.96 Mo |
| 2 | Cerf de Brume | 22 | 36,326 | 2.95 Mo |
| 3 | Broyeur d’Écho | 33 | 91,328 | 5.59 Mo |
| 4 | Four ambulant | 22 | 59,072 | 3.96 Mo |
| 5 | Léviathan des Marées | 26 | 55,716 | 3.55 Mo |
| 6 | Veilleur du Sommet | 28 | 70,728 | 4.48 Mo |
| 7 | Aiguilleur d’Azur | 18 | 52,700 | 3.29 Mo |
| 8 | Régulateur Noir | 23 | 58,180 | 3.76 Mo |
| 9 | Sentinelle des Brumes | 29 | 40,804 | 3.61 Mo |
| 10 | Orchestrateur | 32 | 112,652 | 6.81 Mo |

## Animations par modèle

- **Gardien des Traverses** : B01_Idle, B01_Alert, B01_Walk, B01_Charge, B01_Turn_Left, B01_Turn_Right, B01_Clamp_Slam, B01_Rail_Grasp, B01_Guard, B01_Hit_Reaction, B01_Stagger, B01_Maintenance_Reset, B01_Defeat, B01_Recover
- **Cerf de Brume** : B02_Idle, B02_Alert, B02_Walk, B02_Charge, B02_Turn_Left, B02_Turn_Right, B02_Antler_Warn, B02_Protective_Stomp, B02_Guard, B02_Hit_Reaction, B02_Stagger, B02_Calm_Down, B02_Pacified, B02_Recover
- **Broyeur d’Écho** : B03_Idle, B03_Alert, B03_Walk, B03_Charge, B03_Turn_Left, B03_Turn_Right, B03_Quartz_Crush, B03_Twin_Claw_Sweep, B03_Guard, B03_Hit_Reaction, B03_Stagger, B03_Resonance_Overload, B03_Defeat, B03_Recover
- **Four ambulant** : B04_Idle, B04_Alert, B04_Walk, B04_Charge, B04_Turn_Left, B04_Turn_Right, B04_Furnace_Stomp, B04_Shield_Sweep, B04_Guard, B04_Hit_Reaction, B04_Stagger, B04_Cooling_Vent, B04_Defeat, B04_Recover
- **Léviathan des Marées** : B05_Idle, B05_Alert, B05_Swim, B05_Flight_Fast, B05_Turn_Left, B05_Turn_Right, B05_Tidal_Sweep, B05_Tail_Whip, B05_Guard, B05_Hit_Reaction, B05_Stagger, B05_Beacon_Sync, B05_Defeat, B05_Recover
- **Veilleur du Sommet** : B06_Idle, B06_Alert, B06_Walk, B06_Charge, B06_Turn_Left, B06_Turn_Right, B06_Horn_Thrust, B06_Ice_Stomp, B06_Guard, B06_Hit_Reaction, B06_Stagger, B06_Deploy_Bridge, B06_Defeat, B06_Recover
- **Aiguilleur d’Azur** : B07_Idle, B07_Alert, B07_Hover, B07_Flight_Fast, B07_Turn_Left, B07_Turn_Right, B07_Signal_Barrage, B07_Rotor_Sweep, B07_Guard, B07_Hit_Reaction, B07_Stagger, B07_Route_Override, B07_Defeat, B07_Recover
- **Régulateur Noir** : B08_Idle, B08_Alert, B08_Walk, B08_Charge, B08_Turn_Left, B08_Turn_Right, B08_Module_Strike, B08_Reactor_Surge, B08_Guard, B08_Hit_Reaction, B08_Stagger, B08_Desynchronize, B08_Defeat, B08_Recover
- **Sentinelle des Brumes** : B09_Idle, B09_Alert, B09_Walk, B09_Charge, B09_Turn_Left, B09_Turn_Right, B09_Wing_Gust, B09_Spectral_Breath, B09_Guard, B09_Hit_Reaction, B09_Stagger, B09_Mist_Awakening, B09_Defeat, B09_Recover
- **Orchestrateur** : B10_Idle, B10_Alert, B10_Hover, B10_Flight_Fast, B10_Turn_Left, B10_Turn_Right, B10_Crown_Sweep, B10_Reactor_Wave, B10_Guard, B10_Hit_Reaction, B10_Stagger, B10_Renaissance_Phase, B10_Defeat, B10_Recover

## Installation

Copier les dix fichiers du dossier glb/ dans assets/glb/bosses/ du projet Godot. Instancier les scènes importées et utiliser leur AnimationPlayer. Les aperçus sont des rendus des modèles livrés.

## Vérifications et limites

Godot 4.8 stable : 10 modèles importés, 140 clips testés avec changement de poses, 260 articulations, aucun échec. Les effets de combat, collisions, dégâts, IA, intégration aux chapitres, LOD et performances Android restent à réaliser et tester. Les modèles ne constituent pas encore des combats jouables.

## Reproduction et recette

Blender 4.3.2 : `WAGORA_BOSS_OUTPUT=./exports/bosses blender -b --python tools/build_bosses.py -- 1 2 3 4 5 6 7 8 9 10`. Le script utilise `tools/build_characters.py`. Pour la recette, copier les dix GLB du dossier `assets/glb/bosses` dans `qa/glb_bosses/`, puis `godot --headless --path qa/glb_bosses --editor --import --quit` et `godot --headless --path qa/glb_bosses --script res://test.gd`. Le fichier RESULTS.txt conserve les résultats. Les textures extraites automatiquement à l'import ne sont pas à versionner dans ce projet de recette.
