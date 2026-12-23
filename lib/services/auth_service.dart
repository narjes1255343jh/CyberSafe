
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _secondaryAppName = 'CyberSafeSecondary';

  // Current user
  User? get currentUser => _auth.currentUser;

  // Authentication stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ============================================================
  // LEADERBOARD INITIALIZATION
  // ============================================================

  Future<void> _createLeaderboardEntry({
    required WriteBatch batch,
    required String uid,
    required String name,
  }) async {
    final leaderboardRef =
        _firestore.collection('leaderboard').doc(uid);

    batch.set(leaderboardRef, {
      'userId': uid,
      'name': name,
      'totalScore': 0,
      'quizCount': 0,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // SECONDARY FIREBASE AUTH
  // Used when Admin creates another user
  // ============================================================

  Future<FirebaseAuth> _getSecondaryAuth() async {
    FirebaseApp secondaryApp;

    try {
      secondaryApp = Firebase.app(_secondaryAppName);
    } catch (_) {
      secondaryApp = await Firebase.initializeApp(
        name: _secondaryAppName,
        options: Firebase.app().options,
      );
    }

    return FirebaseAuth.instanceFor(app: secondaryApp);
  }

  // ============================================================
  // NORMAL USER SIGN UP
  // ============================================================

  Future<UserCredential?> signUp({
    required String email,
    required String password,
    required String name,
    bool isAdmin = false,
  }) async {
    UserCredential? credential;

    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw 'Could not create the user account.';
      }

      final userName = name.trim();

      final userModel = UserModel(
        uid: user.uid,
        name: userName,
        email: email.trim(),
        isAdmin: isAdmin,
        createdAt: DateTime.now(),
      );

      // Save user profile and leaderboard entry together.
      final batch = _firestore.batch();

      batch.set(
        _firestore.collection('users').doc(user.uid),
        userModel.toMap(),
      );

      await _createLeaderboardEntry(
        batch: batch,
        uid: user.uid,
        name: userName,
      );

      await batch.commit();

      await user.updateDisplayName(userName);

      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      // Remove the newly created Auth account if setup failed.
      if (credential?.user != null) {
        try {
          await credential!.user!.delete();
        } catch (_) {}
      }

      throw 'Failed to create account: ${e.toString()}';
    }
  }

  // ============================================================
  // ADMIN CREATES A USER WITHOUT SIGNING OUT
  // ============================================================

  Future<void> createUserByAdmin({
    required String email,
    required String password,
    required String name,
    bool isAdmin = false,
  }) async {
    FirebaseAuth? secondaryAuth;
    User? createdUser;

    try {
      final admin = _auth.currentUser;

      if (admin == null) {
        throw 'You must be logged in as Admin.';
      }

      // Verify Admin permission.
      final adminDoc = await _firestore
          .collection('users')
          .doc(admin.uid)
          .get();

      if (!adminDoc.exists ||
          adminDoc.data()?['isAdmin'] != true) {
        throw 'Permission denied. Admin access required.';
      }

      secondaryAuth = await _getSecondaryAuth();

      // Create account using secondary Firebase Auth.
      final credential =
          await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      createdUser = credential.user;

      if (createdUser == null) {
        throw 'Could not create the authentication account.';
      }

      final userName = name.trim();

      await createdUser.updateDisplayName(userName);

      final userModel = UserModel(
        uid: createdUser.uid,
        name: userName,
        email: email.trim(),
        isAdmin: isAdmin,
        createdAt: DateTime.now(),
      );

      // Save profile and leaderboard entry together.
      // Main Firestore remains authenticated as Admin.
      final batch = _firestore.batch();

      batch.set(
        _firestore.collection('users').doc(createdUser.uid),
        userModel.toMap(),
      );

      await _createLeaderboardEntry(
        batch: batch,
        uid: createdUser.uid,
        name: userName,
      );

      await batch.commit();
    } on FirebaseAuthException catch (e) {
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (_) {}
      }

      throw _handleAuthException(e);
    } catch (e) {
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (_) {}
      }

      throw e.toString().replaceFirst('Exception: ', '');
    } finally {
      // Sign out only the secondary instance.
      if (secondaryAuth != null) {
        try {
          await secondaryAuth.signOut();
        } catch (_) {}
      }
    }
  }

  // ============================================================
  // SIGN IN
  // ============================================================

  Future<UserCredential?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'Failed to sign in: ${e.toString()}';
    }
  }

  // ============================================================
  // SIGN OUT
  // ============================================================

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ============================================================
  // GET USER DATA
  // ============================================================

  Future<UserModel?> getUserData(String uid) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // CHECK ADMIN
  // ============================================================

  Future<bool> isAdmin(String uid) async {
    try {
      final userData = await getUserData(uid);
      return userData?.isAdmin ?? false;
    } catch (e) {
      return false;
    }
  }

  // ============================================================
  // UPDATE PROFILE
  // ============================================================

  Future<void> updateUserProfile({
    required String uid,
    required String name,
  }) async {
    final newName = name.trim();

    await _firestore.collection('users').doc(uid).update({
      'name': newName,
    });

    // Update leaderboard display name too.
    final leaderboardRef =
        _firestore.collection('leaderboard').doc(uid);

    final leaderboardDoc = await leaderboardRef.get();

    if (leaderboardDoc.exists) {
      await leaderboardRef.update({
        'name': newName,
      });
    }

    // Update Firebase Auth display name only for current user.
    if (_auth.currentUser?.uid == uid) {
      await _auth.currentUser?.updateDisplayName(newName);
    }
  }

  // ============================================================
  // RESET PASSWORD
  // ============================================================

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(
        email: email.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // ============================================================
  // HANDLE AUTH ERRORS
  // ============================================================

  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak.';

      case 'email-already-in-use':
        return 'An account already exists for that email.';

      case 'user-not-found':
        return 'No user found for that email.';

      case 'wrong-password':
        return 'Wrong password provided.';

      case 'invalid-email':
        return 'The email address is invalid.';

      case 'user-disabled':
        return 'This user account has been disabled.';

      case 'too-many-requests':
        return 'Too many requests. Please try again later.';

      case 'operation-not-allowed':
        return 'Email/Password authentication is not enabled.';

      case 'network-request-failed':
        return 'Network error. Check your internet connection.';

      default:
        return 'An error occurred: ${e.message ?? e.code}';
    }
  }
}
