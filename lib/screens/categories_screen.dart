
import 'package:material_ui/material_ui.dart';

import '../models/category_model.dart';
import '../services/firestore_service.dart';
import 'admin_theme.dart';
import 'category_visuals.dart';
import 'challenges_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  List<CategoryModel> categories = [];
  bool isLoading = true;
  String? errorMessage;
  String _searchQuery = '';

  String _normalize(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
    });
  }

  // Load ALL categories from Firebase.
  Future<void> _loadCategories() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await _firestoreService.getCategories();

      if (!mounted) return;

      // Remove duplicate names without filtering official categories.
      final uniqueCategories = <String, CategoryModel>{};

      for (final category in data) {
        final normalizedName = _normalize(category.name);

        if (normalizedName.isNotEmpty) {
          uniqueCategories.putIfAbsent(
            normalizedName,
            () => category,
          );
        }
      }

      setState(() {
        categories = uniqueCategories.values.toList();
        isLoading = false;
        errorMessage = null;
      });

      debugPrint('Categories loaded: ${categories.length}');

      for (final category in categories) {
        debugPrint('Category: ${category.name}');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });

      debugPrint('Categories loading error: $e');
    }
  }

  // Search categories.
  List<CategoryModel> get _filteredCategories {
    if (_searchQuery.trim().isEmpty) {
      return categories;
    }

    final query = _normalize(_searchQuery);

    return categories.where((category) {
      return _normalize(category.name).contains(query);
    }).toList();
  }

  // Open category challenges.
  void _openChallenges(CategoryModel category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChallengesScreen(
          category: category.name,
          categoryColor: CategoryVisuals.color(category.name),
        ),
      ),
    );
  }

  // Responsive grid.
  int _columnCount(double width) {
    if (width > 1000) return 5;
    if (width > 700) return 4;
    if (width > 480) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredCategories;

    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AdminAppBar(
        title: 'Categories',
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _loadCategories,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: AdminSearchField(
              hint: 'Search categories',
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          Expanded(
            child: _buildBody(filtered),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(List<CategoryModel> filtered) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AdminTheme.purple,
        ),
      );
    }

    if (errorMessage != null) {
      return AdminEmptyState(
        icon: Icons.error_outline,
        title: 'Could not load categories',
        message: errorMessage!,
        actionLabel: 'Retry',
        actionIcon: Icons.refresh,
        onAction: _loadCategories,
      );
    }

    if (filtered.isEmpty) {
      return AdminEmptyState(
        icon: Icons.category_outlined,
        title: categories.isEmpty
            ? 'No categories yet'
            : 'No matching categories',
        message: categories.isEmpty
            ? 'Categories will appear here once an admin adds them.'
            : 'Try another search.',
      );
    }

    final width = MediaQuery.of(context).size.width;

    return RefreshIndicator(
      onRefresh: _loadCategories,
      color: AdminTheme.purple,
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _columnCount(width),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.0,
        ),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return _buildCategoryTile(filtered[index]);
        },
      ),
    );
  }

  Widget _buildCategoryTile(CategoryModel category) {
    final color = CategoryVisuals.color(category.name);
    final icon = CategoryVisuals.icon(category.name);

    return AdminCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(14),
      onTap: () => _openChallenges(category),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AdminIconBadge(
            icon: icon,
            color: color,
            size: 64,
          ),
          const SizedBox(height: 14),
          Text(
            category.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AdminTheme.ink,
              fontWeight: FontWeight.bold,
              fontSize: 14,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
