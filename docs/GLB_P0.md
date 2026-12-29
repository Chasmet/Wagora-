# WAGORA — GLB P0
26 décembre 2026. Production locale Blender 4.3.2, import et lecture des clips sous Godot 4.8 stable. Aucun Modéliseur du téléphone utilisé.

| Modèle | Octets | Squelette | Animations | Triangles | SHA-256 |
|---|---:|---:|---:|---:|---|
| Kovi | 5585704 | 24 os | 16 | 119708 | d08499ed4323ffef5b05caa76897175204d8235cb28bc5234c7a5d46cd7ce848 |
| Nim | 2331908 | 12 os | 16 | 47132 | f66dfbbc9755a1246679354979852918374b5df26de0e060edb760bd3e21bc33 |

Kovi (env. 55 cm) : Idle_Breathe, Idle_Look_Around, Walk, Run, Jump, Land, Sit_Wagon, Drive_Wagon, Enter_Wagon, Exit_Wagon, Interact, Roll_Defense, Tool_Strike, Hit_Reaction, Celebrate, Climb_Ladder.

Nim : Idle_Hover, Curious, Fly_Forward, Fly_Fast, Fly_Left, Fly_Right, Fly_Backward, Enter_Wagon, Exit_Wagon, Inspect, Warn, Light_Pulse, Defensive_Attack, Recoil, Rest, Happy.

Le test de recette headless instancie les scènes importées, vérifie un Skeleton3D, un AnimationPlayer, 16 animations par modèle et lit chaque clip à 37% de sa durée, contrôle des poses finies. Il ne valide pas les performances sur un téléphone, ni toutes les poses visuelles, ni l'IA et la physique. Les animations sont originales, esquissées par keyframes sur armature ; intégration dans une AnimationTree, boucles, root motion/placement du wagon, dégâts et effets visuels en code restent à réaliser. Les clips d'entrée/sortie sont des animations libres à synchroniser avec les sockets physiques du futur wagon. Ces modèles sont une interprétation 3D stylisée des concepts, non une reconstruction exacte. Ajouter LOD et adapter les budgets aux mesures Android. Les textures PBR et la lumière de Nim sont incorporées (bloom du moteur à régler).

Source `tools/build_characters.py`, reproductible avec Blender 4.3.2 et NumPy intégré. Exécuter `WAGORA_OUTPUT_DIR=./exports blender -b --python tools/build_characters.py -- Kovi Nim`. Pour la recette, copier les deux GLB dans `qa/glb/` (avec project.godot et test.gd), puis `godot --headless --path qa/glb --editor --import --quit` et `godot --headless --path qa/glb --script res://test.gd`.

## Sillage — 26 décembre 2026

Le Sillage possède 23 os, dont 4 roues, 2 essieux, 4 ressorts, commandes, frein, phare et 6 sockets (Kovi, Nim, caméra, phare, attelages avant/arrière). Le GLB de 6 440 004 octets comporte 122 788 triangles et 15 clips. Test Godot 4.8 headless : import, lecture des 15 clips, poses finies, sockets et rotation de roue vérifiés. La physique, les collisions, le positionnement de Kovi/Nim dans le wagon, la synchronisation avec les rails, les LOD et la performance Android restent à réaliser. Le modèle est une interprétation stylisée du concept approuvé.

SHA-256 : `7cb75821c4df45399ae5b386161d3249a0ac914e65d6d14dde72ef7f18e05e39`.

Clips : Sillage_Idle, Sillage_Roll_Slow, Sillage_Roll_Cruise, Sillage_Roll_Fast, Sillage_Accelerate, Sillage_Brake, Sillage_Suspension_Bump, Sillage_Lean_Left, Sillage_Lean_Right, Sillage_Jump, Sillage_Land, Sillage_Control_Left, Sillage_Control_Right, Sillage_Handbrake, Sillage_Lamp_Adjust.

Reproduction : `WAGORA_OUTPUT_DIR=./exports blender -b --python tools/build_sillage.py`. Recette : copier le GLB dans `qa/glb_sillage/`, puis importer et exécuter `test.gd` comme ci-dessus. Les rails de l'aperçu studio ne font pas partie du GLB.


## Aura astrale — module natif, sans changement du GLB
Module Godot natif d'aura astrale livré dans `assets/effects/nim/` : halo additif violet-or, 8/20/32 particules en orbite via MultiMesh, OmniLight3D à intensité et portée animées, respiration lente et onde d'impulsion. `NimLuminous.tscn` instancie le GLB original, attache l'aura à l'os body et associe les clips aux six états : normal, guide, vol, alerte, défense et repos. Ombres désactivées par défaut, réduction des mouvements et lumière réelle désactivable. Test headless Godot 4.8 réussi (squelette, positions CPU envoyées au MultiMesh, énergie/portée, états, impulsions, qualité et indépendance des instances). Le rendu réel des pixels, les performances Android et l'intégration IA/physique/combats/niveaux restent à vérifier. Valeurs proposées : portée 1,15 à 3,35 m, impulsion 1,10 s. Démonstration isolée et procédure dans `qa/nim_aura/`.
