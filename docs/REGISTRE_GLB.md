# Catalogue GLB prévisionnel — WAGORA
Au 29 décembre 2026 après le lot 03 : 110 GLB actifs originaux, 564 clips, cinq versions V1 historiques et deux variantes du Conseil non validées. Les autres ressources du catalogue prévisionnel restent à créer. Chaque modèle est original ; les chiffres de la cible sont des objectifs et non des fichiers existants. P0 jouabilité verticale, P1 campagne, P2 variations et enrichissement.

| Catégorie | Quantité cible | Exemples |
|---|---:|---|
| Personnages | 17 | Kovi, Mara, Maïa, Soran, Luma, Iven, Ravel, 5 archétypes PNJ, les cinq dirigeants humains |
| Wagon et systèmes | 18 | Sillage de base, modules fret/amphibie, bogies, roues, ressorts, attelage, frein, lampes, résonance, blindage, accessoires et variantes |
| Rails et structures | 24 | 4 droits, 4 courbes, 2 pentes, 3 aiguillages, rampes, voie brisée, rails suspendus, ponts droit/courbe, traverses, barrières, butoir, ascenseur, station et pont tournant |
| Créatures et automates | 28 | Nim, Luméoles, Cerf de Brume, poissons/raie, bouquetin, insectes, oiseaux, Veilleurs, Broyeur d'Écho, Four ambulant, Aiguilleur, Régulateur, Sentinelle, Orchestrateur, 7 autres espèces proposées et variantes |
| Environnement végétal | 20 | arbres, racines, herbes, buissons, lianes, fleurs, racines géantes, algues |
| Environnement minéral | 18 | rochers, cristaux, falaises modulaires, blocs neige, cendre, stalagmites, récifs |
| Bâtiments et décors | 32 | atelier, habitations, abri, mines, quais, serres, centrale, archives, tours, balises, mobilier et 8 éléments station orbitale |
| Accessoires interactifs | 16 | leviers, commandes, caisses, bornes, treuil, citernes, panneaux, outils, colis, portes |
| **Total cible** | **173** | estimatif, à ajuster aux tests de production |

## Structure et règles
assets/glb/characters, wagons, rails, creatures, bosses, council, vegetation, environment, buildings, props ; originaux de production et ressources optimisées séparés. ID stable `WGR_<catégorie>_<nom>_v001.glb`, échelle 1 unité = 1 mètre, orientation et pivots documentés, textures et droits identifiés. Rails : pivots et jonctions normalisés, extrémités compatibles, marquer sens de connexion, courbure et pente. Wagon : pivot châssis, essieux/roues séparés, socket d'attelage et d'assise, modules interchangeables ; ne pas fusionner toutes les pièces mobiles. Personnages : squelette retargetable, meshes propres, compression testée avec Godot et Android ; animations glTF validées après import.
Collisions simplifiées séparées (pas de collision triangulaire complexe partout), volumes rigides solides ; surface de patte/pied définie. Animations Kovi : respiration, gestes idle variés, marche, course, saut, atterrissage, montée/descente du wagon, outil, interaction, échelle, assise et réactions. Nim : flottement, respiration lumineuse, accélérer/ralentir, vol avant/arrière/côté, virage, inspecter, joie, inquiétude, avertir, éclairer, impulsion défensive, récupérer, entrer/sortir et se poser dans le wagon. Rig souple des trois antennes, ailerons, trois queues et du corps, visèmes, matériau émissif maîtrisé. Personnages et créatures ont des clips adaptés, sans duplication mécanique uniforme.
Métadonnées à renseigner : ID, nom, chapitre, statut (prévu/maquette/validé/intégré), auteur/provenance, licence, taille, nombre triangles, matériaux, animations, LOD, collision, chemin, compatibilité Android, date test. Ne pas marquer validé sans ouvrir le fichier et tester dans Godot. Ne pas utiliser d'assets ou de niveaux d'un jeu existant.
P0 : Kovi, Nim, Sillage, rails droits/courbes/pentes/jonctions, gare, pièces de pont et végétation de vallée, outils, 2 PNJ, module de frein. Livrer d'abord un trajet pilote de 8–12 min avant de multiplier les chapitres.


## Extension cinématiques et Conseil (v0.2)
Kovi : pangolin fantastique (50–55 cm), concept validé : écailles jade bordées de cuivre, ventre crème, petites oreilles, museau, yeux, queue articulée et pattes, pose assise et socket du wagon adaptés. Évaluer une roulade en boule et la protection naturelle. Nim : créature astrale lumineuse organique flottante validée, pas un robot ; corps violet/indigo, trois antennes lumineuses, deux ailerons, trois queues de lumière, rig et émission lumineuse. Luméoles : ancien concept de Nim à pétales conservé pour la faune. Les premiers GLB animés sont réalisés, leur fidélité visuelle et leur performance mobile restent à valider. Mara : Orvin plus âgée, silhouette propre. Cinq humains originaux : cinq visages distincts (Veyran, Dorian Vale, Sareth, Odran, Malken), poses assises, se lever, gestes de rage, expressions, visèmes, regards. 8 éléments de la station Élytron : extérieur, baie incurvée, salle circulaire, table du Conseil, siège, écran holographique fictif, consoles, porte/couloir modulaires ; Terre en arrière-plan par environnement 3D/texture originale. Les autres modèles de cette extension restent à produire.


