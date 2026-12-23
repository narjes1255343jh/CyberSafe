
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../models/result_model.dart';
import 'admin_theme.dart';
import 'new_results_screen.dart';

class QuizHistoryScreen extends StatefulWidget {
  const QuizHistoryScreen({super.key});

  @override
  State<QuizHistoryScreen> createState() => _QuizHistoryScreenState();
}

class _QuizHistoryScreenState extends State<QuizHistoryScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final DateFormat _dateFormat = DateFormat('MMM dd, yyyy HH:mm');

  List<ResultModel> _results = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadResults();
    });
  }

  Future<void> _loadResults() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = context.read<AuthProvider>().user;

      if (user == null) {
        throw Exception('No authenticated user. Please sign in again.');
      }

      final results = await _firestoreService.getUserResults(user.uid);

      if (!mounted) return;

      setState(() {
        _results = results;
        _isLoading = false;
      });

      debugPrint(
        'Quiz History: ${results.length} results for UID: ${user.uid}',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });

      debugPrint('Quiz History error: $e');
    }
  }

  Color _accuracyColor(double accuracy) {
    if (accuracy >= 80) return AdminTheme.success;
    if (accuracy >= 60) return AdminTheme.info;
    if (accuracy >= 40) return AdminTheme.warning;
    return AdminTheme.danger;
  }

  double get _average {
    if (_results.isEmpty) return 0;

    final total = _results.fold<double>(
      0,
      (sum, result) => sum + result.accuracy,
    );

    return total / _results.length;
  }

  double get _best {
    if (_results.isEmpty) return 0;

    return _results
        .map((result) => result.accuracy)
        .reduce((a, b) => a > b ? a : b);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AdminAppBar(
        title: 'Quiz history',
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadResults,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AdminTheme.purple,
              ),
            )
          : _errorMessage != null
              ? _buildError()
              : _results.isEmpty
                  ? _buildEmpty()
                  : RefreshIndicator(
                      onRefresh: _loadResults,
                      color: AdminTheme.purple,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 800),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            children: [
                              _buildSummary(),
                              const SizedBox(height: 8),
                              for (final result in _results)
                                _buildResultCard(result),
                            ],
                          ),
                        ),
                      ),
                    ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AdminTheme.danger,
              size: 48,
            ),
            const SizedBox(height: 12),
            const Text(
              'Could not load quiz history',
              style: TextStyle(
                color: AdminTheme.ink,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AdminTheme.textGrey,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadResults,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return RefreshIndicator(
      onRefresh: _loadResults,
      color: AdminTheme.purple,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 150),
          AdminEmptyState(
            icon: Icons.history,
            title: 'No quiz history yet',
            message: 'Take a quiz and your results will show up here.',
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    Widget item(String label, String value, Color color) {
      return Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AdminTheme.textGrey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(
        vertical: 18,
        horizontal: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AdminTheme.softShadow,
      ),
      child: Row(
        children: [
          item('Quizzes', '${_results.length}', AdminTheme.purple),
          Container(width: 1, height: 40, color: Colors.grey.shade200),
          item('Average', '${_average.round()}%', _accuracyColor(_average)),
          Container(width: 1, height: 40, color: Colors.grey.shade200),
          item('Best', '${_best.round()}%', _accuracyColor(_best)),
        ],
      ),
    );
  }

  Widget _buildResultCard(ResultModel result) {
    final accuracy = result.accuracy;
    final color = _accuracyColor(accuracy);
    final isMultiple = result.type == 'multiple';

    return AdminCard(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => NewResultsScreen(result: result),
          ),
        );
      },
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
              border: Border.all(color: color, width: 2.5),
            ),
            child: Center(
              child: Text(
                '${accuracy.round()}%',
                style: TextStyle(
                  color: color,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AdminTheme.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    AdminChip(
                      label:
                          '${result.score}/${result.totalQuestions} correct',
                      color: color,
                    ),
                    AdminChip(
                      label: isMultiple ? 'Multiple choice' : 'True/False',
                      color: AdminTheme.info,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _dateFormat.format(result.timestamp),
                  style: const TextStyle(
                    color: AdminTheme.textGrey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AdminTheme.textGrey,
          ),
        ],
      ),
    );
  }
}
