
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';

import 'admin_add_question_screen.dart';
import 'admin_questions_screen.dart';
import 'admin_challenges_screen.dart';
import 'admin_results_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_categories_screen.dart';
import 'admin_users_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  static const Color purple = Color(0xFF6554A8);
  static const Color purpleLight = Color(0xFF8174BD);
  static const Color background = Color(0xFFF1F5F9);
  static const Color textGrey = Color(0xFF7C8594);

  int _selectedIndex = 0;

  final FirestoreService _firestoreService = FirestoreService();

  int _questionsCount = 0;
  int _challengesCount = 0;
  int _resultsCount = 0;
  bool _isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final questions = await _firestoreService.getAllQuestions();
      final challenges = await _firestoreService.getAllChallenges();
      final results = await _firestoreService.getAllResults();

      if (!mounted) return;

      setState(() {
        _questionsCount = questions.length;
        _challengesCount = challenges.length;
        _resultsCount = results.length;
        _isLoadingStats = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingStats = false);
    }
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      await context.read<AuthProvider>().signOut();
    }
  }

  void _openPage(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userName =
        context.watch<AuthProvider>().userModel?.name ?? 'Admin';

    final pages = [
      _buildDashboard(userName),
      AdminQuestionsScreen(
        onBackToHome: () => setState(() => _selectedIndex = 0),
      ),
      AdminChallengesScreen(
        onBackToHome: () => setState(() => _selectedIndex = 0),
      ),
      AdminResultsScreen(
        onBackToHome: () => setState(() => _selectedIndex = 0),
      ),
    ];

    return Scaffold(
      backgroundColor: background,
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: purple,
        unselectedItemColor: textGrey,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        elevation: 12,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.quiz_outlined),
            activeIcon: Icon(Icons.quiz),
            label: 'Questions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.extension_outlined),
            activeIcon: Icon(Icons.extension),
            label: 'Challenges',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics_outlined),
            activeIcon: Icon(Icons.analytics),
            label: 'Results',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(String userName) {
    return SafeArea(
      child: Column(
        children: [
          // Purple header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 65),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [purple, purpleLight],
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CyberSafe Admin',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Welcome back, $userName',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _logout,
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: Colors.white,
                  ),
                  tooltip: 'Logout',
                ),
              ],
            ),
          ),

          // Dashboard content
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -38),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatisticsCard(),

                    const SizedBox(height: 25),

                    const Text(
                      'Admin Dashboard',
                      style: TextStyle(
                        color: Color(0xFF263044),
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Manage your CyberSafe application',
                      style: TextStyle(
                        color: textGrey,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 17),

                    // Add Question
                    _buildActionCard(
                      title: 'Add Question',
                      subtitle: 'Create new quiz questions',
                      icon: Icons.add_circle_outline,
                      color: purple,
                      onTap: () => _openPage(
                        const AdminAddQuestionScreen(),
                      ),
                    ),

                    // Manage Users
                    _buildActionCard(
                      title: 'Manage Users',
                      subtitle: 'View, edit and manage user accounts',
                      icon: Icons.people_alt_outlined,
                      color: const Color(0xFF3B82A0),
                      onTap: () => _openPage(
                        const AdminUsersScreen(),
                      ),
                    ),

                    // Manage Categories
                    _buildActionCard(
                      title: 'Manage Categories',
                      subtitle: 'Add, edit and delete categories',
                      icon: Icons.category_outlined,
                      color: const Color(0xFF8174BD),
                      onTap: () => _openPage(
                        const AdminCategoriesScreen(),
                      ),
                    ),

                    // Manage Questions
                    _buildActionCard(
                      title: 'Manage Questions',
                      subtitle: 'Edit and delete quiz questions',
                      icon: Icons.edit_note,
                      color: const Color(0xFFE5A443),
                      onTap: () {
                        setState(() => _selectedIndex = 1);
                      },
                    ),

                    // Manage Challenges
                    _buildActionCard(
                      title: 'Manage Challenges',
                      subtitle: 'Organize challenges by category',
                      icon: Icons.extension,
                      color: const Color(0xFF38A58B),
                      onTap: () {
                        setState(() => _selectedIndex = 2);
                      },
                    ),

                    // Results
                    _buildActionCard(
                      title: 'See Results',
                      subtitle: 'View users quiz performance',
                      icon: Icons.bar_chart_rounded,
                      color: const Color(0xFFE87991),
                      onTap: () {
                        setState(() => _selectedIndex = 3);
                      },
                    ),

                    // Problem Reports
                    _buildActionCard(
                      title: 'Problem Reports',
                      subtitle: 'View and manage user problems',
                      icon: Icons.report_problem_rounded,
                      color: const Color(0xFFD97706),
                      onTap: () => _openPage(
                        const AdminReportsScreen(),
                      ),
                    ),

                    const SizedBox(height: 15),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsCard() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 20,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: purple.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatItem(
              icon: Icons.quiz_outlined,
              label: 'Questions',
              value: _questionsCount,
            ),
          ),
          Container(
            width: 1,
            height: 48,
            color: Colors.grey.shade200,
          ),
          Expanded(
            child: _buildStatItem(
              icon: Icons.extension_outlined,
              label: 'Challenges',
              value: _challengesCount,
            ),
          ),
          Container(
            width: 1,
            height: 48,
            color: Colors.grey.shade200,
          ),
          Expanded(
            child: _buildStatItem(
              icon: Icons.analytics_outlined,
              label: 'Results',
              value: _resultsCount,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required int value,
  }) {
    return Column(
      children: [
        Icon(icon, color: purple, size: 23),
        const SizedBox(height: 8),
        Text(
          _isLoadingStats ? '...' : '$value',
          style: const TextStyle(
            color: Color(0xFF263044),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: textGrey,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: Colors.grey.withValues(alpha: 0.12),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 27,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF263044),
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: textGrey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: textGrey,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
