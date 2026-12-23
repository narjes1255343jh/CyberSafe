
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'admin_theme.dart';
import 'category_visuals.dart';
import 'categories_screen.dart';
import 'challenges_screen.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';
import 'cyber_tips_screen.dart';
import 'quiz_history_screen.dart';
import 'report_problem_screen.dart';
import 'auth_screen.dart';

/// Kept for compatibility with files that still import it.
class AppColors {
  static const purple = Color(0xFF6554A8);
  static const purpleLight = Color(0xFF8174BD);
  static const background = Color(0xFFF1F5F9);
  static const border = Color(0xFF9AA5B8);
  static const textGrey = Color(0xFF7C8594);
}

void _push(BuildContext context, Widget page) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => page),
  );
}

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  int _index = 0;

  void _selectTab(int index) {
    setState(() => _index = index);
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Log out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminTheme.purple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true) return;

    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const AuthScreen(),
        ),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not log out: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      drawer: _buildDrawer(),
      body: IndexedStack(
        index: _index,
        children: [
          _HomeTab(onLogout: _confirmLogout),
          const LeaderboardScreen(),
          const ProfileScreen(),
          const CyberTipsScreen(isTab: true),
        ],
      ),
      bottomNavigationBar: Container(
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
        child: BottomNavigationBar(
          currentIndex: _index,
          onTap: _selectTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AdminTheme.purple,
          unselectedItemColor: AdminTheme.textGrey,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_outlined),
              activeIcon: Icon(Icons.emoji_events_rounded),
              label: 'Leaderboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.lightbulb_outline_rounded),
              activeIcon: Icon(Icons.lightbulb_rounded),
              label: 'Tips',
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DRAWER
  // ============================================================

  Widget _buildDrawer() {
    final userModel = Provider.of<AuthProvider>(context).userModel;

    final name = userModel?.name.trim().isNotEmpty == true
        ? userModel!.name
        : 'CyberSafe';

    final email = userModel?.email ?? 'Stay safe. Stay aware.';

    Widget tab(IconData icon, String label, int index) {
      final selected = _index == index;

      return _drawerTile(
        icon: icon,
        label: label,
        selected: selected,
        onTap: () {
          _selectTab(index);
          Navigator.pop(context);
        },
      );
    }

    Widget page(IconData icon, String label, Widget screen) {
      return _drawerTile(
        icon: icon,
        label: label,
        onTap: () {
          Navigator.pop(context);
          _push(context, screen);
        },
      );
    }

    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              24,
              MediaQuery.of(context).padding.top + 24,
              24,
              24,
            ),
            decoration: const BoxDecoration(
              gradient: AdminTheme.headerGradient,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 12,
              ),
              children: [
                tab(Icons.home_rounded, 'Home', 0),
                tab(Icons.emoji_events_rounded, 'Leaderboard', 1),
                tab(Icons.person_rounded, 'Profile', 2),
                tab(Icons.lightbulb_rounded, 'Cyber tips', 3),

                const Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 8,
                  ),
                  child: Divider(),
                ),

                page(
                  Icons.report_problem_rounded,
                  'Report a problem',
                  const ReportProblemScreen(),
                ),
                page(
                  Icons.category_rounded,
                  'Categories',
                  const CategoriesScreen(),
                ),
                page(
                  Icons.history_rounded,
                  'Quiz history',
                  const QuizHistoryScreen(),
                ),
               
              ],
            ),
          ),

          const Divider(height: 1),

          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: _drawerTile(
              icon: Icons.logout_rounded,
              label: 'Log out',
              onTap: () {
                Navigator.pop(context);
                _confirmLogout();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        onTap: onTap,
        selected: selected,
        selectedTileColor: AdminTheme.purpleSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        leading: Icon(
          icon,
          color: selected
              ? AdminTheme.purple
              : AdminTheme.textGrey,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: selected
                ? AdminTheme.purple
                : AdminTheme.ink,
            fontWeight: selected
                ? FontWeight.bold
                : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HOME TAB
// ============================================================

class _HomeTab extends StatelessWidget {
  const _HomeTab({
    required this.onLogout,
  });

  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;

    final userName = Provider.of<AuthProvider>(
      context,
    ).userModel?.name.trim();

    final greeting = userName == null || userName.isEmpty
        ? 'Hello!'
        : 'Hello, $userName';

   

    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(
            height: top + 215,
            child: Stack(
              children: [
                Container(
                  height: top + 175,
                  decoration: const BoxDecoration(
                    gradient: AdminTheme.headerGradient,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                ),

                Padding(
                  padding: EdgeInsets.only(
                    top: top + 8,
                    left: 8,
                    right: 8,
                  ),
                  child: Row(
                    children: [
                      Builder(
                        builder: (drawerContext) => IconButton(
                          tooltip: 'Menu',
                          onPressed: () {
                            Scaffold.of(drawerContext).openDrawer();
                          },
                          icon: const Icon(
                            Icons.menu_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greeting,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Ready for a quiz?',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),

                     

                      // Logout button in Home header
                      IconButton(
                        tooltip: 'Log out',
                        onPressed: onLogout,
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                          size: 25,
                        ),
                      ),
                    ],
                  ),
                ),

                Positioned(
                  left: 20,
                  right: 20,
                  top: top + 82,
                  child: const _StatsCard(),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Categories',
                        style: TextStyle(
                          color: AdminTheme.ink,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _push(context, const CategoriesScreen());
                      },
                      child: const Text(
                        'See all',
                        style: TextStyle(
                          color: AdminTheme.purple,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                const _FirebaseCategoriesList(),

                const SizedBox(height: 22),

                _QuickQuizCard(
                  onTap: () {
                    _push(context, const CategoriesScreen());
                  },
                ),

                const SizedBox(height: 14),

                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _ShortcutCard(
                          icon: Icons.lightbulb_rounded,
                          color: AdminTheme.warning,
                          title: 'Cyber tips',
                          subtitle: 'Habits that keep you protected',
                          onTap: () {
                            _push(context, const CyberTipsScreen());
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ShortcutCard(
                          icon: Icons.history_rounded,
                          color: AdminTheme.info,
                          title: 'Quiz history',
                          subtitle: 'Review your past results',
                          onTap: () {
                            _push(context, const QuizHistoryScreen());
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Report a problem card
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      _push(
                        context,
                        const ReportProblemScreen(),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AdminTheme.purple.withValues(
                            alpha: 0.15,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AdminTheme.purple.withValues(
                                alpha: 0.10,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.report_problem_rounded,
                              color: AdminTheme.purple,
                              size: 25,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Report a problem',
                                  style: TextStyle(
                                    color: AdminTheme.ink,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Tell us if something is not working',
                                  style: TextStyle(
                                    color: AdminTheme.textGrey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: AdminTheme.purple,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CATEGORIES - ALL FIRESTORE CATEGORIES
// ============================================================

class _FirebaseCategoriesList extends StatelessWidget {
  const _FirebaseCategoriesList();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('categories')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 130,
            child: Center(
              child: CircularProgressIndicator(
                color: AdminTheme.purple,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return const SizedBox(
            height: 130,
            child: Center(
              child: Text(
                'Could not load categories',
                style: TextStyle(
                  color: AdminTheme.textGrey,
                ),
              ),
            ),
          );
        }

        final docs = [...(snapshot.data?.docs ?? [])];

        // Sort by displayOrder
        docs.sort((a, b) {
          final orderA =
              (a.data()['displayOrder'] as num?)?.toInt() ?? 9999;

          final orderB =
              (b.data()['displayOrder'] as num?)?.toInt() ?? 9999;

          return orderA.compareTo(orderB);
        });

        // Read every category, not only official categories
        final categories = <String>[];
        final seen = <String>{};

        for (final doc in docs) {
          final name = (doc.data()['name'] ?? '').toString().trim();

          if (name.isNotEmpty && seen.add(name.toLowerCase())) {
            categories.add(name);
          }
        }

        if (categories.isEmpty) {
          return const SizedBox(
            height: 130,
            child: Center(
              child: Text(
                'No categories yet',
                style: TextStyle(
                  color: AdminTheme.textGrey,
                ),
              ),
            ),
          );
        }

        return SizedBox(
          height: 132,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final color = CategoryVisuals.color(category);

              return _CategoryTile(
                icon: CategoryVisuals.icon(category),
                label: category,
                color: color,
                onTap: () {
                  _push(
                    context,
                    ChallengesScreen(
                      category: category,
                      categoryColor: color,
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: AdminCard(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 14,
        ),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AdminIconBadge(
              icon: icon,
              color: color,
              size: 52,
            ),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AdminTheme.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// STATISTICS
// ============================================================

class _StatsCard extends StatelessWidget {
  const _StatsCard();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _buildStats(0, 0, 0);
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('results')
          .where('userId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _buildStats(0, 0, 0);
        }

        int points = 0;
        int trophies = 0;

        final quizzes = snapshot.data!.docs.length;

        for (final doc in snapshot.data!.docs) {
          final data = doc.data();

          final score =
              (data['score'] as num?)?.toInt() ?? 0;

          final total =
              (data['totalQuestions'] as num?)?.toInt() ?? 0;

          points += score;

          if (total > 0 && score == total) {
            trophies++;
          }
        }

        return _buildStats(points, quizzes, trophies);
      },
    );
  }

  Widget _buildStats(
    int points,
    int quizzes,
    int trophies,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AdminTheme.softShadow,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _Stat(
                icon: Icons.star_rounded,
                label: 'Points',
                value: points,
              ),
            ),
            VerticalDivider(
              color: Colors.grey.shade200,
              width: 1,
            ),
            Expanded(
              child: _Stat(
                icon: Icons.quiz_rounded,
                label: 'Quizzes',
                value: quizzes,
              ),
            ),
            VerticalDivider(
              color: Colors.grey.shade200,
              width: 1,
            ),
            Expanded(
              child: _Stat(
                icon: Icons.emoji_events_rounded,
                label: 'Trophies',
                value: trophies,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          icon,
          color: AdminTheme.purple,
          size: 26,
        ),
        const SizedBox(height: 6),
        Text(
          '$value',
          style: const TextStyle(
            color: AdminTheme.ink,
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
    );
  }
}

// ============================================================
// CARDS
// ============================================================

class _QuickQuizCard extends StatelessWidget {
  const _QuickQuizCard({
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            gradient: AdminTheme.headerGradient,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.sports_esports_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Test your cyber knowledge',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Pick a category and start a quiz',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      margin: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminIconBadge(
            icon: icon,
            color: color,
            size: 46,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: AdminTheme.ink,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AdminTheme.textGrey,
              fontSize: 12,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
