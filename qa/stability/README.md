# WAGORA 0.3.5 · Stabilité Android

Le moteur lit les dix ambiances et le roulement en Ogg Vorbis. Chaque flux gère sa boucle sans calcul de fin en échantillons ni redémarrage par signal. Les sons courts restent ponctuels. Les pistes audio ont été converties à partir des enregistrements du projet.

La faune prépare les animations au chargement du secteur et conserve leur cache lors des pauses. La sélection des mouvements ne modifie plus les ressources partagées.

Le bouton de rapport court des réglages inclut au plus deux arrêts natifs et les trois derniers événements de la session précédente. Android 13 ou plus récent peut fournir une trace technique pour les arrêts encore conservés. Le jeu ne transmet aucun rapport automatiquement.

## Rejouer les tests

Utiliser Godot 4.8, sous Linux, depuis la racine du projet importé. Les deux tests audio nécessitent une sortie PulseAudio fonctionnelle. Chaque test emploie une sauvegarde temporaire.

```bash
godot --headless --editor --import
XDG_DATA_HOME="$(mktemp -d)/saves" godot --headless -s res://qa/stability/regression.gd -- --test --android-safe-test
for test in audio_test audio_all; do
  XDG_DATA_HOME="$(mktemp -d)/saves" godot --display-driver headless --audio-driver PulseAudio -s "res://qa/stability/$test.gd" -- --test --android-safe-test
done
```

## Vérifications sur ordinateur

- 44 contrôles de progression et de commandes, dont 3 reprises. Traversée de la porte à 374 m et entrée dans le troisième secteur.
- Campagne simulée complète, 10 chapitres, 80 secteurs et 30 loopings.
- Lecture continue de 56 secondes avec 4 boucles d’ambiance et 41 boucles des roues. Test séparé des 10 ambiances, au moins 2 boucles chacune.
- Contrôle des animations de la faune sur trois passages. 54 invalidations du cache auparavant, aucune avec le correctif sur les mêmes passages.
- Vérification du certificat de la 0.3.4, du paquet Android, du code de version 10 et de la correspondance des scripts et sons avec les fichiers testés.

Les essais ne reproduisent pas l’environnement Android du joueur. La cause exacte des fermetures reste à confirmer par la pile native. Vérifier la mise à jour par-dessus la 0.3.4, la reprise et un trajet avec son sur appareil Android.
