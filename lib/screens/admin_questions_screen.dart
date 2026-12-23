
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:file_picker/file_picker.dart' as picker;

import '../services/firestore_service.dart';
import '../models/question_model.dart';
import 'admin_theme.dart';
import 'admin_add_question_screen.dart';

class AdminQuestionsScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const AdminQuestionsScreen({
    super.key,
    this.onBackToHome,
  });

  @override
  State<AdminQuestionsScreen> createState() =>
      _AdminQuestionsScreenState();
}

class _AdminQuestionsScreenState
    extends State<AdminQuestionsScreen> {
  final FirestoreService _firestoreService =
      FirestoreService();

  List<QuestionModel> _questions = [];

  bool _isLoading = true;
  bool _isImporting = false;

  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  // LOAD QUESTIONS
  Future<void> _loadQuestions() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final questions =
          await _firestoreService.getAllQuestions();

      if (!mounted) return;

      setState(() {
        _questions = questions;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      showAdminSnack(
        context,
        'Could not load questions: $e',
        isError: true,
      );
    }
  }

  // SEARCH
  List<QuestionModel> get _filtered {
    final query = _search.trim().toLowerCase();

    if (query.isEmpty) return _questions;

    return _questions
        .where(
          (q) => q.question.toLowerCase().contains(query),
        )
        .toList();
  }

  // ADD QUESTION
  Future<void> _openAddQuestion() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminAddQuestionScreen(),
      ),
    );

    if (mounted) {
      await _loadQuestions();
    }
  }

  // CSV PARSER
  // Supports commas, quotes, escaped quotes and new lines.
  List<List<String>> _parseCsv(String content) {
    final rows = <List<String>>[];
    var row = <String>[];
    var field = StringBuffer();

    bool insideQuotes = false;

    for (int i = 0; i < content.length; i++) {
      final char = content[i];

      if (char == '"') {
        if (insideQuotes &&
            i + 1 < content.length &&
            content[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          insideQuotes = !insideQuotes;
        }
      } else if (char == ',' && !insideQuotes) {
        row.add(field.toString());
        field = StringBuffer();
      } else if ((char == '\n' || char == '\r') &&
          !insideQuotes) {
        if (char == '\r' &&
            i + 1 < content.length &&
            content[i + 1] == '\n') {
          i++;
        }

        row.add(field.toString());
        rows.add(row);

        row = <String>[];
        field = StringBuffer();
      } else {
        field.write(char);
      }
    }

    // Add last field and row.
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }

    return rows;
  }

  // IMPORT QUESTIONS FROM CSV
  Future<void> _importQuestions() async {
    if (_isImporting) return;

    try {
      // Select CSV file.
      final files = await picker.FilePicker.pickFiles(
        type: picker.FileType.custom,
        allowedExtensions: ['csv'],
      );

      // User cancelled.
      if (files.isEmpty) return;

      // Read file bytes.
      final bytes = await files.first.readAsBytes();

      var content = utf8.decode(
        bytes,
        allowMalformed: true,
      );

      // Remove UTF-8 BOM.
      content = content.replaceFirst('\uFEFF', '');

      // Parse CSV.
      final rows = _parseCsv(content);

      if (rows.length < 2) {
        throw Exception(
          'CSV file is empty or has no questions.',
        );
      }

      // Read headers.
      final headers = rows.first
          .map((e) => e.trim().toLowerCase())
          .toList();

      const requiredHeaders = [
        'category',
        'type',
        'question',
        'correct_answer',
        'incorrect_answers',
      ];

      for (final header in requiredHeaders) {
        if (!headers.contains(header)) {
          throw Exception(
            'Missing CSV column: $header',
          );
        }
      }

      // Read a value from a CSV row.
      String getValue(
        List<String> row,
        String column,
      ) {
        final index = headers.indexOf(column);

        if (index == -1 || index >= row.length) {
          return '';
        }

        return row[index].trim();
      }

      final validQuestions = <QuestionModel>[];
      final errors = <String>[];

      // Validate each row.
      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];

        if (row.isEmpty ||
            row.every((value) => value.trim().isEmpty)) {
          continue;
        }

        final category = getValue(row, 'category');

        final type = getValue(row, 'type').isEmpty
            ? 'multiple'
            : getValue(row, 'type').toLowerCase();

        final question = getValue(row, 'question');

        final correctAnswer =
            getValue(row, 'correct_answer');

        final incorrectText =
            getValue(row, 'incorrect_answers');

        final incorrectAnswers = incorrectText
            .split('|')
            .map((answer) => answer.trim())
            .where((answer) => answer.isNotEmpty)
            .toList();

        final challenge = getValue(row, 'challenge');
        final difficulty = getValue(row, 'difficulty');

        // Required fields.
        if (category.isEmpty ||
            question.isEmpty ||
            correctAnswer.isEmpty) {
          errors.add(
            'Row ${i + 1}: Category, question and correct answer are required.',
          );
          continue;
        }

        // Validate question type.
        if (type != 'multiple' && type != 'boolean') {
          errors.add(
            'Row ${i + 1}: Type must be multiple or boolean.',
          );
          continue;
        }

        // Validate multiple choice answers.
        if (type == 'multiple' &&
            incorrectAnswers.isEmpty) {
          errors.add(
            'Row ${i + 1}: Add at least one incorrect answer.',
          );
          continue;
        }

        // Validate True / False.
        if (type == 'boolean' &&
            !['true', 'false'].contains(
              correctAnswer.toLowerCase(),
            )) {
          errors.add(
            'Row ${i + 1}: Correct answer must be True or False.',
          );
          continue;
        }

        // Create question.
        validQuestions.add(
          QuestionModel(
            id: '',
            category: category,
            challenge:
                challenge.isEmpty ? null : challenge,
            type: type,
            question: question,
            correctAnswer: correctAnswer,
            incorrectAnswers:
                type == 'boolean' ? [] : incorrectAnswers,
            difficulty:
                difficulty.isEmpty ? null : difficulty,
          ),
        );
      }

      if (validQuestions.isEmpty) {
        throw Exception(
          'No valid questions found. Check your CSV file.',
        );
      }

      if (!mounted) return;

      // Confirm import.
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Confirm Import'),
            content: Text(
              '${validQuestions.length} valid questions found.\n'
              '${errors.length} invalid rows will be skipped.\n\n'
              'Do you want to import these questions?',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Import'),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      setState(() => _isImporting = true);

      // Save questions to Firestore.
      final imported =
          await _firestoreService.importQuestions(
        validQuestions,
      );

      if (!mounted) return;

      setState(() => _isImporting = false);

      await _loadQuestions();

      if (!mounted) return;

      showAdminSnack(
        context,
        '$imported questions imported successfully. '
        '${errors.length} rows skipped.',
        isSuccess: true,
      );

      // Show invalid rows in Debug Console.
      if (errors.isNotEmpty) {
        debugPrint('CSV IMPORT ERRORS:');

        for (final error in errors) {
          debugPrint(error);
        }
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _isImporting = false);

      showAdminSnack(
        context,
        'Import failed: $e',
        isError: true,
      );

      debugPrint('Import error: $e');
    }
  }

  // DELETE QUESTION
  Future<void> _deleteQuestion(
    QuestionModel question,
  ) async {
    final confirm = await showAdminConfirm(
      context,
      title: 'Delete question',
      message:
          'This question will be permanently deleted.',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirm) return;

    try {
      await _firestoreService.deleteQuestion(
        question.id,
      );

      if (!mounted) return;

      showAdminSnack(
        context,
        'Question deleted',
        isSuccess: true,
      );

      await _loadQuestions();
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Could not delete question: $e',
        isError: true,
      );
    }
  }

  // EDIT QUESTION
  Future<void> _editQuestion(
    QuestionModel question,
  ) async {
    final updated = await showDialog<QuestionModel>(
      context: context,
      builder: (_) => _EditQuestionDialog(
        question: question,
      ),
    );

    if (updated == null) return;

    try {
      await _firestoreService.updateQuestion(updated);

      if (!mounted) return;

      showAdminSnack(
        context,
        'Question updated',
        isSuccess: true,
      );

      await _loadQuestions();
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Could not update question: $e',
        isError: true,
      );
    }
  }

  // BUILD
  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AdminAppBar(
        title: 'Questions',
        onBack: widget.onBackToHome,
        actions: [
          IconButton(
            tooltip: 'Import Questions',
            onPressed:
                _isImporting ? null : _importQuestions,
            icon: const Icon(Icons.upload_file_rounded),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadQuestions,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton:
          FloatingActionButton.extended(
        onPressed:
            _isImporting ? null : _openAddQuestion,
        backgroundColor: AdminTheme.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New question'),
      ),
      body: _isImporting
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    color: AdminTheme.purple,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Importing questions...',
                    style: TextStyle(
                      color: AdminTheme.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          : _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AdminTheme.purple,
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding:
                          const EdgeInsets.fromLTRB(
                        16, 16, 16, 8,
                      ),
                      child: AdminSearchField(
                        hint: 'Search questions',
                        onChanged: (value) {
                          setState(() {
                            _search = value;
                          });
                        },
                      ),
                    ),
                    Padding(
                      padding:
                          const EdgeInsets.fromLTRB(
                        20, 4, 20, 4,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${filtered.length} of ${_questions.length} questions',
                          style: const TextStyle(
                            color: AdminTheme.textGrey,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? AdminEmptyState(
                              icon: Icons.quiz_outlined,
                              title: _questions.isEmpty
                                  ? 'No questions yet'
                                  : 'No matching questions',
                              message: _questions.isEmpty
                                  ? 'Add your first question or import a CSV file.'
                                  : 'Try another search.',
                            )
                          : RefreshIndicator(
                              onRefresh: _loadQuestions,
                              color: AdminTheme.purple,
                              child: ListView.builder(
                                padding:
                                    const EdgeInsets.fromLTRB(
                                  16, 8, 16, 96,
                                ),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  return _buildQuestionCard(
                                    filtered[index],
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
    );
  }

  // QUESTION CARD
  Widget _buildQuestionCard(
    QuestionModel question,
  ) {
    return AdminCard(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.only(top: 4),
                  child: Text(
                    question.question,
                    style: const TextStyle(
                      color: AdminTheme.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Actions',
                icon: const Icon(
                  Icons.more_vert,
                  color: AdminTheme.textGrey,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    _editQuestion(question);
                  } else if (value == 'delete') {
                    _deleteQuestion(question);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: TextStyle(
                        color: AdminTheme.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AdminChip(
                label: question.category,
                color: AdminTheme.purple,
              ),
              AdminChip(
                label: question.type == 'multiple'
                    ? 'Multiple choice'
                    : 'True/False',
                color: AdminTheme.info,
              ),
              if (question.difficulty != null &&
                  question.difficulty!.isNotEmpty)
                AdminChip(
                  label: question.difficulty!,
                  color: AdminTheme.warning,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.check_circle,
                size: 18,
                color: AdminTheme.success,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  question.correctAnswer,
                  style: const TextStyle(
                    color: AdminTheme.textGrey,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// EDIT QUESTION DIALOG
class _EditQuestionDialog extends StatefulWidget {
  final QuestionModel question;

  const _EditQuestionDialog({
    required this.question,
  });

  @override
  State<_EditQuestionDialog> createState() =>
      _EditQuestionDialogState();
}

class _EditQuestionDialogState
    extends State<_EditQuestionDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _questionController;
  late final TextEditingController _correctController;

  late final List<TextEditingController>
      _incorrectControllers;

  @override
  void initState() {
    super.initState();

    final q = widget.question;

    _questionController =
        TextEditingController(text: q.question);

    _correctController =
        TextEditingController(text: q.correctAnswer);

    final incorrect = q.incorrectAnswers.isEmpty
        ? <String>['']
        : q.incorrectAnswers;

    _incorrectControllers = incorrect
        .map(
          (answer) =>
              TextEditingController(text: answer),
        )
        .toList();
  }

  @override
  void dispose() {
    _questionController.dispose();
    _correctController.dispose();

    for (final controller in _incorrectControllers) {
      controller.dispose();
    }

    super.dispose();
  }

  String? _required(
    String? value,
    String message,
  ) {
    return value == null || value.trim().isEmpty
        ? message
        : null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final q = widget.question;

    Navigator.pop(
      context,
      QuestionModel(
        id: q.id,
        category: q.category,
        challenge: q.challenge,
        type: q.type,
        question: _questionController.text.trim(),
        correctAnswer: _correctController.text.trim(),
        incorrectAnswers: _incorrectControllers
            .map(
              (controller) =>
                  controller.text.trim(),
            )
            .where((answer) => answer.isNotEmpty)
            .toList(),
        difficulty: q.difficulty,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: const Text(
        'Edit question',
        style: TextStyle(
          color: AdminTheme.ink,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 4),
                TextFormField(
                  controller: _questionController,
                  maxLines: 3,
                  minLines: 2,
                  decoration:
                      AdminTheme.inputDecoration(
                    label: 'Question',
                  ),
                  validator: (v) => _required(
                    v,
                    'Enter a question',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _correctController,
                  decoration:
                      AdminTheme.inputDecoration(
                    label: 'Correct answer',
                    icon: Icons.check_circle_outline,
                    iconColor: AdminTheme.success,
                  ),
                  validator: (v) => _required(
                    v,
                    'Enter the correct answer',
                  ),
                ),
                for (var i = 0;
                    i < _incorrectControllers.length;
                    i++) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller:
                        _incorrectControllers[i],
                    decoration:
                        AdminTheme.inputDecoration(
                      label:
                          _incorrectControllers.length == 1
                              ? 'Incorrect answer'
                              : 'Incorrect answer ${i + 1}',
                      icon: Icons.cancel_outlined,
                      iconColor: AdminTheme.danger,
                    ),
                    validator: (v) {
                      if (widget.question.type == 'boolean') {
                        return null;
                      }

                      return _required(
                        v,
                        'Enter an incorrect answer',
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(
              color: AdminTheme.textGrey,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminTheme.purple,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Save changes'),
        ),
      ],
    );
  }
}
