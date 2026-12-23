
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'user_home_screen.dart' show AppColors;

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  static const _gold = Color(0xFFE0A100);
  static const _silver = Color(0xFF9AA5B8);
  static const _bronze = Color(0xFFB87333);

  Color _rankColor(int rank) {
    switch (rank) {
      case 1:
        return _gold;
      case 2:
        return _silver;
      case 3:
        return _bronze;
      default:
        return AppColors.purple;
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, top + 20, 20, 24),
            decoration: const BoxDecoration(
              color: AppColors.purple,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.emoji_events_rounded,
                  color: Colors.white,
                  size: 45,
                ),
                SizedBox(height: 8),
                Text(
                  'Leaderboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Compete and become the best!',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('results')
                  .snapshots(),
              builder: (context, resultsSnapshot) {
                if (resultsSnapshot.hasError) {
                  return const _Message(
                    icon: Icons.error_outline_rounded,
                    text: 'Could not load quiz results.',
                  );
                }

                if (resultsSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.purple,
                    ),
                  );
                }

                final results = resultsSnapshot.data?.docs ?? [];

                if (results.isEmpty) {
                  return const _Message(
                    icon: Icons.emoji_events_outlined,
                    text: 'No scores yet.\nFinish a quiz to get on the board.',
                  );
                }

                // Calculate total score and quiz count for each user.
                final Map<String, Map<String, int>> ranking = {};

                for (final doc in results) {
                  final data = doc.data();

                  final userId = (data['userId'] ?? '').toString();
                  final score = (data['score'] as num?)?.toInt() ?? 0;

                  if (userId.isEmpty) continue;

                  ranking.putIfAbsent(
                    userId,
                    () => {
                      'score': 0,
                      'quizzes': 0,
                    },
                  );

                  ranking[userId]!['score'] =
                      ranking[userId]!['score']! + score;

                  ranking[userId]!['quizzes'] =
                      ranking[userId]!['quizzes']! + 1;
                }

                if (ranking.isEmpty) {
                  return const _Message(
                    icon: Icons.emoji_events_outlined,
                    text: 'No valid quiz results found.',
                  );
                }

                return StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .snapshots(),
                  builder: (context, usersSnapshot) {
                    if (usersSnapshot.hasError) {
                      return const _Message(
                        icon: Icons.error_outline_rounded,
                        text: 'Could not load user information.',
                      );
                    }

                    if (usersSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.purple,
                        ),
                      );
                    }

                    final users = usersSnapshot.data?.docs ?? [];

                    // Get user names using their document IDs.
                    final Map<String, String> userNames = {};

                    for (final userDoc in users) {
                      final data = userDoc.data();

                      final name = (
                        data['name'] ??
                        data['displayName'] ??
                        data['username'] ??
                        ''
                      ).toString().trim();

                      userNames[userDoc.id] =
                          name.isEmpty ? 'Anonymous' : name;
                    }

                    // Convert the ranking map into a sorted list.
                    final rankingList = ranking.entries.toList();

                    rankingList.sort((a, b) {
                      return b.value['score']!
                          .compareTo(a.value['score']!);
                    });

                    final topUsers = rankingList.take(50).toList();

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(
                        20, 20, 20, 24,
                      ),
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(bottom: 16),
                          child: Text(
                            'Top Players',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.purple,
                            ),
                          ),
                        ),

                        ...List.generate(topUsers.length, (index) {
                          final entry = topUsers[index];
                          final rank = index + 1;

                          final userId = entry.key;
                          final score = entry.value['score'] ?? 0;
                          final quizzes = entry.value['quizzes'] ?? 0;

                          final name =
                              userNames[userId] ?? 'Anonymous';

                          final color = _rankColor(rank);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: rank <= 3
                                    ? color
                                    : const Color(0xFFE3E8F2),
                                width: rank <= 3 ? 1.8 : 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.04,
                                  ),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: color,
                                  child: rank <= 3
                                      ? Icon(
                                          Icons.emoji_events_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        )
                                      : Text(
                                          '$rank',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),

                                const SizedBox(width: 14),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        '$quizzes quizzes completed',
                                        style: const TextStyle(
                                          color: AppColors.textGrey,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '$score',
                                      style: const TextStyle(
                                        color: AppColors.purple,
                                        fontSize: 21,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Text(
                                      'POINTS',
                                      style: TextStyle(
                                        color: AppColors.textGrey,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// EMPTY / ERROR MESSAGE
// ============================================================

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 60,
              color: AppColors.textGrey,
            ),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textGrey,
                fontSize: 16,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
