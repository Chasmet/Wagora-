# Recette des dix boss

## Reproduction et recette

Blender 4.3.2 : `WAGORA_BOSS_OUTPUT=./exports/bosses blender -b --python tools/build_bosses.py -- 1 2 3 4 5 6 7 8 9 10`. Le script utilise `tools/build_characters.py`. Pour la recette, copier les dix GLB du dossier `assets/glb/bosses` dans `qa/glb_bosses/`, puis `godot --headless --path qa/glb_bosses --editor --import --quit` et `godot --headless --path qa/glb_bosses --script res://test.gd`. Le fichier RESULTS.txt conserve les résultats. Les textures extraites automatiquement à l'import ne sont pas à versionner dans ce projet de recette.
