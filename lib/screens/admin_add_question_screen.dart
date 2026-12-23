
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart' as file_picker;

import '../services/firestore_service.dart';
import '../services/cybersecurity_seed.dart';
import '../models/question_model.dart';
import '../models/challenge_model.dart';
import 'admin_theme.dart';

class AdminAddQuestionScreen extends StatefulWidget {
  const AdminAddQuestionScreen({super.key});

  @override
  State<AdminAddQuestionScreen> createState() =>
      _AdminAddQuestionScreenState();
}

class _AdminAddQuestionScreenState
    extends State<AdminAddQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirestoreService _firestoreService = FirestoreService();

  final _questionController = TextEditingController();
  final _correctAnswerController = TextEditingController();
  final _incorrectAnswer1Controller = TextEditingController();
  final _incorrectAnswer2Controller = TextEditingController();
  final _incorrectAnswer3Controller = TextEditingController();

  String _selectedCategory = '';
  String? _selectedChallenge;
  String _selectedType = 'multiple';

  bool _isLoading = false;
  bool _isLoadingCategories = true;
  bool _isLoadingChallenges = false;

  List<String> _categories = [];
  List<ChallengeModel> _challenges = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _questionController.dispose();
    _correctAnswerController.dispose();
    _incorrectAnswer1Controller.dispose();
    _incorrectAnswer2Controller.dispose();
    _incorrectAnswer3Controller.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD CATEGORIES
  // ============================================================

  Future<void> _loadCategories() async {
    try {
      await _firestoreService.seedCybersecurityCategories();

      final categories = await _firestoreService.getCategories();

      if (!mounted) return;

      final uniqueCategories = <String, String>{};

      for (final category in categories) {
        final name = category.name.trim();
        if (name.isEmpty) continue;

        final normalizedName =
            name.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

        uniqueCategories.putIfAbsent(normalizedName, () => name);
      }

      setState(() {
        _categories = uniqueCategories.values.toList();

        if (_categories.isNotEmpty) {
          if (!_categories.contains(_selectedCategory)) {
            _selectedCategory = _categories.first;
          }
        } else {
          _selectedCategory = '';
        }

        _isLoadingCategories = false;
      });

      if (_selectedCategory.isNotEmpty) {
        await _loadChallenges(_selectedCategory);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoadingCategories = false);

      showAdminSnack(
        context,
        'Could not load categories: $e',
        isError: true,
      );
    }
  }

  // ============================================================
  // LOAD CHALLENGES
  // ============================================================

  Future<void> _loadChallenges(String category) async {
    if (!mounted) return;

    setState(() {
      _isLoadingChallenges = true;
      _challenges = [];
      _selectedChallenge = null;
    });

    try {
      final challenges =
          await _firestoreService.getChallenges(category);

      if (!mounted) return;

      setState(() {
        _challenges = challenges;
        _isLoadingChallenges = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoadingChallenges = false);

      showAdminSnack(
        context,
        'Could not load challenges: $e',
        isError: true,
      );
    }
  }

  // ============================================================
  // IMPORT STARTER DATA - 500 QUESTIONS
  // ============================================================

  Future<void> _importCybersecurityData() async {
    if (_isLoading) return;

    final confirmed = await showAdminConfirm(
      context,
      title: 'Import cybersecurity data',
      message: 'This will import:\n\n'
          '• 5 categories\n'
          '• 25 challenges\n'
          '• 250 multiple choice questions\n'
          '• 250 true/false questions\n\n'
          'Existing documents with the same IDs will be updated. '
          'Other documents will not be deleted.',
      confirmLabel: 'Import',
    );

    if (!confirmed || !mounted) return;

    setState(() => _isLoading = true);

    try {
      final count = await CybersecuritySeed.importData();

      await _loadCategories();

      if (!mounted) return;

      showAdminSnack(
        context,
        '$count questions imported',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Import failed: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ============================================================
  // IMPORT QUESTIONS FROM JSON
  // ============================================================

  Future<void> _importJsonQuestions() async {
    if (_isLoading) return;

    try {
      // Pick one JSON file using file_picker 13.6.3
      final pickedFile = await file_picker.FilePicker.pickFile(
        type: file_picker.FileType.custom,
        allowedExtensions: ['json'],
      );

      // User cancelled file selection
      if (pickedFile == null) return;

      if (!mounted) return;

      setState(() => _isLoading = true);

      // Read file content
      final bytes = await pickedFile.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('The selected file is empty.');
      }

      final content = utf8
          .decode(bytes, allowMalformed: true)
          .replaceFirst('\uFEFF', '');

      final decoded = jsonDecode(content);

      if (decoded is! List) {
        throw Exception(
          'JSON must contain a list of questions.',
        );
      }

      final questions = <QuestionModel>[];
      final errors = <String>[];

      for (int i = 0; i < decoded.length; i++) {
        try {
          if (decoded[i] is! Map) {
            throw Exception('Invalid question format.');
          }

          final item = Map<String, dynamic>.from(decoded[i]);

          final category =
              (item['category'] ?? '').toString().trim();

          final challenge =
              (item['challenge'] ?? '').toString().trim();

          final type = (item['type'] ?? 'multiple')
              .toString()
              .trim()
              .toLowerCase();

          final questionText =
              (item['question'] ?? '').toString().trim();

          final correctAnswer =
              (item['correct_answer'] ?? '').toString().trim();

          final difficulty =
              (item['difficulty'] ?? 'medium').toString().trim();

          // Check required fields
          if (category.isEmpty ||
              challenge.isEmpty ||
              questionText.isEmpty ||
              correctAnswer.isEmpty) {
            throw Exception('A required field is empty.');
          }

          // Check category
          if (!_categories.any(
            (c) => c.toLowerCase() == category.toLowerCase(),
          )) {
            throw Exception('Unknown category: $category');
          }

          // Check question type
          if (type != 'multiple' && type != 'boolean') {
            throw Exception(
              'Type must be multiple or boolean.',
            );
          }

          // Read incorrect answers
          final rawAnswers = item['incorrect_answers'];

          final incorrectAnswers = rawAnswers is List
              ? rawAnswers
                  .map((answer) => answer.toString().trim())
                  .where((answer) => answer.isNotEmpty)
                  .toList()
              : <String>[];

          // Multiple choice validation
          if (type == 'multiple' && incorrectAnswers.isEmpty) {
            throw Exception(
              'Add at least one incorrect answer.',
            );
          }

          // True / False validation
          if (type == 'boolean') {
            final answer = correctAnswer.toLowerCase();

            if (answer != 'true' && answer != 'false') {
              throw Exception(
                'Answer must be True or False.',
              );
            }

            incorrectAnswers
              ..clear()
              ..add(answer == 'true' ? 'False' : 'True');
          }

          // Create question model
          questions.add(
            QuestionModel(
              id: '',
              category: category,
              challenge: challenge,
              type: type,
              question: questionText,
              correctAnswer: correctAnswer,
              incorrectAnswers: incorrectAnswers,
              difficulty:
                  difficulty.isEmpty ? 'medium' : difficulty,
            ),
          );
        } catch (e) {
          errors.add('Question ${i + 1}: $e');
        }
      }

      if (questions.isEmpty) {
        throw Exception(
          'No valid questions found in JSON.',
        );
      }

      // Save questions in Firestore
      final importedCount =
          await _firestoreService.importQuestions(questions);

      if (!mounted) return;

      showAdminSnack(
        context,
        '$importedCount questions imported. '
        '${errors.length} skipped.',
        isSuccess: true,
      );

      // Print skipped questions in Debug Console
      for (final error in errors) {
        debugPrint(error);
      }
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'JSON import failed: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ============================================================
  // ADD ONE QUESTION MANUALLY
  // ============================================================

  Future<void> _addQuestion() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedChallenge == null) {
      showAdminSnack(
        context,
        'Select a challenge.',
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final incorrectAnswers = <String>[
        _incorrectAnswer1Controller.text.trim(),
      ];

      if (_selectedType == 'multiple') {
        incorrectAnswers.add(
          _incorrectAnswer2Controller.text.trim(),
        );

        incorrectAnswers.add(
          _incorrectAnswer3Controller.text.trim(),
        );
      } else {
        incorrectAnswers
          ..clear()
          ..add(
            _correctAnswerController.text.trim().toLowerCase() ==
                    'true'
                ? 'False'
                : 'True',
          );
      }

      final question = QuestionModel(
        id: '',
        category: _selectedCategory,
        challenge: _selectedChallenge,
        type: _selectedType,
        question: _questionController.text.trim(),
        correctAnswer: _correctAnswerController.text.trim(),
        incorrectAnswers: incorrectAnswers,
        difficulty: 'medium',
      );

      await _firestoreService.addQuestion(question);

      if (!mounted) return;

      showAdminSnack(
        context,
        'Question added',
        isSuccess: true,
      );

      _questionController.clear();
      _correctAnswerController.clear();
      _incorrectAnswer1Controller.clear();
      _incorrectAnswer2Controller.clear();
      _incorrectAnswer3Controller.clear();

      setState(() {
        _selectedType = 'multiple';
      });

      _formKey.currentState!.reset();
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Could not add question: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: const AdminAppBar(title: 'Add question'),
      body: _isLoadingCategories
          ? const Center(
              child: CircularProgressIndicator(
                color: AdminTheme.purple,
              ),
            )
          : _categories.isEmpty
              ? AdminEmptyState(
                  icon: Icons.category_outlined,
                  title: 'No categories found',
                  message:
                      'Import the starter data or add a category first.',
                  actionLabel: 'Retry',
                  actionIcon: Icons.refresh,
                  onAction: () {
                    setState(
                      () => _isLoadingCategories = true,
                    );
                    _loadCategories();
                  },
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,
                      children: [
                        _buildImportCard(),
                        _buildClassificationCard(),
                        _buildContentCard(),
                        const SizedBox(height: 8),
                        AdminPrimaryButton(
                          label: 'Add question',
                          icon: Icons.add_circle_outline,
                          loading: _isLoading,
                          onPressed:
                              _isLoadingChallenges ||
                                      _challenges.isEmpty
                                  ? null
                                  : _addQuestion,
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
    );
  }

  // ============================================================
  // IMPORT CARD
  // ============================================================

  Widget _buildImportCard() {
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AdminIconBadge(
                icon: Icons.cloud_upload_outlined,
                color: AdminTheme.warning,
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Starter data',
                      style: TextStyle(
                        color: AdminTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Import 500 cybersecurity questions with their '
                      'categories and challenges.',
                      style: TextStyle(
                        color: AdminTheme.textGrey,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isLoading
                  ? null
                  : _importCybersecurityData,
              icon: _isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AdminTheme.warning,
                      ),
                    )
                  : const Icon(
                      Icons.download_rounded,
                      size: 18,
                    ),
              label: Text(
                _isLoading
                    ? 'Working...'
                    : 'Import starter data',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AdminTheme.warning,
                side: const BorderSide(
                  color: AdminTheme.warning,
                ),
                padding:
                    const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed:
                  _isLoading ? null : _importJsonQuestions,
              icon: const Icon(
                Icons.upload_file_rounded,
                size: 18,
              ),
              label: const Text(
                'Import questions from JSON',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminTheme.purple,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Select a JSON file containing your questions.',
            style: TextStyle(
              color: AdminTheme.textGrey,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CLASSIFICATION CARD
  // ============================================================

  Widget _buildClassificationCard() {
    return AdminCard(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminSectionTitle('Where it belongs'),

          DropdownButtonFormField<String>(
            initialValue:
                _categories.contains(_selectedCategory)
                    ? _selectedCategory
                    : _categories.first,
            decoration: AdminTheme.inputDecoration(
              label: 'Category',
              icon: Icons.category_outlined,
            ),
            style: const TextStyle(
              color: AdminTheme.ink,
              fontSize: 16,
            ),
            isExpanded: true,
            items: _categories.toSet().map((category) {
              return DropdownMenuItem<String>(
                value: category,
                child: Text(
                  category,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedCategory = value;
                  _selectedChallenge = null;
                  _challenges = [];
                });

                _loadChallenges(value);
              }
            },
            validator: (value) =>
                value == null || value.isEmpty
                    ? 'Select a category'
                    : null,
          ),

          const SizedBox(height: 16),

          if (_isLoadingChallenges)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                  color: AdminTheme.purple,
                ),
              ),
            )
          else if (_challenges.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AdminTheme.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: AdminTheme.warning,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This category has no challenges yet. '
                      'Add one from the Challenges tab first.',
                      style: TextStyle(
                        color: AdminTheme.ink,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            DropdownButtonFormField<String>(
              initialValue: _challenges.any(
                (c) => c.name == _selectedChallenge,
              )
                  ? _selectedChallenge
                  : null,
              decoration: AdminTheme.inputDecoration(
                label: 'Challenge',
                icon: Icons.extension_outlined,
              ),
              style: const TextStyle(
                color: AdminTheme.ink,
                fontSize: 16,
              ),
              isExpanded: true,
              hint: const Text('Select a challenge'),
              items: _challenges.map((challenge) {
                return DropdownMenuItem<String>(
                  value: challenge.name,
                  child: Text(
                    challenge.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (value) {
                setState(
                  () => _selectedChallenge = value,
                );
              },
              validator: (value) =>
                  value == null || value.isEmpty
                      ? 'Select a challenge'
                      : null,
            ),

          const SizedBox(height: 20),

          const Text(
            'Question type',
            style: TextStyle(
              color: AdminTheme.ink,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AdminFilterChip(
                label: 'Multiple choice',
                selected: _selectedType == 'multiple',
                onTap: () {
                  setState(
                    () => _selectedType = 'multiple',
                  );
                },
              ),
              AdminFilterChip(
                label: 'True/False',
                selected: _selectedType == 'boolean',
                onTap: () {
                  setState(
                    () => _selectedType = 'boolean',
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // QUESTION CONTENT CARD
  // ============================================================

  Widget _buildContentCard() {
    String? requiredField(String? value, String message) {
      return value == null || value.trim().isEmpty
          ? message
          : null;
    }

    InputDecoration incorrectDecoration(String label) {
      return AdminTheme.inputDecoration(
        label: label,
        icon: Icons.cancel_outlined,
        iconColor: AdminTheme.danger,
      );
    }

    return AdminCard(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminSectionTitle('Question and answers'),

          TextFormField(
            controller: _questionController,
            maxLines: 3,
            minLines: 2,
            style: const TextStyle(
              color: AdminTheme.ink,
            ),
            decoration: AdminTheme.inputDecoration(
              label: 'Question',
            ),
            validator: (value) =>
                requiredField(value, 'Enter a question'),
          ),

          const SizedBox(height: 16),

          TextFormField(
            controller: _correctAnswerController,
            style: const TextStyle(
              color: AdminTheme.ink,
            ),
            decoration: AdminTheme.inputDecoration(
              label: 'Correct answer',
              icon: Icons.check_circle_outline,
              iconColor: AdminTheme.success,
            ),
            validator: (value) =>
                requiredField(value, 'Enter the correct answer'),
          ),

          const SizedBox(height: 16),

          TextFormField(
            controller: _incorrectAnswer1Controller,
            style: const TextStyle(
              color: AdminTheme.ink,
            ),
            decoration: incorrectDecoration(
              _selectedType == 'multiple'
                  ? 'Incorrect answer 1'
                  : 'Incorrect answer',
            ),
            validator: (value) =>
                requiredField(value, 'Enter an incorrect answer'),
          ),

          if (_selectedType == 'multiple') ...[
            const SizedBox(height: 16),

            TextFormField(
              controller: _incorrectAnswer2Controller,
              style: const TextStyle(
                color: AdminTheme.ink,
              ),
              decoration: incorrectDecoration(
                'Incorrect answer 2',
              ),
              validator: (value) =>
                  requiredField(value, 'Enter an incorrect answer'),
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _incorrectAnswer3Controller,
              style: const TextStyle(
                color: AdminTheme.ink,
              ),
              decoration: incorrectDecoration(
                'Incorrect answer 3',
              ),
              validator: (value) =>
                  requiredField(value, 'Enter an incorrect answer'),
            ),
          ],
        ],
      ),
    );
  }
}