## Production P0 — 26 décembre 2026
| Modèle | Fichier | Os | Clips | Triangles | Taille | État |
|---|---|---:|---:|---:|---:|---|
| Kovi | `assets/glb/characters/WAGORA-Kovi-animated.glb` | 24 | 16 | 119708 | 5 585 704 octets | import et lecture des clips Godot 4.8 testés |
| Nim | `assets/glb/creatures/WAGORA-Nim-animated.glb` | 12 | 16 | 47132 | 2 331 908 octets | import et lecture des clips Godot 4.8 testés |

Modèles procéduraux originaux créés avec Blender 4.3.2, par sculpture/maillage paramétrique, armature, skinning, matériaux et textures incorporés. Interprétation stylisée des concepts ; modèles non identiques au rendu IA. IA autonome, logique d'attaque, effets lumineux du jeu, collisions et adaptation Android à intégrer. LOD supplémentaire recommandé pour le mobile. Benchmarks Android et validation artistique encore à réaliser. Voir `docs/GLB_P0.md`.


## Sillage — P0
Le Sillage possède 23 os, dont 4 roues, 2 essieux, 4 ressorts, commandes, frein, phare et 6 sockets (Kovi, Nim, caméra, phare, attelages avant/arrière). Le GLB de 6 440 004 octets comporte 122 788 triangles et 15 clips. Test Godot 4.8 headless : import, lecture des 15 clips, poses finies, sockets et rotation de roue vérifiés. La physique, les collisions, le positionnement de Kovi/Nim dans le wagon, la synchronisation avec les rails, les LOD et la performance Android restent à réaliser. Le modèle est une interprétation stylisée du concept approuvé.

Fichier : `assets/glb/wagons/WAGORA-Sillage-animated.glb`.


## Production des dix boss — 26 décembre 2026
10 modèles GLB originaux, 140 animations et 260 articulations. Textures intégrées, deux sockets (Impact et Aura) par modèle. 656 622 triangles cumulés, 42 951 012 octets cumulés. Godot 4.8 : 10 imports, 140 clips avec changement de poses, aucun échec. Interprétations stylisées des illustrations. Les collisions, LOD, effets, IA de combat et tests Android restent à réaliser. Voir `docs/BOSS_GLB.md`, `assets/glb/bosses/manifest.json`, `tools/build_bosses.py`, `qa/glb_bosses/`.


## Production des cinq membres du Conseil — 26 décembre 2026
Cinq GLB Veyran, Dorian Vale, Sareth, Odran et Malken, 100 animations, 230 articulations et 50 cibles de déformation faciale. Godot 4.8 : cinq imports et 100 clips avec changement de poses, 50 cibles reconnues et pilotables. Visages texturés à partir des concepts originaux, corps et vêtements stylisés et simplifiés. Deux maillages par modèle, matériaux intégrés. Les animations assises et de colère sont livrées ; le doublage, la synchronisation phonétique, la mise en scène, les collisions, LOD et performances Android restent à réaliser. Voir `docs/CONSEIL_GLB.md`, `tools/build_council.py`, `qa/glb_council/`.


## Élytron et doyens V2 — 28 décembre 2026
Cinq versions V2 des mêmes doyens (V1 conservées en archive) et deux nouveaux modèles originaux : vaisseau Élytron (105652 triangles, 4 clips) et salle du Conseil (57144 triangles, 2 clips). 20 assets uniques au registre, 25 fichiers GLB avec les variantes V1. La recette Élytron charge les sept GLB, échantillonne les six mouvements du décor et les 100 clips des cinq doyens, contrôle 230 os, 50 morphs et cinq points orientés vers la table : 0 erreur. Voir docs/ELYTRON_GLB.md, assets/glb/council/manifest-v2.json, assets/glb/orbital/manifest.json et qa/glb_elytron/. Le jeu complet, la Terre en arrière-plan, les dialogues, le lipsync et les tests Android restent à réaliser.


## Lot 01 — 29 décembre 2026
10 objets récupérables (31 clips) et 10 ennemis ordinaires (80 clips), soit 20 nouveaux GLB et 111 clips. 61 100 triangles, 146 os et 4 658 324 octets au total. Recette d'import et de lecture des clips Godot réussie. Les collisions, récompenses, IA et intégration dans le jeu restent à réaliser. Voir `assets/glb/collectibles/manifest.json`, `assets/glb/enemies/manifest.json` et `qa/lot01/`.

## Synchronisation exhaustive CHK — 29 décembre 2026
47 fichiers GLB distincts vérifiés par empreinte Git : 40 actifs (404 clips), 5 anciennes versions V1 et 2 variantes de commandants non validées. 146 736 484 octets au total. Le fichier du Sillage présent deux fois dans CHK n'a qu'une entrée dans Git. Les deux variantes sont importées directement de CHK dans `assets/glb/council/alternatives/`, avec les noms d'origine et tailles contrôlées ; aucun test Godot de ces deux variantes ni remplacement des V2. Ne pas les inclure dans les modèles actifs avant validation.


