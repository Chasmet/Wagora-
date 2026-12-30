# WAGORA 0.6.2 — Contrôles sous Godot 4.8

Les tests créent des parties fictives. Utiliser un dossier de données temporaire, depuis la racine du projet.

```bash
set -eu
for test in graphics plan relief camera switches mechanics transitions equipment layout full
do
  XDG_DATA_HOME="$(mktemp -d)/saves" godot --headless --path . -s res://qa/adventure/$test.gd -- --test --android-safe-test --require-voices
done
```

- **graphics** vérifie les quatre profils de résolution et leur adaptation sous charge simulée.
- **plan** compare les virages, les tracés en miroir, les obstacles et la migration des sauvegardes.
- **relief** vérifie le métrage et les raccordements. WAGORA_MAPS peut désigner un fichier JSON de sortie pour les plans.
- **camera** balaie les angles de vue dans les pentes et les lacets.
- **switches** simule les commandes tactiles simultanées et la reprise avant et pendant une bifurcation.
- **mechanics**, **equipment**, **transitions** et **layout** vérifient la conduite, l'inventaire, les changements de scène et les commandes en portrait.
- **full** parcourt les dix chapitres avec les combats et les cinématiques. L’argument --test-ultra force les matériaux du profil Ultra. Le temps simulé suppose une réponse immédiate, sans attente ni pause.
- **render** nécessite un affichage graphique et un dossier QA_CAPTURE_DIR. Le rendu et la fluidité sur téléphone restent à contrôler séparément.
