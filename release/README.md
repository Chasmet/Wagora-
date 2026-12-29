# Canal de mises à jour WAGORA
État : initialisé, **inactif** (aucun APK / aucune release). Le manifeste update-channel.json ne propose aucune installation.
## Lors du premier APK
1. Construire l'APK signé avec le keystore WAGORA conservé en privé ; versionCode >= 1, package com.sync30.wagora ; vérifier signature, package, version et installation.
2. Sur autorisation du propriétaire, publier le binaire signé sur GitHub Releases. Le manifeste ne doit devenir disponible qu'après validation du binaire ; le générateur tools/prepare_update_manifest.py vérifie avec apksigner et aapt, calcule SHA-256 et taille, et exige un numéro supérieur au dernier manifeste.
3. Dans le futur jeu, implémenter une vérification HTTPS au démarrage ou via Paramètres > Mise à jour, refuser les numéros non supérieurs et les identités inattendues, télécharger temporairement, comparer taille et SHA-256, puis déléguer à l'installateur Android qui contrôle la signature. L'installation peut demander l'autorisation de sources externes et confirmation. Pas d'installation silencieuse promise.
4. Tester une mise à jour de v1 vers v2 sur un téléphone, en conservant les sauvegardes. Échec réseau : jeu hors ligne toujours utilisable. Ne pas supprimer l'ancienne version, ni désinstaller l'application pour une mise à jour normale.
5. Pour Google Play : préférer la mise à jour gérée par Google Play, ne pas déployer le mécanisme externe dans la distribution Play. Choisir en amont la stratégie Play App Signing et l'identité de signature.
La clé privée, les mots de passe et les secrets CI doivent rester hors du dépôt. Le certificat public est dans signature/.
