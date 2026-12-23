
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_service.dart';

// Question data files
import 'seed_data/network_security_questions.dart';
import 'seed_data/cryptography_questions.dart';
import 'seed_data/ethical_hacking_questions.dart';
import 'seed_data/web_security_questions.dart';
import 'seed_data/malware_analysis_questions.dart';

class CybersecuritySeed {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ============================================================
  // CATEGORIES
  // ============================================================

  static const List<String> categories = [
    'Network Security',
    'Cryptography',
    'Ethical Hacking',
    'Web Security',
    'Malware Analysis',
  ];

  // ============================================================
  // CHALLENGES
  // 5 challenges per category = 25 challenges
  // ============================================================

  static const List<List<String>> challengeNames = [
    [
      'Firewall & Network Basics',
      'Secure Network Protocols',
      'Network Attacks',
      'Network Monitoring',
      'Network Architecture',
    ],
    [
      'Encryption Basics',
      'Symmetric Encryption',
      'Asymmetric Encryption',
      'Hashing & Passwords',
      'Digital Signatures',
    ],
    [
      'Ethical Hacking Basics',
      'Penetration Testing',
      'Reconnaissance',
      'Vulnerability Assessment',
      'Security Auditing',
    ],
    [
      'SQL Injection',
      'Cross-Site Scripting',
      'Web Authentication',
      'HTTP & HTTPS Security',
      'Web Session Security',
    ],
    [
      'Malware Basics',
      'Ransomware & Worms',
      'Trojan & Spyware',
      'Static Analysis',
      'Dynamic Analysis',
    ],
  ];

  // ============================================================
  // QUESTION DATA
  //
  // Each question file must contain:
  //
  // multipleChoice:
  // [challengeIndex, question, correctAnswer,
  //  wrongAnswer1, wrongAnswer2, wrongAnswer3, difficulty]
  //
  // boolean:
  // [challengeIndex, statement, answer, difficulty]
  //
  // challengeIndex: 0 to 4
  // ============================================================

  static List<List<List<String>>> get multipleChoiceData => [
        NetworkSecurityQuestions.multipleChoice,
        CryptographyQuestions.multipleChoice,
        EthicalHackingQuestions.multipleChoice,
        WebSecurityQuestions.multipleChoice,
        MalwareAnalysisQuestions.multipleChoice,
      ];

  static List<List<List<String>>> get booleanData => [
        NetworkSecurityQuestions.boolean,
        CryptographyQuestions.boolean,
        EthicalHackingQuestions.boolean,
        WebSecurityQuestions.boolean,
        MalwareAnalysisQuestions.boolean,
      ];

  // ============================================================
  // VALIDATION
  // ============================================================

  static void _validateData() {
    if (categories.length != 5) {
      throw Exception('There must be exactly 5 categories.');
    }

    if (challengeNames.length != categories.length) {
      throw Exception(
        'Challenge groups do not match categories.',
      );
    }

    if (multipleChoiceData.length != categories.length ||
        booleanData.length != categories.length) {
      throw Exception(
        'Question data does not match categories.',
      );
    }

    for (int categoryIndex = 0;
        categoryIndex < categories.length;
        categoryIndex++) {
      if (challengeNames[categoryIndex].length != 5) {
        throw Exception(
          '${categories[categoryIndex]} must have 5 challenges.',
        );
      }

      final multipleQuestions =
          multipleChoiceData[categoryIndex];

      final trueFalseQuestions =
          booleanData[categoryIndex];

      if (multipleQuestions.length != 50) {
        throw Exception(
          '${categories[categoryIndex]} must have 50 QCM questions. '
          'Found: ${multipleQuestions.length}',
        );
      }

      if (trueFalseQuestions.length != 50) {
        throw Exception(
          '${categories[categoryIndex]} must have 50 True/False questions. '
          'Found: ${trueFalseQuestions.length}',
        );
      }

      final multipleCounters = List<int>.filled(5, 0);
      final booleanCounters = List<int>.filled(5, 0);

      for (final question in multipleQuestions) {
        if (question.length != 7) {
          throw Exception(
            'Invalid QCM format in ${categories[categoryIndex]}.',
          );
        }

        final challengeIndex = int.parse(question[0]);

        if (challengeIndex < 0 || challengeIndex >= 5) {
          throw Exception('Invalid QCM challenge index.');
        }

        multipleCounters[challengeIndex]++;
      }

      for (final question in trueFalseQuestions) {
        if (question.length != 4) {
          throw Exception(
            'Invalid True/False format in ${categories[categoryIndex]}.',
          );
        }

        final challengeIndex = int.parse(question[0]);

        if (challengeIndex < 0 || challengeIndex >= 5) {
          throw Exception('Invalid True/False challenge index.');
        }

        if (question[2] != 'True' && question[2] != 'False') {
          throw Exception(
            'True/False answer must be True or False.',
          );
        }

        booleanCounters[challengeIndex]++;
      }

      for (int i = 0; i < 5; i++) {
        if (multipleCounters[i] != 10) {
          throw Exception(
            '${challengeNames[categoryIndex][i]} '
            'must have 10 QCM questions. '
            'Found: ${multipleCounters[i]}',
          );
        }

        if (booleanCounters[i] != 10) {
          throw Exception(
            '${challengeNames[categoryIndex][i]} '
            'must have 10 True/False questions. '
            'Found: ${booleanCounters[i]}',
          );
        }
      }
    }
  }

