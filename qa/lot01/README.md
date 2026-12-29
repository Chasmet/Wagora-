# Recette Godot 4.8 - lot 01
Copier les 20 GLB des dossiers assets/glb/collectibles et assets/glb/enemies dans qa/lot01/models (ce dossier est ignoré). Depuis la racine du dépôt :
`godot --headless --path qa/lot01 --editor --import --quit`
puis
`godot --headless --path qa/lot01 --script res://test.gd`.
RESULTS.txt : 20 imports, 111 clips et zéro erreur de pose au 29/12/2026. Ce n'est pas un test Android ni une validation des contrôleurs de jeu.
