# Signature Android - WAGORA
Identifiant Android retenu pour les premiers APK : **com.sync30.wagora** (à utiliser de façon stable dès le premier export).
- Clé de signature propre au projet créée le 29 décembre 2026 ; alias `wagora-release`, PKCS#12, RSA 3072 bits, SHA256withRSA, certificat valable jusqu'au 6 novembre 2059.
- Empreinte SHA-256 du certificat public : `0B:86:1B:4F:30:C6:EF:92:B9:A4:DA:7C:8D:C2:45:EC:9C:C0:51:52:F6:A4:81:37:7A:3A:D0:E8:B9:6C:4A:67`.
- Test réel de signature d'un message et vérification avec la clé publique réussis. Le fichier privé PKCS#12 et son mot de passe ont été sauvegardés séparément dans CHK, vérifiés byte à byte. Ne pas les déposer sur GitHub, dans l'APK, les notes ou les PDF. Le certificat public PEM est la seule pièce de signature versionnée ici.
- Conserver une sauvegarde chiffrée hors du téléphone et déplacer le mot de passe dans un coffre de mots de passe sécurisé. Ne jamais régénérer la clé pour une mise à jour ordinaire.
- Lors de l'export Android, injecter le chemin du keystore et son mot de passe dans l'environnement de build sécurisé (par exemple Godot `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`, à vérifier avec la version de Godot utilisée). Aucune valeur secrète dans les presets versionnés.
- Conserver le même applicationId et la même clé, augmenter versionCode à chaque APK. Vérifier la signature avec apksigner et le certificat avant publication.
- Le mécanisme de mise à jour directe est prévu (voir ../README.md). Il n'est pas implanté dans WAGORA : aucun APK n'est encore construit. L'installation Android peut exiger une confirmation du propriétaire. Ne pas distribuer d'APK non approuvé. Google Play utilise son propre mécanisme et la décision sur Play App Signing doit être arrêtée avant publication.
Références : https://developer.android.com/studio/publish/app-signing et https://developer.android.com/studio/publish/versioning