## Lot 02 — 29 décembre 2026
50 GLB supplémentaires : 30 rails (10 × droit, courbe, rampe), dix gares et dix panoramas animés. 20 animations, 332 084 triangles et 29 071 176 octets. Total : 90 ressources actives, 424 clips actifs ; 97 GLB distincts avec cinq V1 et deux variantes commandants. Les rails ont un écartement proposé de 1,10 m et des jonctions documentées. Recette Godot 4.8 : 50/50 imports, 20/20 clips, 10 démonstrations et déclenchements d'effets sans erreur. Les décors sont des bases stylisées ; textures, collisions des courbes/rampes, destruction persistante, IA, audio, LOD et rendu Android final restent à réaliser. Voir `docs/WORLDS_LOT02.md`, `assets/glb/worlds/`, `qa/worlds/`.


## Lot 03 - Faune vivante (20 GLB, 140 clips)

| ID | Chapitre | Espèce | Habitat | Lumineuse | Chemin GLB |
|---|---:|---|---|---|---|
| F01A | 1 | Lumeole | air | Oui | `assets/glb/fauna/CH01-Premier-Sillage/WAGORA-F01A-Lumeole-animated.glb` |
| F01B | 1 | Sylvapin | ground | Non | `assets/glb/fauna/CH01-Premier-Sillage/WAGORA-F01B-Sylvapin-animated.glb` |
| F02A | 2 | Floreclat | ground | Oui | `assets/glb/fauna/CH02-Foret-des-Geants/WAGORA-F02A-Floreclat-animated.glb` |
| F02B | 2 | Branchecorne | ground | Non | `assets/glb/fauna/CH02-Foret-des-Geants/WAGORA-F02B-Branchecorne-animated.glb` |
| F03A | 3 | Prismelle | air | Oui | `assets/glb/fauna/CH03-Mines-aux-Echos/WAGORA-F03A-Prismelle-animated.glb` |
| F03B | 3 | Rochelin | ground | Non | `assets/glb/fauna/CH03-Mines-aux-Echos/WAGORA-F03B-Rochelin-animated.glb` |
| F04A | 4 | Braisevoile | air | Oui | `assets/glb/fauna/CH04-Mer-de-Cendres/WAGORA-F04A-Braisevoile-animated.glb` |
| F04B | 4 | Basaltrille | ground | Non | `assets/glb/fauna/CH04-Mer-de-Cendres/WAGORA-F04B-Basaltrille-animated.glb` |
| F05A | 5 | Aqualune | air | Oui | `assets/glb/fauna/CH05-Iles-de-Verre/WAGORA-F05A-Aqualune-animated.glb` |
| F05B | 5 | Nacrilon | ground | Non | `assets/glb/fauna/CH05-Iles-de-Verre/WAGORA-F05B-Nacrilon-animated.glb` |
| F06A | 6 | Givrelle | air | Oui | `assets/glb/fauna/CH06-Montagnes-du-Souffle/WAGORA-F06A-Givrelle-animated.glb` |
| F06B | 6 | Cornigivre | ground | Non | `assets/glb/fauna/CH06-Montagnes-du-Souffle/WAGORA-F06B-Cornigivre-animated.glb` |
| F07A | 7 | Celestelle | air | Oui | `assets/glb/fauna/CH07-Cite-Suspendue/WAGORA-F07A-Celestelle-animated.glb` |
| F07B | 7 | Aeroroc | air | Non | `assets/glb/fauna/CH07-Cite-Suspendue/WAGORA-F07B-Aeroroc-animated.glb` |
| F08A | 8 | Luciforge | ground | Oui | `assets/glb/fauna/CH08-Fabrique-du-Silence/WAGORA-F08A-Luciforge-animated.glb` |
| F08B | 8 | Ferrimule | ground | Non | `assets/glb/fauna/CH08-Fabrique-du-Silence/WAGORA-F08B-Ferrimule-animated.glb` |
| F09A | 9 | Ombrelin | air | Oui | `assets/glb/fauna/CH09-Route-Perdue/WAGORA-F09A-Ombrelin-animated.glb` |
| F09B | 9 | Ruinoc | ground | Non | `assets/glb/fauna/CH09-Route-Perdue/WAGORA-F09B-Ruinoc-animated.glb` |
| F10A | 10 | Nacrelide | air | Oui | `assets/glb/fauna/CH10-Au-dela-Horizon/WAGORA-F10A-Nacrelide-animated.glb` |
| F10B | 10 | Orbivelle | air | Non | `assets/glb/fauna/CH10-Au-dela-Horizon/WAGORA-F10B-Orbivelle-animated.glb` |

Total : 117 GLB uniques en comptant les 7 historiques/variantes. 110 actifs, 564 clips. Les 173 ressources prévisionnelles sont une cible flexible, soit environ 63 encore à produire.
