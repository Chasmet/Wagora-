# Démonstrateur des dix mondes WAGORA
Ce projet Godot de recette est indépendant du futur jeu principal. Pour éviter les doublons binaires, les GLB ne sont versionnés que dans assets/glb/worlds/ à la racine du dépôt.
Avant d'ouvrir la démo, depuis la racine du dépôt, copier localement ce dossier dans qa/worlds/assets/ (ignoré par Git) :
```sh
cp -R assets/glb/worlds qa/worlds/assets
godot --headless --path qa/worlds --editor --import --quit
godot --headless --path qa/worlds --script qa/test.gd
```
Ouvrir qa/worlds/project.godot pour la visualisation. Boutons et flèches changement chapitre ; espace déclenche effet. Les GLB de courbe et rampe ne sont pas instanciés dans la vue à six rails droits ; ils sont importés/testés séparément. Pas de gameplay, APK ou performance Android vérifiée.
