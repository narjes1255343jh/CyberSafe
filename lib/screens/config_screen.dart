import 'package:material_ui/material_ui.dart';

import 'admin_theme.dart';
import 'category_visuals.dart';
import 'new_quiz_screen.dart';

class ConfigScreen extends StatefulWidget {
  final String category;
  final String? categoryName;
  final Color? categoryColor;
  final String? challenge;

  const ConfigScreen({
    super.key,
    required this.category,
    this.categoryName,
    this.categoryColor,
    this.challenge,
  });

  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  int amount = 10;
  String type = 'multiple';

  void _startQuiz() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NewQuizScreen(
          category: widget.category,
          type: type,
          questionCount: amount,
          challenge: widget.challenge,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.categoryName ?? widget.category;
    final accent = widget.categoryColor ?? CategoryVisuals.color(displayName);

    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: const AdminAppBar(title: 'Quiz settings'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // What you are about to play
                  AdminCard(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(22),
                    child: Row(
                      children: [
                        AdminIconBadge(
                          icon: CategoryVisuals.icon(displayName),
                          color: accent,
                          size: 60,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(
                                  color: AdminTheme.ink,
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (widget.challenge != null) ...[
                                const SizedBox(height: 6),
                                AdminChip(
                                  label: widget.challenge!,
                                  color: accent,
                                  icon: Icons.flag_rounded,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Number of questions
                  AdminCard(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Number of questions',
                                style: TextStyle(
                                  color: AdminTheme.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$amount',
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SliderTheme(
                          data: SliderThemeData(
                            activeTrackColor: accent,
                            inactiveTrackColor:
                                accent.withValues(alpha: 0.18),
                            thumbColor: accent,
                            overlayColor: accent.withValues(alpha: 0.15),
                            trackHeight: 6,
                          ),
                          child: Slider(
                            min: 1,
                            max: 10,
                            divisions: 9,
                            value: amount.toDouble(),
                            label: amount.toString(),
                            onChanged: (value) {
                              setState(() => amount = value.round());
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Question type
                  AdminCard(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Question type',
                          style: TextStyle(
                            color: AdminTheme.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            AdminFilterChip(
                              label: 'Multiple choice',
                              selected: type == 'multiple',
                              color: accent,
                              onTap: () => setState(() => type = 'multiple'),
                            ),
                            AdminFilterChip(
                              label: 'True / False',
                              selected: type == 'boolean',
                              color: accent,
                              onTap: () => setState(() => type = 'boolean'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Timer reminder
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 18,
                          color: AdminTheme.textGrey,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'You have 15 seconds to answer each question.',
                            style: TextStyle(
                              color: AdminTheme.textGrey,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  AdminPrimaryButton(
                    label: 'Start quiz',
                    icon: Icons.play_arrow_rounded,
                    color: accent,
                    onPressed: _startQuiz,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}