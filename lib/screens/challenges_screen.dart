import 'package:material_ui/material_ui.dart';

import '../models/challenge_model.dart';
import '../services/firestore_service.dart';
import 'admin_theme.dart';
import 'category_visuals.dart';
import 'config_screen.dart';

class ChallengesScreen extends StatefulWidget {
  final String category;
  final Color categoryColor;

  const ChallengesScreen({
    super.key,
    required this.category,
    required this.categoryColor,
  });

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  // Created once so the list is not reloaded on every rebuild.
  late Future<List<ChallengeModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _firestoreService.getChallenges(widget.category);
  }

  void _retry() {
    setState(() {
      _future = _firestoreService.getChallenges(widget.category);
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.categoryColor;

    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AdminAppBar(title: widget.category),
      body: FutureBuilder<List<ChallengeModel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: color));
          }

          if (snapshot.hasError) {
            return AdminEmptyState(
              icon: Icons.error_outline,
              title: 'Could not load challenges',
              message: 'Check your connection and try again.',
              actionLabel: 'Retry',
              actionIcon: Icons.refresh,
              onAction: _retry,
            );
          }

          final challenges = snapshot.data ?? [];

          if (challenges.isEmpty) {
            return const AdminEmptyState(
              icon: Icons.flag_outlined,
              title: 'No challenges yet',
              message: 'This category has no challenges available.',
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Category summary
              AdminCard(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    AdminIconBadge(
                      icon: CategoryVisuals.icon(widget.category),
                      color: color,
                      size: 54,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Choose a challenge',
                            style: TextStyle(
                              color: AdminTheme.ink,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${challenges.length} available',
                            style: const TextStyle(
                              color: AdminTheme.textGrey,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              for (final challenge in challenges)
                _buildChallengeCard(challenge, color),
            ],
          );
        },
      ),
    );
  }

  Widget _buildChallengeCard(ChallengeModel challenge, Color color) {
    final description = challenge.description?.trim() ?? '';

    return AdminCard(
      padding: const EdgeInsets.all(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ConfigScreen(
              category: widget.category,
              categoryName: widget.category,
              categoryColor: color,
              challenge: challenge.name,
            ),
          ),
        );
      },
      child: Row(
        children: [
          AdminIconBadge(icon: Icons.flag_rounded, color: color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  challenge.name,
                  style: const TextStyle(
                    color: AdminTheme.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: AdminTheme.textGrey,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: color),
        ],
      ),
    );
  }
}