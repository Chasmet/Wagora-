extends RefCounted

# Chapter order follows Chapters.TITLES. The last sector is the encounter.
const TOKENS = [
 "relais", "chariots", "antennes", "vannes", "balises",
 "ponts", "aiguillages", "automates", "phares", "stations"
]

const NAMES = [
 [
  "L’atelier de Maïa", "Les prés de Verrebois", "Le moulin à l’envers",
  "Le tunnel qui chante", "Le dépôt de craie", "Le ravin défait",
  "Les quais de Veillebrume", "Le Gardien des Traverses"
 ],
 [
  "Les rails sous l’eau", "Le sentier des loutres", "Le géant creux",
  "Le nid des Luméoles", "Le pont des lianes", "Le convoi des herbes",
  "La clairière de Soran", "Le Cerf de Brume"
 ],
 [
  "Le treuil inversé", "La spirale des lampes", "Les trois voix",
  "La galerie des miroirs", "Les veines de quartz", "Les fours endormis",
  "La chambre des ondes", "Le Broyeur d’Écho"
 ],
 [
  "La plage sans mer", "Les dunes de suie", "Le souffle des geysers",
  "Le viaduc écarlate", "La centrale de Braise", "Le lac des citernes",
  "La dernière goutte", "Le Four ambulant"
 ],
 [
  "Les quais d’Opale", "La poste sur pilotis", "Le rail flottant",
  "Le tunnel de verre", "Le jardin des raies", "La flotte perdue",
  "La station des vents", "Le Léviathan des Marées"
 ],
 [
  "La ligne blanche", "Les toits de Givrelac", "L’abri du col",
  "Les dents du vent", "La corniche de givre", "Le cri de la neige",
  "Le pont en morceaux", "Le Veilleur du Sommet"
 ],
 [
  "L’ascenseur des nuages", "Les terrasses d’Azur", "Les serres de Luma",
  "La gare sans voyageurs", "Les cartes menteuses", "Les anneaux d’orage",
  "La tour aux trois voies", "L’Aiguilleur d’Azur"
 ],
 [
  "Les entrailles de Forge", "Le tapis des wagons", "Les archives scellées",
  "La salle des cinq sceaux", "Le dédale des signaux", "Le chariot des preuves",
  "Le verrou de Ravel", "Le Régulateur Noir"
 ],
 [
  "La brèche des cartes", "Les îlots à la dérive", "La forêt de pierre",
  "Le camp des chercheurs", "La fenêtre de Nacre", "Le quai des retrouvailles",
  "Le grand convoi", "La Sentinelle des Brumes"
 ],
 [
  "Le dernier départ", "Les arches d’aurore", "Le cercle des gares",
  "Le carrefour des mondes", "Le chœur des vallées", "La voie de l’horizon",
  "Le Cœur d’Orientation", "L’Orchestrateur"
 ]
]

