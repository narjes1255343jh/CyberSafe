# CyberSafe – Application mobile de sensibilisation à la cybersécurité

## Présentation

CyberSafe est une application mobile développée avec Flutter. Elle permet aux utilisateurs d'améliorer leurs connaissances en cybersécurité à travers des quiz interactifs, des défis, un classement et des conseils pratiques.

Le projet est basé sur une structure Flutter existante qui a été adaptée et enrichie pour répondre aux besoins de l'application CyberSafe.

## Fonctionnalités

### Espace utilisateur
- Inscription et connexion avec Firebase Authentication.
- Gestion du profil utilisateur.
- Consultation des catégories et des défis en cybersécurité.
- Participation à des quiz à choix multiples et à des questions Vrai/Faux.
- Affichage des résultats et consultation de l'historique.
- Classement des utilisateurs selon leurs scores.
- Consultation de conseils pratiques en cybersécurité.
- Signalement de problèmes.

### Espace administrateur
- Gestion des utilisateurs.
- Gestion des catégories et des défis.
- Ajout, modification et suppression des questions.
- Consultation des résultats des utilisateurs.
- Consultation et gestion des signalements.

## Technologies utilisées

- **Flutter / Dart** : développement de l'application mobile.
- **Firebase Authentication** : authentification des utilisateurs.
- **Cloud Firestore** : stockage et gestion des données.
- **Provider** : gestion de l'état de l'application.

## Architecture du projet

```text
lib/
├── models/       # Modèles de données
├── providers/    # Gestion de l'état
├── screens/      # Interfaces utilisateur et administrateur
├── services/     # Services Firebase et données
├── theme/        # Thèmes et styles
├── firebase_options.dart
└── main.dart

assets/           # Ressources de l'application
android/          # Configuration Android
firestore.rules   # Règles de sécurité Firestore
firebase.json     # Configuration Firebase
pubspec.yaml      # Dépendances Flutter
```

## Installation et lancement

Prérequis :
- Flutter SDK
- Dart SDK
- Visual Studio Code
- Un projet Firebase configuré

Depuis le dossier du projet :

```powershell
flutter pub get
flutter analyze
flutter run
```

Pour vérifier les appareils disponibles :

```powershell
flutter devices
```

## Configuration Firebase

Pour exécuter l'application, il faut :

1. Configurer Firebase Authentication avec la méthode Email/Password.
2. Configurer Cloud Firestore.
3. Configurer les options Firebase pour les plateformes utilisées.
4. Déployer les règles de sécurité Firestore.
5. Préparer un compte administrateur de manière sécurisée.

Ne jamais publier de clés privées de comptes de service Firebase ou d'autres identifiants secrets.

## Évolution du projet

Le projet a été adapté sous le nom CyberSafe. Les modifications et améliorations sont présentées dans le code source et dans les fonctionnalités décrites ci-dessus.

