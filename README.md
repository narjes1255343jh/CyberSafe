
# CyberSafe – Application de sensibilisation à la cybersécurité

## Présentation

CyberSafe est une application développée avec Flutter qui permet aux utilisateurs d'améliorer leurs connaissances en cybersécurité à travers des quiz interactifs, des défis et des conseils pratiques.

L'application propose deux espaces : un espace utilisateur et un espace administrateur.

## Fonctionnalités

### Espace utilisateur
- Inscription et connexion avec Firebase Authentication.
- Gestion du profil utilisateur.
- Consultation des catégories et des défis en cybersécurité.
- Participation à des quiz à choix multiples et à des questions Vrai/Faux.
- Consultation des résultats et de l'historique.
- Classement des utilisateurs selon leurs scores.
- Consultation de conseils pratiques en cybersécurité.
- Signalement de problèmes.

### Espace administrateur
- Gestion des utilisateurs.
- Gestion des catégories et des défis.
- Ajout, modification et suppression des questions.
- Consultation des résultats.
- Consultation et gestion des signalements.

## Technologies utilisées

- **Flutter et Dart** : développement de l'application mobile.
- **Firebase Authentication** : authentification des utilisateurs.
- **Cloud Firestore** : stockage et gestion des données.
- **Provider** : gestion de l'état de l'application.

## Architecture du projet

```text
lib/
├── models/
├── providers/
├── screens/
├── services/
│   └── seed_data/
├── firebase_options.dart
└── main.dart

android/
ios/
linux/
macos/
web/
windows/

firebase.json
firestore.rules
pubspec.yaml
pubspec.lock
```

## Installation et lancement

### Prérequis
- Flutter SDK
- Dart SDK
- Visual Studio Code
- Un projet Firebase configuré

### Commandes

Récupérer les dépendances :

```bash
flutter pub get
```

Vérifier le code :

```bash
flutter analyze
```

Afficher les appareils disponibles :

```bash
flutter devices
```

Lancer l'application :

```bash
flutter run
```

## Configuration Firebase

Pour exécuter l'application, il faut :

1. Configurer Firebase Authentication avec Email/Password.
2. Configurer Cloud Firestore.
3. Configurer les options Firebase nécessaires.
4. Vérifier et déployer les règles de sécurité Firestore.
5. Configurer le compte administrateur de manière sécurisée.

Ne jamais publier de clés privées ou d'identifiants secrets.

## Origine et évolution du projet

Le projet est basé sur une structure Flutter existante, qui a été adaptée et enrichie pour développer l'application CyberSafe.

Les modifications apportées concernent notamment les fonctionnalités de cybersécurité, les espaces utilisateur et administrateur, la gestion des quiz et l'intégration de Firebase.

## 📱 Application Screenshots

<table>
  <tr>
    <td align="center">
      <strong>Login</strong><br/>
      <img src="./screenshots/login.jpg" width="180" alt="Login"/>
    </td>
    <td align="center">
      <strong>Register</strong><br/>
      <img src="./screenshots/register.jpg" width="180" alt="Register"/>
    </td>
  </tr>
  <tr>
    <td align="center">
      <strong>User Interface</strong><br/>
      <img src="./screenshots/user-interface.jpg" width="180" alt="User Interface"/>
    </td>
    <td align="center">
      <strong>Quiz</strong><br/>
      <img src="./screenshots/interface-quiz.jpg" width="180" alt="Quiz"/>
    </td>
  </tr>
  <tr>
    <td align="center">
      <strong>Quiz History</strong><br/>
      <img src="./screenshots/quiz-history.jpg" width="180" alt="Quiz History"/>
    </td>
    <td align="center">
      <strong>Leaderboard</strong><br/>
      <img src="./screenshots/leaderboard.jpg" width="180" alt="Leaderboard"/>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="2">
      <strong>Admin Interface</strong><br/>
      <img src="./screenshots/admin-interface.jpg" width="180" alt="Admin Interface"/>
    </td>
  </tr>
</table>
