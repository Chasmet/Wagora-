# 0.3.1 — Correctif stabilité Android
Retour brutal à l'accueil Android après la première collision, observé dans la vidéo du joueur. Cause native non confirmée (aucun logcat du téléphone).
- Profil Android stable : 30 FPS, 560 px de largeur par défaut, au plus 720 px et 720 000 pixels, MSAA et suréchantillonnage désactivés. HUD indépendant conservé.
- Migration unique vers Équilibrée / 30 FPS, sans toucher aux sauvegardes.
- Piste lumineuse de Nim, étincelles et rayon d'attaque préalloués. Fin de rencontre : masquage, destruction au changement de secteur, pas pendant l'effet.
- 10 chapitres, GLB, progression et commandes de 0.3.0 conservés.
- Certificat d'origine, package com.sync30.wagora, versionCode 6.
- Limite : validation réelle sur le téléphone à effectuer ; la cause exacte requiert un rapport Android en cas de récidive.