  // ============================================================
  // INTERNAL FIRESTORE WRITE
  // ============================================================

  static Future<void> _commitWrites(
    List<_SeedWrite> writes,
  ) async {
    const int batchLimit = 450;

    for (int start = 0;
        start < writes.length;
        start += batchLimit) {
      final end = (start + batchLimit < writes.length)
          ? start + batchLimit
          : writes.length;

      final batch = _db.batch();

      for (int i = start; i < end; i++) {
        final write = writes[i];

        batch.set(
          write.reference,
          write.data,
        );
      }

      await batch.commit();
    }
  }

  // ============================================================
  // IMPORT DATA
  //
  // 5 categories
  // 25 challenges
  // 250 multiple choice questions
  // 250 true/false questions
  // Total = 500 questions
  // ============================================================

  static Future<int> importData() async {
    // 1. Validate all question data
    _validateData();

    final writes = <_SeedWrite>[];

    // 2. Create 25 challenges
    for (int categoryIndex = 0;
        categoryIndex < categories.length;
        categoryIndex++) {
      for (int challengeIndex = 0;
          challengeIndex < 5;
          challengeIndex++) {
        final challengeName =
            challengeNames[categoryIndex][challengeIndex];

        final reference = _db
            .collection('challenges')
            .doc(
              'cyber_challenge_${categoryIndex}_$challengeIndex',
            );

        writes.add(
          _SeedWrite(
            reference,
            {
              'name': challengeName,
              'category': categories[categoryIndex],
              'description':
                  'Test your knowledge about $challengeName.',
            },
          ),
        );
      }
    }

    // 3. Create 250 QCM questions
    for (int categoryIndex = 0;
        categoryIndex < categories.length;
        categoryIndex++) {
      final categoryQuestions =
          multipleChoiceData[categoryIndex];

      for (int i = 0; i < categoryQuestions.length; i++) {
        final item = categoryQuestions[i];

        final challengeIndex = int.parse(item[0]);

        final challengeName =
            challengeNames[categoryIndex][challengeIndex];

        final reference = _db
            .collection('questions')
            .doc(
              'cyber_qcm_${categoryIndex}_${i + 1}',
            );

        writes.add(
          _SeedWrite(
            reference,
            {
              'category': categories[categoryIndex],
              'challenge': challengeName,
              'type': 'multiple',
              'question': item[1],
              'correct_answer': item[2],
              'incorrect_answers': [
                item[3],
                item[4],
                item[5],
              ],
              'difficulty': item[6],
            },
          ),
        );
      }
    }

    // 4. Create 250 True/False questions
    for (int categoryIndex = 0;
        categoryIndex < categories.length;
        categoryIndex++) {
      final categoryQuestions =
          booleanData[categoryIndex];

      for (int i = 0; i < categoryQuestions.length; i++) {
        final item = categoryQuestions[i];

        final challengeIndex = int.parse(item[0]);

        final challengeName =
            challengeNames[categoryIndex][challengeIndex];

        final correctAnswer = item[2];

        final wrongAnswer =
            correctAnswer == 'True' ? 'False' : 'True';

        final reference = _db
            .collection('questions')
            .doc(
              'cyber_tf_${categoryIndex}_${i + 1}',
            );

        writes.add(
          _SeedWrite(
            reference,
            {
              'category': categories[categoryIndex],
              'challenge': challengeName,
              'type': 'boolean',
              'question': item[1],
              'correct_answer': correctAnswer,
              'incorrect_answers': [wrongAnswer],
              'difficulty': item[3],
            },
          ),
        );
      }
    }

    // 5. Create the 5 categories
    await FirestoreService().seedCybersecurityCategories();

    // 6. Save challenges and questions
    // 525 documents, split into batches of 450.
    await _commitWrites(writes);

    // 7. Return total questions
    return 500;
  }
}

// ============================================================
// FIRESTORE WRITE MODEL
// ============================================================

class _SeedWrite {
  final DocumentReference<Map<String, dynamic>> reference;
  final Map<String, dynamic> data;

  const _SeedWrite(
    this.reference,
    this.data,
  );
}
