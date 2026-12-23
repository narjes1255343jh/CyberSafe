
import 'package:material_ui/material_ui.dart';

import '../models/category_model.dart';
import '../services/firestore_service.dart';
import 'admin_theme.dart';

class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() =>
      _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  final FirestoreService _firestore = FirestoreService();

  List<CategoryModel> _categories = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _firestore.getCategories();

      if (!mounted) return;

      setState(() {
        _categories = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  String _normalize(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }

  bool _nameAlreadyExists(String name, {String? exceptId}) {
    return _categories.any((category) =>
        category.id != exceptId &&
        _normalize(category.name) == _normalize(name));
  }

  Future<String?> _showCategoryDialog({
    CategoryModel? category,
  }) async {
    final controller = TextEditingController(
      text: category?.name ?? '',
    );

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            category == null ? 'Add category' : 'Edit category',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AdminTheme.ink,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Category name',
              hintText: 'Example: Cloud Security',
              prefixIcon: Icon(Icons.category_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminTheme.purple,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final name = controller.text.trim();

                if (name.isEmpty) return;

                Navigator.pop(dialogContext, name);
              },
              child: Text(category == null ? 'Add' : 'Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return result;
  }

  Future<void> _addCategory() async {
    final name = await _showCategoryDialog();

    if (!mounted || name == null) return;

    if (_nameAlreadyExists(name)) {
      _showMessage('This category already exists.');
      return;
    }

    try {
      final nextOrder = _categories.isEmpty
          ? 1
          : _categories
                  .map((category) => category.displayOrder)
                  .reduce((a, b) => a > b ? a : b) +
              1;

      await _firestore.addCategory(
        CategoryModel(
          id: '',
          name: name,
          displayOrder: nextOrder,
        ),
      );

      if (!mounted) return;

      await _loadCategories();
      _showMessage('Category added successfully.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not add category: $e');
    }
  }

  Future<void> _editCategory(CategoryModel category) async {
    final name = await _showCategoryDialog(category: category);

    if (!mounted || name == null) return;

    if (_nameAlreadyExists(name, exceptId: category.id)) {
      _showMessage('This category already exists.');
      return;
    }

    try {
      await _firestore.updateCategory(
        CategoryModel(
          id: category.id,
          name: name,
          displayOrder: category.displayOrder,
        ),
      );

      if (!mounted) return;

      await _loadCategories();
      _showMessage('Category updated successfully.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not update category: $e');
    }
  }

  Future<void> _deleteCategory(CategoryModel category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete category?'),
          content: Text(
            'Are you sure you want to delete "${category.name}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    try {
      await _firestore.deleteCategory(category.id);

      if (!mounted) return;

      await _loadCategories();
      _showMessage('Category deleted successfully.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not delete category: $e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AdminAppBar(
        title: 'Manage Categories',
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadCategories,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCategory,
        backgroundColor: AdminTheme.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add category'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AdminTheme.purple,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              const Text('Could not load categories'),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadCategories,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_categories.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.category_outlined,
              size: 56,
              color: AdminTheme.purple,
            ),
            SizedBox(height: 12),
            Text(
              'No categories yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AdminTheme.ink,
              ),
            ),
            SizedBox(height: 6),
            Text('Press "Add category" to create one.'),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Text(
          '${_categories.length} categories',
          style: const TextStyle(
            color: AdminTheme.ink,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ..._categories.map(
          (category) => Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AdminTheme.purple.withValues(alpha: 0.12),
                child: const Icon(
                  Icons.category_outlined,
                  color: AdminTheme.purple,
                ),
              ),
              title: Text(
                category.name,
                style: const TextStyle(
                  color: AdminTheme.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text('Order: ${category.displayOrder}'),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _editCategory(category);
                  } else if (value == 'delete') {
                    _deleteCategory(category);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.red),
                        SizedBox(width: 8),
                        Text(
                          'Delete',
                          style: TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
