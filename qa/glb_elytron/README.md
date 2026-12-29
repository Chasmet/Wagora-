# Recette et aperçu Élytron
Godot 4.8. Depuis la racine du dépôt, copier les deux GLB de assets/glb/orbital/ et les cinq fichiers *-V2-Visage-animated.glb de assets/glb/council/ dans qa/glb_elytron/models/ (créer le dossier si nécessaire).
```sh
mkdir -p qa/glb_elytron/models
cp assets/glb/orbital/*.glb qa/glb_elytron/models/
cp assets/glb/council/*-V2-Visage-animated.glb qa/glb_elytron/models/
godot --headless --path qa/glb_elytron --editor --import
godot --headless --path qa/glb_elytron --script test.gd
godot --path qa/glb_elytron
```
Le bouton « Changer de plan » (ou Entrée) alterne entre le vaisseau et la salle. Les acteurs importés sont positionnés sur les repères debout et tournés vers la table. L’aperçu joue l'anneau, l'hologramme et la respiration des doyens ; les autres clips sont disponibles pour la future cinématique. Ce projet de recette n'est pas le jeu jouable. Pas de doublage, Terre, séquence finale montée ni benchmark Android à ce stade. Le test vérifie les mouvements de six animations de décor, les cinq squelettes et leurs 100 clips/50 morphs, ainsi que l'orientation des cinq points de placement.
