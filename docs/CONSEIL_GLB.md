# WAGORA — Conseil de la Destruction

5 personnages 3D originaux, Veyran, Dorian Vale, Sareth, Odran et Malken. Maillages et armatures créés dans Blender 4.3.2 sans Modéliseur du téléphone ; visages texturés à partir des illustrations originales, vêtements et volumes simplifiés et stylisés. Les modèles ne reproduisent pas exactement le réalisme des concepts.

## Catalogue

| GLB | Triangles | Os | Clips | Cibles visage | Taille |
|---|---:|---:|---:|---:|---:|
| WAGORA-Conseil-Dorian-Vale-animated.glb | 60,092 | 46 | 20 | 10 | 4.75 Mo |
| WAGORA-Conseil-Malken-animated.glb | 58,391 | 46 | 20 | 10 | 4.70 Mo |
| WAGORA-Conseil-Odran-animated.glb | 59,472 | 46 | 20 | 10 | 4.77 Mo |
| WAGORA-Conseil-Sareth-animated.glb | 56,672 | 46 | 20 | 10 | 4.49 Mo |
| WAGORA-Conseil-Veyran-animated.glb | 58,680 | 46 | 20 | 10 | 4.69 Mo |

## Animations (20 par personnage)

Idle_Breathe, Idle_Look_Around, Walk, Sit_Down, Seated_Idle, Stand_Up, Talk_Calm, Talk_Seated, Talk_Angry, Explain, Point_Accuse, Slam_Table, Rage, Shock, Disbelief, Listen, Turn_Left, Turn_Right, Look_Earth, Threaten

## Cibles de déformation du visage (10 par personnage)

viseme_A, viseme_E, viseme_O, viseme_U, viseme_M, Blink, Brow_Raise, Frown, Smile, Anger

Les cibles sont pilotables dans Godot par MeshInstance3D. Elles ne sont pas un système de synchronisation labiale audio automatique ; les voix, la synchronisation phonétique fine et la mise en scène restent à réaliser. Les animations de dialogue articulent la mâchoire et l’ensemble du corps ; les expressions faciales devront être pilotées dans les cinématiques. Les clips d’assise et de frappe sur table nécessitent des positions adaptées aux sièges du décor.

## Installation

Copier les fichiers glb/ dans assets/glb/council/. Instancier et piloter l’AnimationPlayer des scènes importées. Les 5 PNG d’aperçu sont des rendus des modèles livrés.

## Vérification

Godot 4.8 stable : import des cinq GLB, 100 clips avec variation de poses, 230 articulations, 50 cibles faciales pilotables, aucun échec. Deux maillages par modèle, matériaux incorporés. Pas de test de performances Android ni de validation visuelle exhaustive des animations.

## Reproduction et recette

Blender 4.3.2 : extraire les cinq PNG d'origine de l'archive `WAGORA-Conseil-de-la-Destruction.zip` dans `reference/council/`, ou régler `WAGORA_COUNCIL_REFS` sur leur dossier. `WAGORA_COUNCIL_OUTPUT=./exports/council blender -b --python tools/build_council.py -- 1 2 3 4 5`. Le script utilise `tools/build_characters.py`. Pour la recette, copier les cinq GLB du dossier `assets/glb/council` dans `qa/glb_council/`, puis `godot --headless --path qa/glb_council --editor --import --quit` et `godot --headless --path qa/glb_council --script res://test.gd`.
