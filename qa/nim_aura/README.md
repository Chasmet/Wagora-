# WAGORA — Nim, aura astrale animée
Module Godot 4.8 original pour WAGORA, 26 décembre 2026.

## Démonstration
1. Extraire cette archive, ouvrir project.godot avec Godot 4.8.
2. Appuyer sur F6/F5 (scène principale : demo/NimAuraDemo.tscn).
3. Choisir Repos, Exploration, Impulsion, Défense, Normal. Le modèle original de Nim et ses 16 clips sont inclus.

## Intégration dans WAGORA
Conserver les chemins à partir de la racine du projet Godot :
- assets/glb/creatures/WAGORA-Nim-animated.glb (déjà produit ; ne pas écraser une version plus récente).
- assets/effects/nim/ (scènes, scripts et shaders).

Instancier assets/effects/nim/NimLuminous.tscn plutôt que directement le GLB. Le wrapper monte NimAura.tscn sur un BoneAttachment3D de l'os body et associe les animations existantes aux états d'aura. Exemple : `$Nim.play_action(&"Nim_Light_Pulse")`. Accessible aussi via `$Nim.aura.set_mode(&"guide")` et `$Nim.aura.trigger_pulse(0.7)`.
Pour les cinématiques ou une autre scène déjà construite : instancier uniquement NimAura.tscn sous un BoneAttachment3D du corps, et appeler les méthodes set_mode/trigger_pulse.

## Caractéristiques
- Halo additif violet-or, shaders sans texture externe et sans dépendance au bloom.
- Lumière OmniLight3D qui éclaire réellement les matériaux non-unshaded proches. Portée nominale proposée : 1,15 m au repos à 3,35 m en défense.
- Une MultiMesh de 8 (basse), 20 (moyenne, défaut) ou 32 (haute) étoiles, animées en orbite à 30 Hz.
- Variations lentes du halo et de la lumière ; impulsion progressive de 1,10 s.
- États normal, exploration, vol, alerte, défense, repos ; transitions fluides.
- Option de réduction des mouvements et possibilité de désactiver la lumière réelle ; ombres désactivées par défaut pour économiser les performances mobiles.
- Les effets sont purement visuels. L'IA, dégâts, collisions, déclenchement précis gameplay et intégration dans les niveaux ne sont pas inclus.

## Recette
```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 --script res://demo/test.gd
```
Résultat local Godot 4.8 stable : PASS. Vérification du montage sur squelette, positions CPU envoyées au MultiMesh, énergie de la lumière, gestion des états d'animation, impulsion, réduction des mouvements, niveaux de qualité et indépendance de deux instances. Le renderer headless ne rend pas les pixels : rendu des shaders, cohérence visuelle et performances sur Android à valider sur appareil. Aucun APK créé. Les valeurs d'intensité et de portée sont des choix initiaux de design à affiner selon les niveaux.

## Depuis le dépôt
Depuis la racine du dépôt, copier `qa/nim_aura/` dans un dossier de test temporaire ; y recréer `assets/effects/nim/` et `assets/glb/creatures/`, puis copier les fichiers d'aura et le GLB original aux mêmes chemins. Ouvrir le project.godot de ce dossier. Ne pas ajouter les caches d'import au dépôt.
