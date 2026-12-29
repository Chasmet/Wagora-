extends RefCounted
const TITLES = ["Le Premier Sillage","La Forêt des Géants","Les Mines aux Échos","La Mer de Cendres","Les Îles de Verre","Les Montagnes du Souffle","La Cité Suspendue","La Fabrique du Silence","La Route Perdue","Au-delà de l'horizon"]
const FOLDERS = ["CH01-Premier-Sillage","CH02-Foret-des-Geants","CH03-Mines-aux-Echos","CH04-Mer-de-Cendres","CH05-Iles-de-Verre","CH06-Montagnes-du-Souffle","CH07-Cite-Suspendue","CH08-Fabrique-du-Silence","CH09-Route-Perdue","CH10-Au-dela-Horizon"]
const STATIONS = ["Verrebois","Soran","Quartz","Braise","Opale","Givrelac","Azur","Forge","Nacre","Horizon"]
const BOSSES = ["Gardien-des-Traverses","Cerf-de-Brume","Broyeur-Echo","Four-Ambulant","Leviathan-des-Marees","Veilleur-du-Sommet","Aiguilleur-Azur","Regulateur-Noir","Sentinelle-des-Brumes","Orchestrateur"]
const ENEMIES = ["Ronceur-Verrebois","Griffe-Mousse","Scarabee-Quartz","Cendrik-Braise","Poisson-Opale","Givreloup","Aerionne-Sentinelle","Veilleur-Forge","Ombre-Nacree","Eclat-Renaissance"]
const GROUND = [Color("#486642"),Color("#214d40"),Color("#59455f"),Color("#5e3d31"),Color("#4193a0"),Color("#abbabc"),Color("#678c9e"),Color("#555968"),Color("#514b72"),Color("#384965")]
const SKIES = [Color("#a3c8cc"),Color("#6b9b8c"),Color("#625f95"),Color("#bc735a"),Color("#79d3d5"),Color("#a4bed1"),Color("#99bad9"),Color("#637885"),Color("#78709f"),Color("#4b6085")]
const LIGHT = [Color("#ffdda4"),Color("#c4edd2"),Color("#d1b3ff"),Color("#ff9a61"),Color("#d9ffee"),Color("#eaf5fe"),Color("#ffe3c3"),Color("#bfd2ef"),Color("#dec2ff"),Color("#b7dcff")]
const FLORA = [Color("#486f35"),Color("#235b3f"),Color("#946bbc"),Color("#b06642"),Color("#62d9c2"),Color("#eef7f7"),Color("#688eac"),Color("#696b79"),Color("#997db9"),Color("#60b9d1")]
const GOALS = ["Réparer les relais de Verrebois et ouvrir la voie.", "Secourir les habitants de Soran et apaiser le Cerf de Brume.", "Retrouver la fréquence des mines.", "Refroidir les conduites du Four ambulant.", "Stabiliser les marées de verre.", "Rétablir les passages du sommet.", "Rallumer les aiguillages de la cité.", "Libérer les machines du Régulateur.", "Révéler la route effacée.", "Arrêter définitivement le Projet Renaissance."]
const DURATIONS = [55,60,60,65,65,70,70,75,75,85]
static func world_path(ch:int, item:String) -> String:
 return "res://assets/glb/worlds/%s/WAGORA-CH%02d-%s.glb" % [FOLDERS[ch], ch+1, item]
static func boss_path(ch:int) -> String:
 return "res://assets/glb/bosses/WAGORA-Boss-%02d-%s-animated.glb" % [ch+1,BOSSES[ch]]
static func enemy_path(ch:int) -> String:
 return "res://assets/glb/enemies/WAGORA-Ennemi-%02d-%s-animated.glb" % [ch+1,ENEMIES[ch]]

