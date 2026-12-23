
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../services/firestore_service.dart';
import '../models/result_model.dart';
import 'admin_theme.dart';
import 'new_results_screen.dart';

class AdminResultsScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const AdminResultsScreen({
    super.key,
    this.onBackToHome,
  });

  @override
  State<AdminResultsScreen> createState() => _AdminResultsScreenState();
}

class _AdminResultsScreenState extends State<AdminResultsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final DateFormat _dateFormat = DateFormat('MMM dd, yyyy HH:mm');

  List<ResultModel> _results = [];
  final Map<String, String> _userNames = {};

  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final results = await _firestoreService.getAllResults();

      final userIds = results.map((r) => r.userId).toSet();

      final entries = await Future.wait(
        userIds.map(
          (id) async => MapEntry(
            id,
            await _firestoreService.getUserName(id),
          ),
        ),
      );

      if (!mounted) return;

      _userNames
        ..clear()
        ..addAll(Map.fromEntries(entries));

      setState(() {
        _results = results;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      showAdminSnack(
        context,
        'Could not load results: $e',
        isError: true,
      );
    }
  }

  List<ResultModel> get _filteredResults {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) return _results;

    return _results.where((result) {
      final userName =
          (_userNames[result.userId] ?? '').toLowerCase();

      final category = result.category.toLowerCase();

      return userName.contains(query) ||
          category.contains(query);
    }).toList();
  }

  Color _accuracyColor(double accuracy) {
    if (accuracy >= 80) return AdminTheme.success;
    if (accuracy >= 60) return AdminTheme.info;
    if (accuracy >= 40) return AdminTheme.warning;
    return AdminTheme.danger;
  }

  double get _averageAccuracy {
    if (_results.isEmpty) return 0;

    final total = _results.fold<double>(
      0,
      (sum, result) => sum + result.accuracy,
    );

    return total / _results.length;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredResults;

    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AdminAppBar(
        title: 'Results',
        onBack: widget.onBackToHome,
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
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: AdminSearchField(
                    hint: 'Search by user or category',
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                    },
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? AdminEmptyState(
                          icon: Icons.analytics_outlined,
                          title: _searchQuery.isEmpty
                              ? 'No results yet'
                              : 'No matching results',
                          message: _searchQuery.isEmpty
                              ? 'Results appear here once users finish a quiz.'
                              : 'Try another name or category.',
                        )
                      : RefreshIndicator(
                          onRefresh: _loadResults,
                          color: AdminTheme.purple,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(
                              16,
                              8,
                              16,
                              24,
                            ),
                            children: [
                              if (_searchQuery.trim().isEmpty)
                                _buildSummary(),
                              const SizedBox(height: 4),
                              for (final result in filtered)
                                _buildResultCard(result),
                            ],
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildSummary() {
    final average = _averageAccuracy;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(
        vertical: 20,
        horizontal: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AdminTheme.softShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryItem(
              Icons.fact_check_outlined,
              'Quizzes taken',
              '${_results.length}',
              AdminTheme.purple,
            ),
          ),
          Container(
            width: 1,
            height: 44,
            color: Colors.grey.shade200,
          ),
          Expanded(
            child: _summaryItem(
              Icons.percent_rounded,
              'Average accuracy',
              '${average.round()}%',
              _accuracyColor(average),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AdminTheme.textGrey,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildResultCard(ResultModel result) {
    final userName = _userNames[result.userId] ?? 'Unknown';

    final initial = userName.trim().isEmpty
        ? '?'
        : userName.trim()[0].toUpperCase();

    final accuracy = result.accuracy.toDouble();
    final color = _accuracyColor(accuracy);
    final isMultiple = result.type == 'multiple';

    return AdminCard(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => NewResultsScreen(
              result: result,
              isAdmin: true,
            ),
          ),
        );
      },
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AdminTheme.purpleSoft,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AdminTheme.purple,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AdminTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      result.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AdminTheme.textGrey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${accuracy.round()}%',
                    style: TextStyle(
                      color: color,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${result.score}/${result.totalQuestions}',
                    style: const TextStyle(
                      color: AdminTheme.textGrey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (accuracy / 100)
                  .clamp(0.0, 1.0)
                  .toDouble(),
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              AdminChip(
                label: isMultiple
                    ? 'Multiple choice'
                    : 'True/False',
                color: isMultiple
                    ? AdminTheme.info
                    : AdminTheme.success,
              ),
              const Spacer(),
              const Icon(
                Icons.schedule,
                size: 14,
                color: AdminTheme.textGrey,
              ),
              const SizedBox(width: 4),
              Text(
                _dateFormat.format(result.timestamp),
                style: const TextStyle(
                  color: AdminTheme.textGrey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