const LINES = [
 [
  "Kovi — Sous le siège du Sillage… la carte de ma sœur !",
  "Maïa — Mara a dessiné cette voie le soir de son départ.",
  "Kovi — Le moulin tourne à l’envers. Et sans un brin de vent.",
  "Kovi — Écoute, Nim. Deux coups, une pause, un coup…",
  "Kovi — C’est notre code secret ! Mara et moi, on faisait ça.",
  "Maïa — La voie s’arrête au ravin. Qui a enlevé le pont ?",
  "Kovi — Une machine arrache les rails devant la gare !",
  "Maïa — Le Gardien devait les réparer. Qui a changé ses ordres ?"
 ],
 [
  "Soran — Ici le pont des Brumes ! Mon convoi est sous l’eau !",
  "Kovi — Les loutres grimpent aux arbres. L’eau monte encore.",
  "Soran — On s’est réfugiés dans le tronc. Tu vois notre lampe ?",
  "Kovi — Nim, tes petites amies nous montrent un passage !",
  "Soran — Quelque chose fait trembler le pont à chaque pas.",
  "Kovi — Les chariots sont pleins de feuilles… et de faons !",
  "Soran — On les a sauvés de la crue. Leur père les cherche.",
  "Kovi — Doucement, grand cerf. On te ramène tes petits."
 ],
 [
  "Soran — Les arbres tremblaient déjà avant la crue. Ça vient d’ici.",
  "Kovi — Plus on descend, plus les antennes vibrent.",
  "Radio — … à toutes les gares… si quelqu’un… répondez…",
  "Kovi — Dans le miroir, je vois deux lampes qui bougent !",
  "Mineuse — On crie depuis hier. Personne ne nous entendait.",
  "Maïa — Les gares émettent toujours. Quelqu’un étouffe leurs voix.",
  "Kovi — Chaque fois que la radio grésille, ses pinces se ferment.",
  "Radio — Ici Braise ! Nos conduites vont lâcher ! Au secours !"
 ],
 [
  "Kovi — Des coquillages dans la cendre ? La mer venait jusqu’ici ?",
  "Ouvrière — Il nous reste un seul lac. Le Four boit toute l’eau.",
  "Kovi — Trois jets, puis une pause. On dirait une horloge.",
  "Maïa — C’est le rythme du signal qu’on a capté dans la mine !",
  "Ouvrière — Hier, les vannes se sont fermées toutes seules.",
  "Kovi — Les citernes sont chaudes. Même la dernière !",
  "Journal — Ordre reçu à minuit. Couper le refroidissement.",
  "Kovi — Le Four fonce sur le village ! Il faut le refroidir !"
 ],
 [
  "Iven — La mer a emporté nos wagons. Ils dérivent vers les récifs.",
  "Kovi — Une lettre de Mara ! L’encre a coulé, sauf un mot… Azur.",
  "Iven — Accroche-toi ! La prochaine vague va passer sur le rail.",
  "Kovi — Nim, cette ombre sous nous… elle a des hublots !",
  "Iven — Le Léviathan guidait les raies. Maintenant elles le fuient.",
  "Kovi — Je vois les wagons ! Il tourne en rond autour d’eux.",
  "Iven — Regarde l’heure de la première vague. Minuit pile.",
  "Kovi — Comme à Braise ! Qui commande le feu et la mer ensemble ?"
 ],
 [
  "Iven — D’ici, on voit le sommet. Pourquoi les ponts se replient ?",
  "Maïa — Si le col reste fermé, Givrelac passera l’hiver sans vivres.",
  "Kovi — Il y a un dessin de Nim sur ce vieux mur. Avec les gares !",
  "Kovi — Chaque fois que Nim s’allume, un pont se déplie au loin.",
  "Maïa — Avant le Silence, les gares se relayaient pour les tenir.",
  "Kovi — Avalanche ! Je vois un wagon coincé dans la neige !",
  "Kovi — Nim se souvient ! Il relie les gares une par une.",
  "Archive — Projet Renaissance. Fermer tous les ponts sur ordre."
 ],
 [
  "Luma — Bienvenue à Azur ! Dites, vous êtes montés par où ?",
  "Kovi — Par les ponts de Givrelac. Ils manquent sur ta carte ?",
  "Luma — Le village entier manque. Et pourtant on voit ses toits !",
  "Kovi — Ici, tous les départs sont annulés depuis douze ans.",
  "Luma — On a collé une fausse carte sur la vraie ! Signé… Ravel.",
  "Maïa — Ravel ? C’était lui, le chef des gares au Grand Silence.",
  "Luma — Trois convois arrivent. La tour les envoie sur la même voie !",
  "Kovi — L’Aiguilleur reçoit ses ordres de là-haut, au-delà du ciel !"
 ],
 [
  "Luma — Le signal venu du ciel aboutit sous cette fabrique.",
  "Kovi — Ces machines fabriquent les fausses cartes d’Azur !",
  "Archive — Jour du Grand Silence. Ravel a coupé toutes les gares.",
  "Kovi — Cinq signatures sous la sienne. Qui sont ces gens ?",
  "Archive — Renaissance. Provoquer l’effondrement du monde actuel.",
  "Kovi — Ils veulent bâtir leur monde à la place du nôtre !",
  "Maïa — Ravel a verrouillé la sortie. Il veut détruire les preuves.",
  "Ravel — Trop tard, Kovi. Même moi, je ne peux plus les arrêter."
 ],
 [
  "Kovi — Ici, la carte de Mara s’arrête. Et la brume commence.",
  "Kovi — Deux coups, une pause, un coup ! Ça vient de l’île !",
  "Luma — Cette fois, c’est en direct. Réponds-lui, Kovi !",
  "Mara — Deux coups, une pause… Petit frère ? C’est vraiment toi ?",
  "Kovi — C’est elle ! Nim, tu brilles si fort que je ne la vois plus !",
  "Mara — Viens là, petite boule d’écailles. Tu m’as tant manqué.",
  "Soran — On a reçu ton appel. Tous les wagons sont là !",
  "Mara — Derrière la Sentinelle, trois voies mènent au Cœur."
 ],
 [
  "Mara — Si le Cœur s’arrête, la terre se dérobe sous nos gares.",
  "Kovi — Les arches tombent derrière nous. On ne peut plus reculer.",
  "Iven — La mer répond ! Tous les quais d’Opale sont avec vous.",
  "Soran — Le Cerf a guidé le dernier convoi. La forêt est prête !",
  "Luma — J’entends chaque vallée. Même les voix des mineurs !",
  "Maïa — Nim peut donner le rythme. À toi de lancer le signal.",
  "Kovi — Deux coups, une pause, un coup. À toutes les gares…",
  "Mara — Elles répondent ! Kovi, ensemble, arrêtons l’Orchestrateur !"
 ]
]

