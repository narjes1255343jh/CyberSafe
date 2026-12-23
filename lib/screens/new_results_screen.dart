
import 'package:material_ui/material_ui.dart';

import '../models/result_model.dart';
import 'admin_theme.dart';
import 'user_home_screen.dart';
import 'new_quiz_screen.dart';

class NewResultsScreen extends StatelessWidget {
  final ResultModel result;
  final bool isAdmin;

  const NewResultsScreen({
    super.key,
    required this.result,
    this.isAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    final accuracy = result.accuracy.toDouble();
    final percentage = accuracy.round();

    final IconData heroIcon;
    final Color accent;
    final String title;
    final String quote;

    if (percentage >= 80) {
      heroIcon = Icons.emoji_events_rounded;
      accent = AdminTheme.success;
      title = 'Excellent!';
      quote = "You're absolutely crushing it.";
    } else if (percentage >= 60) {
      heroIcon = Icons.military_tech_rounded;
      accent = AdminTheme.info;
      title = 'Great job!';
      quote = 'Solid performance. Keep going.';
    } else if (percentage >= 40) {
      heroIcon = Icons.stars_rounded;
      accent = AdminTheme.warning;
      title = 'Nice try!';
      quote = "You're getting there.";
    } else {
      heroIcon = Icons.psychology_rounded;
      accent = AdminTheme.danger;
      title = 'Keep practicing!';
      quote = 'Every attempt makes you stronger.';
    }

    return Scaffold(
      backgroundColor: AdminTheme.background,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Hero
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: AdminTheme.headerGradient,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(32),
                        bottomRight: Radius.circular(32),
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 32),
                        child: Column(
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                tooltip: 'Back',
                                onPressed: () => Navigator.maybePop(context),
                                icon: const Icon(
                                  Icons.arrow_back,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Container(
                              width: 96,
                              height: 96,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                heroIcon,
                                size: 52,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              quote,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Score
                            AdminCard(
                              padding: const EdgeInsets.all(22),
                              margin: const EdgeInsets.only(bottom: 24),
                              child: Column(
                                children: [
                                  Text(
                                    '$percentage%',
                                    style: TextStyle(
                                      fontSize: 56,
                                      fontWeight: FontWeight.bold,
                                      color: accent,
                                      height: 1.1,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${result.score} of ${result.totalQuestions} correct',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AdminTheme.textGrey,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: (accuracy / 100)
                                          .clamp(0.0, 1.0)
                                          .toDouble(),
                                      minHeight: 8,
                                      backgroundColor:
                                          accent.withValues(alpha: 0.12),
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                        accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const AdminSectionTitle('Answers'),

                            for (var i = 0; i < result.answers.length; i++)
                              _buildAnswerCard(i, result.answers[i]),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Actions
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: isAdmin
                  ? SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: AdminPrimaryButton(
                        label: 'Back to Results',
                        icon: Icons.arrow_back_rounded,
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => NewQuizScreen(
                                      category: result.category,
                                      type: result.type,
                                      questionCount: result.totalQuestions,
                                    ),
                                  ),
                                  (route) => route.isFirst,
                                );
                              },
                              icon: const Icon(
                                Icons.refresh_rounded,
                                size: 20,
                              ),
                              label: const Text(
                                'Try again',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AdminTheme.purple,
                                side: const BorderSide(
                                  color: AdminTheme.purple,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AdminPrimaryButton(
                            label: 'Home',
                            icon: Icons.home_rounded,
                            onPressed: () {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const UserHomeScreen(),
                                ),
                                (route) => false,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerCard(int index, AnswerDetail answer) {
    final color =
        answer.isCorrect ? AdminTheme.success : AdminTheme.danger;

    return AdminCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    answer.question,
                    style: const TextStyle(
                      color: AdminTheme.ink,
                      fontWeight: FontWeight.bold,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                answer.isCorrect
                    ? Icons.check_circle
                    : Icons.cancel,
                color: color,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'User answer: ${answer.userAnswer}',
                  style: TextStyle(
                    color: answer.isCorrect
                        ? AdminTheme.success
                        : AdminTheme.danger,
                    fontSize: 13,
                  ),
                ),
                if (!answer.isCorrect) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Correct answer: ${answer.correctAnswer}',
                    style: const TextStyle(
                      color: AdminTheme.success,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
