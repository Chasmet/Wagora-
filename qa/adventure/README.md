# WAGORA 0.4.0 — Tests de régression

Godot 4.8, moteur Compatibility. Exécuter avec un répertoire XDG_DATA_HOME temporaire dont le chemin contient "saves" : ces tests écrivent de fausses sauvegardes. Ne jamais les exécuter avec les vraies sauvegardes du joueur.

- plan.gd : planification déterministe sur 10 chapitres / 80 secteurs.
- full.gd : simulation du parcours complet, accélérateurs, bifurcations, boucles, boss et sauvegardes.
- mechanics.gd : migration des données 0.3.5, achats, freinage, vitesse, dégâts, récompenses, reprises.
- render.gd : inspection visuelle réelle ; QA_CAPTURE_DIR doit pointer vers un dossier temporaire.
- Les tests audio existants de qa/stability restent applicables : le moteur audio Ogg n'a pas été modifié.
- Le test de simulation n'est pas un test sur Android physique.

Exemple : XDG_DATA_HOME=/tmp/wagora-qa/saves godot --headless --path . -s res://qa/adventure/mechanics.gd -- --test --android-safe-test
