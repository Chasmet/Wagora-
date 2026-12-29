# WAGORA — Identité et interface V1
29/12/2026 • Préproduction • Sync 30 Numérique

## Livraison
- Logo transparent PNG, titre officiel et emblème rails/horizon. Illustration d'accueil avec Kovi, Nim et le Sillage ; illustration de référence de conduite dans Verrebois.
- Trois maquettes PNG 1080 × 1920 : accueil, conduite, réglages. Elles sont des compositions d'illustrations, pas des captures du moteur.
- Prototype HTML : ouvrir assets/ui/interface.html avec le dossier assets adjacent. Il simule boutons et préférences, sans moteur 3D ni sauvegardes réelles. Syntaxe JS contrôlée par Node ; tests interactifs navigateur et tests Android non effectués (binaire Chromium indisponible dans cet environnement).
- Maquettes composées à partir des illustrations originales et commandes vectorielles.

## Accueil
Continuer (actif seulement si une sauvegarde valide existe, exemple dans la maquette), Nouvelle partie (10 emplacements avec confirmation avant écrasement), Sauvegardes, Réglages. À la version finale, fond 3D Godot animé et boucle discrète ; logo au premier plan. Pas d'animation obligatoire avant l'accès aux menus.

## Jeu portrait
Référence 540 × 960 : 592 px pour la vue 3D (61,7 %), 368 px pour les commandes (38,3 %). Le rapport est un ajustement du principe 65/35 pour rendre les boutons confortables. Adapter aux écrans longs et marges sûres ; aucun HUD au-dessus de la vue hors sous-titres ou états indispensables. Caméra TPS dynamique derrière Sillage, amortie, anticipation des courbes et option rapprochée. Les commandes : jauge Sillage, énergie Nim, vitesse, objectif/distance, carte, sac, pause, aiguillage gauche/droite, accélérer/freiner (maintien simultané géré), franchir, résonance, agir, à pied. À pied : joystick multidirectionnel, sauter/esquiver, interaction et capacité, retour au wagon si proche. Nim autonome : ne pas confondre commande de résonance et pilotage direct. Sur Android, cible au moins 48 dp pour les actions principales ; test multitouch en situation.

## Godot — ambition visuelle
Référence artistique : vallée luxuriante de Verrebois, rails lisibles, pierres moussues, eau et cascades, soleil rasant, volumes de brume, matériaux PBR, relief et micro-détails. Ne pas remplacer le rendu 3D par les PNG. Une scène 3D réelle doit approcher les références avec ses propres modèles, textures, lumière, animation et effets.
- Construire le chapitre pilote dans le moteur effectivement retenu après tests ; utiliser les fonctions compatibles de Godot 4.x. Comparer Mobile et Forward+ sur appareils Vulkan compatibles sans promettre des fonctions desktop sur tous les téléphones. Le mode Ultra active le meilleur rendu stable disponible sur l'appareil.
- PBR : albedo, roughness, metallic, normales, AO ; atlas, mipmaps, compression adaptée. Terrain multi-matériaux ; décor dense mais hiérarchisé ; LOD, frustum/occlusion culling, MultiMesh pour herbes et petits objets.
- Lumière directionnelle solaire dynamique, ciel et environnement, ombres haute résolution, éclairage indirect précalculé lorsque pertinent, effets d'émission Nim et lampe du wagon, réflexions/probes si disponibles, bloom et tonemapping compatibles. Ombres locales budgétées, anti-crénelage adapté.
- Eau avec shader, réflexion/reflets selon renderer, cascade particulaire ; vent sur végétation, météo, brumes, nuages, lumière horaire, atmosphère ; effets de secours optimisés. Dans chaque chapitre, FX du danger distinct : étincelles, effondrements, fumées, flashs, explosions scénarisées, débris et réactivité sonore. Le mode effets réduits limite flashes/secousses.
- 4 niveaux : Ultra, Élevée, Équilibrée, Performance. Résolution adaptative, densité végétation et particules, distance d'affichage, ombres et post-traitement pilotés par budget mesuré. Choix 30/60 FPS ; 60 cible pour matériel compatible, 30 stables pour milieu de gamme. Régler à l'appareil au premier lancement et laisser l'utilisateur choisir. Pas de garantie de FPS ni de rendu identique à l'illustration avant les tests.
- Réglages : musique, effets, langue, caméra, vibrations, assistance à la conduite, options visuelles ; persistance locale. Prévoir dialogue et audio des cinématiques passables, pause, options accessibilité.

## Critères de sortie du prototype Godot
1. Intégrer scènes Control + SubViewport/Container ou équivalent et vérifier aucun recouvrement, toutes commandes accessibles, safe areas, différents ratios.
2. Trajet Verrebois 8–12 min avec un embranchement, variation vitesse et montée, rails continus, collision, station, ennemis, interaction et Nim autonome.
3. Vérifier les 424 clips actifs à l'intégration selon les besoins et charger seulement les ressources utiles ; aucune duplication des GLB.
4. Captures réelles Godot comparées aux illustrations (texture, éclairage, silhouette, eau, décor animé). Contrôle profil performance sur Android ARM64, 30/60 FPS, frame time, mémoire, température, absence de freeze, batterie, démarrage et reprise.
5. Intégrer UI, sauvegardes atomiques 10 slots, navigation, réglages persistants, pause, cinématiques. APK seulement après tests ; protocole signature conservé et mises à jour automatiques à intégrer, clé privée jamais dans Git.

## Stockage
GitHub : assets/ui/assets/ (3 PNG), assets/ui/previews/ (3 PNG), assets/ui/interface.html, docs/UI_V1.md.
CHK : Documents / jeux vidéo / WAGORA — Au-delà de l'horizon / interface et logo (6 PNG isolés) et signature et documents (PDF maître V1.3).