const INTRO = [
 "Depuis douze ans, les gares se taisent. À bord du Sillage, répare les relais de Verrebois pour retrouver ta sœur Mara.",
 "Soran appelle de la forêt inondée. Libère les chariots de son convoi avant que la crue emporte le pont des Brumes.",
 "Une voix monte des galeries. Répare les antennes de la mine pour entendre enfin les appels des gares disparues.",
 "Les puits de Braise sont à sec. Vite, rouvre les vannes pour refroidir le Four ambulant avant que le lac s’évapore.",
 "Des wagons dérivent dans la baie d’Opale. Rallume les balises d’Iven pour guider les secours à travers les vagues.",
 "La route d’Azur passe par les neiges de Givrelac. Déploie les ponts pour ravitailler le village et franchir le col.",
 "Les wagons de la cité tournent en rond au-dessus du vide. Répare les aiguillages avec Luma pour les ramener à quai.",
 "Ravel cache ses archives dans la fabrique de Forge. Libère les automates qui gardent les preuves du projet Renaissance.",
 "Mara a laissé un signal près de Nacre. Rallume les phares pour révéler sa route dans la brume avant que le sol se déchire.",
 "Le Conseil lance l’effondrement. Relie les stations au Cœur avec Mara et Nim pour arrêter l’Orchestrateur et sauver la Terre."
]

const OUTRO = [
 "Les portes de Veillebrume s’ouvrent. La voix de Mara grésille dans le wagon. « Évite la voie principale. Suis les arbres. »",
 "Le Cerf retrouve ses faons. Sur le pont, Soran tend à Kovi une pierre de la mine. Une voix chuchote à l’intérieur.",
 "Les mineurs sont saufs. Quelqu’un brouillait les appels à l’aide du Broyeur. Le premier message clair vient de Braise.",
 "L’eau coule à nouveau. Dans le journal du Four, Kovi découvre un second ordre envoyé à la même heure aux îles de Verre.",
 "La baie se calme. Iven rejoint les secours. Le même signal frappe chaque région. Sa piste grimpe dans les montagnes.",
 "Les ponts tiennent grâce aux gares réunies. Nim reconnaît le symbole de Renaissance sur la carte qui mène à Azur.",
 "Les convois rentrent en gare. Luma suit le signal de Ravel jusqu’à une station en orbite. Leur planète, c’est la Terre !",
 "Ravel avoue. Cinq dirigeants humains en orbite lui ont ordonné de détruire ce monde pour régner sur le suivant.",
 "Mara ouvre la voie vers le Cœur. Le convoi s’élance juste à temps. Derrière le Sillage, la montagne se fend en deux.",
 "Kovi et Mara ont arrêté l’effondrement ! En orbite, les Cinq sont furieux. Veyran gronde. « Alors nous descendrons nous-mêmes. »"
]
