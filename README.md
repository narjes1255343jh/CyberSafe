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

- Flutter et Dart
- Firebase Authentication
- Cloud Firestore
- Provider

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


<<<<<<< HEAD
=======
Le projet a été adapté sous le nom CyberSafe. Les modifications et améliorations sont présentées dans le code source et dans les fonctionnalités décrites ci-dessus.
## 📱 Application Screenshots
>>>>>>> 21770dd (Add application screenshots to README)

### 1. Login
![Login](screenshots/login.jpg)

### 2. Register
![Register](screenshots/register.jpg)

### 3. User Interface
![User Interface](screenshots/user-interface.jpg)

### 4. Quiz
![Quiz](screenshots/interface-quiz.jpg)

### 5. Quiz History
![Quiz History](screenshots/quiz-history.jpg)

### 6. Leaderboard
![Leaderboard](screenshots/leaderboard.jpg)

### 7. Admin Interface
![Admin Interface](screenshots/admin-interface.jpg)