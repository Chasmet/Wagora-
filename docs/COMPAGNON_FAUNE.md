# WAGORA — Nim et faune vivante
Version 0.4, 26 décembre 2026. Cahier de conception ; module visuel d'aura prototypé, IA et systèmes de jeu à implémenter.

## Comportement indépendant de Nim, validé
Nim astral est un partenaire autonome de la taille d'une paume, et non un équipement fixe. Il reste pertinent sans monopoliser les commandes.
| État | Déclencheur proposé | Résultat |
|---|---|---|
| Vol libre latéral | Trajet ordinaire | Flotte à gauche/droite, regarde le décor, change naturellement d'altitude. |
| Avant-garde | Passage dégagé, embranchement lisible | Devance le wagon brièvement et signale un point d'intérêt. Ne décide pas de la route. |
| Arrière-garde | Observation d'un élément, rythme calme | Reste en arrière brièvement, puis accélère doucement pour retrouver Kovi. |
| Inspection | Kovi ralentit, arrêt ou intérêt proche | Explore dans un rayon sûr, expressions et signaux, revient de lui-même. |
| Entrer dans le Sillage | Fatigue, météo, tunnel étroit ou choix autonome | Rejoint sa place sans traverser le châssis, se blottit dans le siège/rangement prévu. |
| Sortir du wagon | Retour au calme ou nouveau lieu | Reprend son vol indépendamment ; transition animée. |
| Avertissement | Danger perceptible | Lumière et geste distincts, signale pont interrompu, ennemi ou événement. |
| Défense occasionnelle | Ennemi hostile proche et Kovi menacé | Impulsion lumineuse courte, détourne ou étourdit un ennemi ; cooldown et limite. Aucun boss ni mission résolu automatiquement. |
| Repli/récupération | Trop éloigné, obstacle, danger, énergie basse | Évite les collisions, se replie vers le wagon, reprend son comportement. Pas de disparition visible, pas de blocage. |
| Exploration à pied | Kovi hors wagon | Suit à distance, explore, vole autour de Kovi, se pose volontairement puis revient. |
| Cinématique | Scène narrative active | Désactive temporairement IA et utilise animations déterministes ; restaure état ensuite. |

## Approche Godot proposée
Machine d'états et priorités (sécurité > repli > danger > défense ponctuelle > curiosité > repos), pondération d'actions et délais pour empêcher répétition et oscillations. Positions relatives au wagon selon vitesse, virages, visibilité et encombrement ; offsets progressivement interpolés, sweeps/raycast pour anticiper les obstacles, zone de navigation 3D locale. Suivre le wagon à distance bornée, points libres devant/dérrière/côtés et point d'accueil à bord. Ne pas traiter chaque frame comme une téléportation. Transition entrée/sortie avec animation, test du châssis et socket de repos. À pied, système de proximité au personnage. Optimisation : fréquence de décision réduite pour Nim et la faune lointaine ; pas de lumière dynamique sur toutes les espèces simultanément ; exposition et émission contrôlées. L'utilisateur garde le contrôle exclusif du wagon. Option "compagnon plus discret" possible à tester.
Animation Nim : flottement avec respiration lumineuse, virages, accélération, freinage, curiosité, joie, peur, colère, défense, retour, entrer/sortir, se poser, interagir, dialogues, traînées lumineuses. Prévoir variations aléatoires pondérées et transitions naturelles. Rig des trois antennes et queues, visèmes et regard.

## Faune vivante à développer
Le visuel végétal antérieur est conservé : Luméoles, corps aqua opalescent, cœur doré, quatre pétales et aigrette de feuilles. Espèces et noms suivants sont des propositions et leurs visuels restent à produire, sauf concept Luméole déjà créé. Une espèce peut être amie, neutre, craintive ou hostile selon situation ; éviter d'assigner arbitrairement la même IA à chaque individu.
| Espèce | Habitat | Comportement et relation |
|---|---|---|
| Luméoles | Forêts, clairières | Amies ou craintives : volent en petits groupes, se nourrissent de lueur fictive et guident parfois vers un endroit sûr. |
| Rochelins | Mines, montagnes | Neutres : petites créatures minérales, fouillent les pierres, se roulent en boule s'il y a danger. |
| Cendriks | Mer de Cendres | Hostiles si approchés : lézards de braise fictifs, s'abritent, défendent leur territoire puis retournent au repaire. |
| Aqualunes | Lagunes | Amies/neutres : animaux aquatiques lumineux, nagent en groupe, suivent brièvement le wagon amphibie. |
| Givrelles | Sommets enneigés | Craintives : petites créatures couvertes de givre, cherchent chaleur, se regroupent, fuient le bruit. |
| Aérionnes | Cité suspendue | Neutres : créatures planes à membrane, planent entre les terrasses et se posent dans les serres. |
| Ombrelins | Fabrique du Silence | Hostiles circonstanciels : êtres nocturnes discrets, se cachent, attaquent si menacés, battent en retraite. |
| Nacrélides | Route Perdue | Alliées/rares : créatures nacrées, reflètent la lumière de Nim et révèlent des repères. |
Chaque espèce possède un cycle repos, recherche de nourriture, déplacement, observation, évitement, sociabilité et réaction au joueur adapté à sa physiologie ; les hostiles ajoutent perception, avertissement, poursuite limitée au territoire, attaque, fatigue et repli. Navigation sûre, obstacles solides, traces/effets adaptés au terrain, pas de créatures générées sans contrôle sur les rails. Distinguer hostilité narrative des machines Veilleurs et réactions animales naturelles. Générer modèles GLB et animations originaux, jamais reprise d'assets existants.

## Critères de test
- Nim varie les mouvements : avant, derrière, côtés, entrées/sorties fluides, vol pendant conduite et exploration ; aucune collision ou traversée visible.
- Au moins 20 minutes de conduite avec accélérations, arrêts, virages, tunnels et sauts, pas de retard irrécupérable.
- Défense occasionnelle uniquement face à un danger ; cooldown, ne jamais achever une mission, ne pas bloquer les commandes.
- Faune : routines diverses, réactions au terrain, évitement du wagon, liens amicaux/hostiles cohérents ; performances mesurées Android.
- Skip cinématique, sauvegarde et reprise : état narratif stable, companion restaure comportement autonome.


## Module lumineux réalisé — 26/12/2026
Module Godot natif d'aura astrale livré dans `assets/effects/nim/` : halo additif violet-or, 8/20/32 particules en orbite via MultiMesh, OmniLight3D à intensité et portée animées, respiration lente et onde d'impulsion. `NimLuminous.tscn` instancie le GLB original, attache l'aura à l'os body et associe les clips aux six états : normal, guide, vol, alerte, défense et repos. Ombres désactivées par défaut, réduction des mouvements et lumière réelle désactivable. Test headless Godot 4.8 réussi (squelette, positions CPU envoyées au MultiMesh, énergie/portée, états, impulsions, qualité et indépendance des instances). Le rendu réel des pixels, les performances Android et l'intégration IA/physique/combats/niveaux restent à vérifier. Valeurs proposées : portée 1,15 à 3,35 m, impulsion 1,10 s. Démonstration isolée et procédure dans `qa/nim_aura/`.
