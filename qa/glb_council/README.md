# Recette des cinq membres du Conseil

## Reproduction et recette

Blender 4.3.2 : extraire les cinq PNG d'origine de l'archive `WAGORA-Conseil-de-la-Destruction.zip` dans `reference/council/`, ou régler `WAGORA_COUNCIL_REFS` sur leur dossier. `WAGORA_COUNCIL_OUTPUT=./exports/council blender -b --python tools/build_council.py -- 1 2 3 4 5`. Le script utilise `tools/build_characters.py`. Pour la recette, copier les cinq GLB du dossier `assets/glb/council` dans `qa/glb_council/`, puis `godot --headless --path qa/glb_council --editor --import --quit` et `godot --headless --path qa/glb_council --script res://test.gd`.
