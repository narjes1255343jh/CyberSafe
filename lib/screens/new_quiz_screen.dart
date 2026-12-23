import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../models/question_model.dart';
import '../models/result_model.dart';
import 'admin_theme.dart';
import 'new_results_screen.dart';

class NewQuizScreen extends StatefulWidget {
  final String category;
  final String type;
  final int questionCount;
  final String? challenge;

  const NewQuizScreen({
    super.key,
    required this.category,
    required this.type,
    this.questionCount = 10,
    this.challenge,
  });

  @override
  State<NewQuizScreen> createState() => _NewQuizScreenState();
}

class _NewQuizScreenState extends State<NewQuizScreen> {
  static const int _secondsPerQuestion = 15;

  final FirestoreService _firestoreService = FirestoreService();

  List<QuestionModel> _questions = [];
  bool _isLoading = true;

  int _currentQuestionIndex = 0;
  String? _selectedAnswer;
  bool _answered = false;

  final List<AnswerDetail> _answerDetails = [];

  List<String> _currentAnswers = [];

  Timer? _timer;
  int _secondsRemaining = _secondsPerQuestion;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ============================================================
  // LOAD QUESTIONS
  // ============================================================

  Future<void> _loadQuestions() async {
    try {
      final questions = await _firestoreService.getQuestions(
        category: widget.category,
        type: widget.type,
        challenge: widget.challenge,
        limit: widget.questionCount,
      );

      if (!mounted) return;

      if (questions.isEmpty) {
        showAdminSnack(
          context,
          widget.challenge != null
              ? 'No questions available for ${widget.challenge}'
              : 'No questions available for this category',
          isError: true,
        );

        Navigator.pop(context);
        return;
      }

      setState(() {
        _questions = questions;
        _currentAnswers = questions[0].getAllAnswers();
        _isLoading = false;
      });

      _startTimer();
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(context, 'Could not load questions: $e', isError: true);
      Navigator.pop(context);
    }
  }

  // ============================================================
  // TIMER
  // ============================================================

  void _startTimer() {
    _timer?.cancel();
    _secondsRemaining = _secondsPerQuestion;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        if (mounted) {
          setState(() => _secondsRemaining--);
        }
      } else {
        _handleTimeout();
      }
    });
  }

  void _handleTimeout() {
    if (_answered) return;

    _timer?.cancel();

    final question = _questions[_currentQuestionIndex];

    _answerDetails.add(
      AnswerDetail(
        question: question.question,
        userAnswer: '(No answer)',
        correctAnswer: question.correctAnswer,
        isCorrect: false,
      ),
    );

    setState(() => _answered = true);

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) _nextQuestion();
    });
  }

  // ============================================================
  // ANSWERS
  // ============================================================

  void _selectAnswer(String answer) {
    if (_answered) return;

    _timer?.cancel();

    final question = _questions[_currentQuestionIndex];
    final isCorrect = answer == question.correctAnswer;

    _answerDetails.add(
      AnswerDetail(
        question: question.question,
        userAnswer: answer,
        correctAnswer: question.correctAnswer,
        isCorrect: isCorrect,
      ),
    );

    setState(() {
      _selectedAnswer = answer;
      _answered = true;
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) _nextQuestion();
    });
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _currentAnswers = _questions[_currentQuestionIndex].getAllAnswers();
        _selectedAnswer = null;
        _answered = false;
      });

      _startTimer();
    } else {
      _finishQuiz();
    }
  }

  // ============================================================
  // FINISH QUIZ
  // ============================================================

  Future<void> _finishQuiz() async {
    _timer?.cancel();

    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.uid ?? '';

    final score = _answerDetails.where((a) => a.isCorrect).length;
    final accuracy = (score / _questions.length) * 100;

    final result = ResultModel(
      id: '',
      userId: userId,
      category: widget.category,
      type: widget.type,
      score: score,
      totalQuestions: _questions.length,
      accuracy: accuracy,
      timestamp: DateTime.now(),
      answers: _answerDetails,
    );

    String? saveError;

    if (userId.isNotEmpty) {
      try {
        await _firestoreService.saveResult(result);
      } catch (e) {
        saveError = e.toString();
      }
    } else {
      saveError = 'No logged-in user';
    }

    if (!mounted) return;

    if (saveError != null) {
      showAdminSnack(context, 'Result not saved: $saveError', isError: true);
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => NewResultsScreen(result: result)),
    );
  }

  // ============================================================
  // QUIT
  // ============================================================

  Future<void> _confirmQuit() async {
    final shouldQuit = await showAdminConfirm(
      context,
      title: 'Quit quiz?',
      message: 'Your progress will be lost if you quit now.',
      confirmLabel: 'Quit',
      destructive: true,
    );

    if (shouldQuit && mounted) Navigator.pop(context);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AdminTheme.background,
        body: Center(
          child: CircularProgressIndicator(color: AdminTheme.purple),
        ),
      );
    }

    final question = _questions[_currentQuestionIndex];
    final progress = (_currentQuestionIndex + 1) / _questions.length;
    final lowTime = _secondsRemaining <= 5 && !_answered;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _confirmQuit();
      },
      child: Scaffold(
        backgroundColor: AdminTheme.background,
        body: Column(
          children: [
            // Header: progress and timer
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: AdminTheme.headerGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 20),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Quit quiz',
                                onPressed: _confirmQuit,
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: lowTime
                                      ? AdminTheme.danger
                                      : Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.timer_outlined,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${_secondsRemaining}s',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.25),
                                valueColor:
                                    const AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Question and answers
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            AdminChip(
                              label: widget.category,
                              color: AdminTheme.purple,
                            ),
                            if (widget.challenge != null)
                              AdminChip(
                                label: widget.challenge!,
                                color: AdminTheme.info,
                                icon: Icons.flag_rounded,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AdminCard(
                          margin: const EdgeInsets.only(bottom: 20),
                          padding: const EdgeInsets.all(22),
                          child: SizedBox(
                            width: double.infinity,
                            child: Text(
                              question.question,
                              style: const TextStyle(
                                color: AdminTheme.ink,
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ),
                        for (var i = 0; i < _currentAnswers.length; i++)
                          _buildAnswerTile(
                            index: i,
                            answer: _currentAnswers[i],
                            correctAnswer: question.correctAnswer,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswerTile({
    required int index,
    required String answer,
    required String correctAnswer,
  }) {
    final isCorrect = answer == correctAnswer;
    final isSelected = answer == _selectedAnswer;

    Color border = AdminTheme.line;
    Color fill = Colors.white;
    Color accent = AdminTheme.purple;
    IconData? trailing;

    if (_answered) {
      if (isCorrect) {
        border = AdminTheme.success;
        fill = AdminTheme.success.withValues(alpha: 0.10);
        accent = AdminTheme.success;
        trailing = Icons.check_circle;
      } else if (isSelected) {
        border = AdminTheme.danger;
        fill = AdminTheme.danger.withValues(alpha: 0.10);
        accent = AdminTheme.danger;
        trailing = Icons.cancel;
      } else {
        accent = AdminTheme.textGrey;
      }
    }

    final letter = String.fromCharCode(65 + index);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: _answered && !isCorrect && !isSelected ? 0.55 : 1,
        child: Material(
          color: fill,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _answered ? null : () => _selectAnswer(answer),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        letter,
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      answer,
                      style: const TextStyle(
                        color: AdminTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    Icon(trailing, color: accent),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}