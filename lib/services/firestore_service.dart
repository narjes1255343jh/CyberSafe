import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/category_model.dart';
import '../models/question_model.dart';
import '../models/result_model.dart';
import '../models/challenge_model.dart';


class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================
  // CATEGORIES
  // ============================================================

  Future<List<CategoryModel>> getCategories() async {
    try {
      final snapshot = await _firestore.collection('categories').get();

      final categories = snapshot.docs
          .map((doc) => CategoryModel.fromFirestore(doc))
          .toList();

      categories.sort((a, b) {
        final orderA = (a.toMap()['displayOrder'] as num?)?.toInt() ?? 9999;
        final orderB = (b.toMap()['displayOrder'] as num?)?.toInt() ?? 9999;
        return orderA.compareTo(orderB);
      });

      final seen = <String>{};

      return categories.where((category) {
        return seen.add(category.name.trim().toLowerCase());
      }).toList();
    } catch (e) {
      debugPrint('getCategories error: $e');
      rethrow;
    }
  }

  Future<void> addCategory(CategoryModel category) async {
    await _firestore.collection('categories').add(category.toMap());
  }

  Future<void> updateCategory(CategoryModel category) async {
    await _firestore
        .collection('categories')
        .doc(category.id)
        .update(category.toMap());
  }

  Future<void> deleteCategory(String categoryId) async {
    await _firestore.collection('categories').doc(categoryId).delete();
  }

  static const List<String> cybersecurityCategories = [
    'Network Security',
    'Cryptography',
    'Ethical Hacking',
    'Web Security',
    'Malware Analysis',
  ];

  Future<void> seedCybersecurityCategories() async {
    try {
      final batch = _firestore.batch();

      for (int i = 0; i < cybersecurityCategories.length; i++) {
        final docRef = _firestore
            .collection('categories')
            .doc('cyber_category_${i + 1}');

        batch.set(docRef, {
          'name': cybersecurityCategories[i],
          'displayOrder': i + 1,
        });
      }

      await batch.commit();
      debugPrint('Categories seeded successfully.');
    } catch (e) {
      debugPrint('seedCybersecurityCategories error: $e');
      rethrow;
    }
  }

  // ============================================================
  // QUESTIONS
  // ============================================================

  Future<List<QuestionModel>> getQuestions({
    required String category,
    required String type,
    String? challenge,
    int limit = 10,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('questions')
          .where('category', isEqualTo: category)
          .where('type', isEqualTo: type)
          .get();

      var questions = snapshot.docs
          .map((doc) => QuestionModel.fromFirestore(doc))
          .toList();

      if (challenge != null && challenge.trim().isNotEmpty) {
        questions = questions.where((question) {
          return (question.challenge ?? '').trim().toLowerCase() ==
              challenge.trim().toLowerCase();
        }).toList();
      }

      questions.shuffle();

      debugPrint('Questions found: ${questions.length}');

      return questions.take(limit).toList();
    } catch (e) {
      debugPrint('getQuestions error: $e');
      return [];
    }
  }

  Future<void> addQuestion(QuestionModel question) async {
    await _firestore.collection('questions').add(question.toMap());
  }

  Future<void> updateQuestion(QuestionModel question) async {
    await _firestore
        .collection('questions')
        .doc(question.id)
        .update(question.toMap());
  }

  Future<void> deleteQuestion(String questionId) async {
    await _firestore.collection('questions').doc(questionId).delete();
  }

  Future<List<QuestionModel>> getAllQuestions() async {
    try {
      final snapshot = await _firestore.collection('questions').get();

      return snapshot.docs
          .map((doc) => QuestionModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('getAllQuestions error: $e');
      return [];
    }
  }

  // ============================================================
  // IMPORT QUESTIONS FROM CSV
  // ============================================================

  Future<int> importQuestions(List<QuestionModel> questions) async {
    if (questions.isEmpty) {
      throw Exception('No questions to import.');
    }

    int imported = 0;

    // Firestore batch limit is 500 operations.
    // We use 450 operations per batch.
    for (int start = 0; start < questions.length; start += 450) {
      final end = (start + 450 < questions.length)
          ? start + 450
          : questions.length;

      final batch = _firestore.batch();

      for (final question in questions.sublist(start, end)) {
        final docRef = _firestore.collection('questions').doc();

        batch.set(docRef, question.toMap());
      }

      await batch.commit();
      imported += end - start;
    }

    debugPrint('$imported questions imported successfully.');

    return imported;
  }

  // ============================================================
  // RESULTS + HISTORY
  // ============================================================

  Future<void> saveResult(ResultModel result) async {
    if (result.userId.isEmpty) {
      throw Exception('User ID is empty.');
    }

    final resultRef = _firestore.collection('results').doc();

    await resultRef.set(result.toMap());

    debugPrint('Result saved: ${resultRef.id}');

    await _updateLeaderboard(result);
  }

  Future<List<ResultModel>> getUserResults(String userId) async {
    if (userId.isEmpty) {
      throw Exception('User ID is empty. Please sign in again.');
    }

    final snapshot = await _firestore
        .collection('results')
        .where('userId', isEqualTo: userId)
        .get();

    final results = snapshot.docs
        .map((doc) => ResultModel.fromFirestore(doc))
        .toList();

    results.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    debugPrint('History: ${results.length} results found.');

    return results;
  }

  Future<List<ResultModel>> getAllResults() async {
    try {
      final snapshot = await _firestore
          .collection('results')
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => ResultModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('getAllResults error: $e');
      return [];
    }
  }

  // ============================================================
  // LEADERBOARD
  // ============================================================

  Future<void> _updateLeaderboard(ResultModel result) async {
    final userRef = _firestore.collection('users').doc(result.userId);
    final leaderboardRef =
        _firestore.collection('leaderboard').doc(result.userId);

    final userSnapshot = await userRef.get();

    final userData = userSnapshot.data() ?? {};

    final userName = userData['name'] ??
        userData['displayName'] ??
        userData['username'] ??
        'User';

    await _firestore.runTransaction((transaction) async {
      final leaderboardSnapshot = await transaction.get(leaderboardRef);

      final oldData = leaderboardSnapshot.data() ?? {};

      final oldScore = (oldData['totalScore'] as num?)?.toInt() ?? 0;
      final oldQuizCount = (oldData['quizCount'] as num?)?.toInt() ?? 0;

      transaction.set(leaderboardRef, {
        'userId': result.userId,
        'name': userName,
        'totalScore': oldScore + result.score,
        'quizCount': oldQuizCount + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    debugPrint('Leaderboard updated for ${result.userId}');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getLeaderboard() {
    return _firestore
        .collection('leaderboard')
        .orderBy('totalScore', descending: true)
        .snapshots();
  }

  // ============================================================
  // USERS
  // ============================================================

  Future<String> getUserName(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (doc.exists) {
        return doc.data()?['name'] ?? 'Unknown User';
      }

      return 'Unknown User';
    } catch (e) {
      debugPrint('getUserName error: $e');
      return 'Unknown User';
    }
  }

  // ============================================================
  // CHALLENGES
  // ============================================================

  Future<List<ChallengeModel>> getChallenges(String category) async {
    try {
      final snapshot = await _firestore
          .collection('challenges')
          .where('category', isEqualTo: category)
          .get();

      final challenges = snapshot.docs
          .map((doc) => ChallengeModel.fromFirestore(doc))
          .toList();

      challenges.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

      return challenges;
    } catch (e) {
      debugPrint('getChallenges error: $e');
      return [];
    }
  }

  Future<void> addChallenge(ChallengeModel challenge) async {
    await _firestore.collection('challenges').add(challenge.toMap());
  }

  Future<void> updateChallenge(ChallengeModel challenge) async {
    await _firestore
        .collection('challenges')
        .doc(challenge.id)
        .update(challenge.toMap());
  }

  Future<void> deleteChallenge(String challengeId) async {
    await _firestore.collection('challenges').doc(challengeId).delete();
  }

  Future<List<ChallengeModel>> getAllChallenges() async {
    try {
      final snapshot = await _firestore.collection('challenges').get();

      return snapshot.docs
          .map((doc) => ChallengeModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('getAllChallenges error: $e');
      return [];
    }
  }

  
}