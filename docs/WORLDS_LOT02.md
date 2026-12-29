# Lot 02 — 29 décembre 2026

# WAGORA — Lot 02 : kit des dix mondes
50 GLB originaux stylisés : 30 modules de voie (10 × droit, courbe, rampe), 10 gares animées, 10 panoramas animés. 20 clips d'ambiance ; 332 084 triangles et 29 071 176 octets cumulés. Aucun doublon binaire. Les décors sont des bases de production modulaires, pas des chapitres terminés ni des rendus photoréalistes.
## Démonstration Godot 4.8
Dans le paquet autonome, ouvrir project.godot puis exécuter. Flèches ou boutons pour passer au prochain chapitre ; espace / Effet pour déclencher un effet fictionnel adapté ; bouton Effets réduits. Le ciel et le brouillard sont dynamiques via l'environnement ; animations, particules, rayons et anneaux sont des prototypes visuels. Test headless : 50/50 imports, 20/20 clips, 10 démonstrations et déclenchements. Aucun test visuel ou performance Android. Pas de dégâts, de destruction persistante ou d'audio à ce stade.
## Rails
Écartement commun 1,10 m (proposé à ajuster aux roues du Sillage), rail +Z en coordonnées Godot, unités mètres. Droit 8 m, courbe 45° rayon 9,5 m, rampe +1,25 m sur 8 m. Le registre renseigne les coordonnées des jonctions et des points de courbe. RailStart/RailEnd présents dans les GLB. Les 10 silhouettes varient, mais la compatibilité des connexions reste à valider avec le Sillage. Collisions de démonstration limitées aux voies droites et quai. Les courbes et rampes sont des modèles indépendants à installer dans le réseau. Ne pas utiliser les GLB panoramas comme niveau complet.
## À faire
Adapter le wagon, collision de chaque module et terrain, itinéraires et aiguillages, scénariser les scènes et explosions, audio original, textures détaillées, végétation réactive, éclairage final, streaming, LOD, collision réactive et tests Android.
## Reproduction
`python source/build_worlds.py` (numpy); `godot --headless --path . --editor --import --quit`, puis `godot --headless --path . --script qa/test.gd`.
Rendus Blender Workbench des GLB exportés : source/render_worlds.py, dossier previews_final.


| Chapitre | Gare | Voies | Panorama | Effets |
|---|---|---|---|---|
| 01 Le Premier Sillage | Gare de Verrebois | Acier laiton et traverses en chêne | Vallée verte, cascades et rochers | Poussière, feuilles et effondrement de rochers |
| 02 La Forêt des Géants | Gare des Racines | Passerelle tressée sur racines | Arbres géants, champignons et canopée | Pollen, feuilles, éclats de souche |
| 03 Les Mines aux Échos | Gare du Filon | Voie minière rivetée et cristal | Grottes violet indigo, filons, stalactites | Cristaux qui vibrent et éboulement |
| 04 La Mer de Cendres | Gare de Braise | Rail blindé ignifuge sur basalte | Volcans, coulées de lave et arches basaltiques | Cendres, geysers de braise et explosions volcaniques |
| 05 Les Îles de Verre | Gare des Marées | Viaduc flottant nacré | Lagunes turquoise et îlots de verre | Écume, vagues, geysers et rupture de barrage |
| 06 Les Montagnes du Souffle | Gare du Col | Crémaillère givrée sur pont renforcé | Pics enneigés, falaises bleutées | Neige, rafales et avalanches |
| 07 La Cité Suspendue | Gare des Vents | Monorail double à lévitation | Îles aériennes, tours et nacelles | Nuages, pales, décharges électriques |
| 08 La Fabrique du Silence | Gare de Forge | Voie industrielle en poutres treillis | Usines, conduites, turbines et cheminées | Vapeur, étincelles, rupture de machines |
| 09 La Route Perdue | Gare des Brumes | Rails anciens sur arches de pierre | Ruines, obélisques, ponts et brume | Brume, fissures et écroulements |
| 10 Au-delà de l’horizon | Gare du Noyau | Rail de résonance à anneaux | Noyau fracturé, portail orbital et Terre stylisée | Arcs d’énergie, onde de rupture du dispositif |

## Registre
`qa/worlds/Registre-WAGORA-Lot02.json` : chaque GLB, SHA-256, taille, nombre triangles, animations et connexions des rails.