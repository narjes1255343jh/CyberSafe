
import 'package:material_ui/material_ui.dart';

import '../models/challenge_model.dart';
import '../models/category_model.dart';
import '../services/firestore_service.dart';
import 'admin_theme.dart';

class AdminChallengesScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const AdminChallengesScreen({super.key, this.onBackToHome});

  @override
  State<AdminChallengesScreen> createState() =>
      _AdminChallengesScreenState();
}

class _AdminChallengesScreenState extends State<AdminChallengesScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  List<ChallengeModel> challenges = [];
  List<CategoryModel> categories = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    try {
      final results = await Future.wait([
        _firestoreService.getAllChallenges(),
        _firestoreService.getCategories(),
      ]);

      if (!mounted) return;

      setState(() {
        challenges = results[0] as List<ChallengeModel>;
        categories = results[1] as List<CategoryModel>;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);
      showAdminSnack(
        context,
        'Could not load data: $e',
        isError: true,
      );
    }
  }

  // Reload categories every time the user opens Add/Edit challenge.
  Future<void> showChallengeDialog({ChallengeModel? challenge}) async {
    try {
      final latestCategories = await _firestoreService.getCategories();

      if (!mounted) return;

      setState(() {
        categories = latestCategories;
      });

      if (categories.isEmpty) {
        showAdminSnack(
          context,
          'Add a category first.',
          isError: true,
        );
        return;
      }

      final result = await showDialog<ChallengeModel>(
        context: context,
        builder: (_) => _ChallengeDialog(
          challenge: challenge,
          categories: List<CategoryModel>.from(categories),
        ),
      );

      if (result == null || !mounted) return;

      if (challenge == null) {
        await _firestoreService.addChallenge(result);

        if (!mounted) return;

        showAdminSnack(
          context,
          'Challenge added',
          isSuccess: true,
        );
      } else {
        await _firestoreService.updateChallenge(result);

        if (!mounted) return;

        showAdminSnack(
          context,
          'Challenge updated',
          isSuccess: true,
        );
      }

      await loadData();
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Could not process challenge: $e',
        isError: true,
      );
    }
  }

  Future<void> deleteChallenge(ChallengeModel challenge) async {
    final confirm = await showAdminConfirm(
      context,
      title: 'Delete challenge',
      message: 'Delete "${challenge.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!confirm) return;

    try {
      await _firestoreService.deleteChallenge(challenge.id);

      if (!mounted) return;

      showAdminSnack(
        context,
        'Challenge deleted',
        isSuccess: true,
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Could not delete challenge: $e',
        isError: true,
      );
    }
  }

  Map<String, List<ChallengeModel>> get _grouped {
    final map = <String, List<ChallengeModel>>{};

    for (final challenge in challenges) {
      map.putIfAbsent(challenge.category, () => []).add(challenge);
    }

    final keys = map.keys.toList()..sort();

    return {
      for (final key in keys) key: map[key]!,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AdminAppBar(
        title: 'Challenges',
        onBack: widget.onBackToHome,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showChallengeDialog(),
        backgroundColor: AdminTheme.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New challenge'),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AdminTheme.purple,
              ),
            )
          : challenges.isEmpty
              ? AdminEmptyState(
                  icon: Icons.extension_outlined,
                  title: 'No challenges yet',
                  message: 'Challenges group questions inside a category.',
                  actionLabel: 'Add challenge',
                  onAction: () => showChallengeDialog(),
                )
              : RefreshIndicator(
                  onRefresh: loadData,
                  color: AdminTheme.purple,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    children: [
                      _buildSummary(),
                      const SizedBox(height: 8),
                      for (final entry in _grouped.entries) ...[
                        AdminSectionTitle(
                          entry.key,
                          trailing: AdminChip(
                            label: '${entry.value.length}',
                            color: AdminTheme.purple,
                          ),
                        ),
                        for (final challenge in entry.value)
                          _buildChallengeCard(challenge),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummary() {
    return Container(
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
              Icons.extension_outlined,
              'Challenges',
              challenges.length,
            ),
          ),
          Container(
            width: 1,
            height: 44,
            color: Colors.grey.shade200,
          ),
          Expanded(
            child: _summaryItem(
              Icons.category_outlined,
              'Categories',
              categories.length,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(IconData icon, String label, int value) {
    return Column(
      children: [
        Icon(
          icon,
          color: AdminTheme.purple,
          size: 22,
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

  Widget _buildChallengeCard(ChallengeModel challenge) {
    final description = challenge.description?.trim() ?? '';

    return AdminCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminIconBadge(
            icon: Icons.extension,
            color: AdminTheme.purple,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    challenge.name,
                    style: const TextStyle(
                      color: AdminTheme.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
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
          PopupMenuButton<String>(
            tooltip: 'Actions',
            icon: const Icon(
              Icons.more_vert,
              color: AdminTheme.textGrey,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            onSelected: (value) {
              if (value == 'edit') {
                showChallengeDialog(challenge: challenge);
              } else if (value == 'delete') {
                deleteChallenge(challenge);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'edit',
                child: Text('Edit'),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete',
                  style: TextStyle(color: AdminTheme.danger),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add / edit challenge dialog
// ---------------------------------------------------------------------------

class _ChallengeDialog extends StatefulWidget {
  final ChallengeModel? challenge;
  final List<CategoryModel> categories;

  const _ChallengeDialog({
    this.challenge,
    required this.categories,
  });

  @override
  State<_ChallengeDialog> createState() => _ChallengeDialogState();
}

class _ChallengeDialogState extends State<_ChallengeDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  late String _selectedCategory;

  @override
  void initState() {
    super.initState();

    final challenge = widget.challenge;

    _nameController = TextEditingController(
      text: challenge?.name ?? '',
    );

    _descriptionController = TextEditingController(
      text: challenge?.description ?? '',
    );

    final known = widget.categories.any(
      (category) => category.name == challenge?.category,
    );

    _selectedCategory = known
        ? challenge!.category
        : widget.categories.first.name;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final description = _descriptionController.text.trim();

    Navigator.pop(
      context,
      ChallengeModel(
        id: widget.challenge?.id ?? '',
        name: _nameController.text.trim(),
        category: _selectedCategory,
        description: description.isEmpty ? null : description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.challenge != null;

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Text(
        isEditing ? 'Edit challenge' : 'New challenge',
        style: const TextStyle(
          color: AdminTheme.ink,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 4),
                TextFormField(
                  controller: _nameController,
                  decoration: AdminTheme.inputDecoration(
                    label: 'Name',
                  ),
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                          ? 'Enter a challenge name'
                          : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  isExpanded: true,
                  decoration: AdminTheme.inputDecoration(
                    label: 'Category',
                  ),
                  items: widget.categories.map((category) {
                    return DropdownMenuItem<String>(
                      value: category.name,
                      child: Text(category.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedCategory = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: AdminTheme.inputDecoration(
                    label: 'Description (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AdminTheme.textGrey),
          ),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminTheme.purple,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            isEditing ? 'Save changes' : 'Add challenge',
          ),
        ),
      ],
    );
  }
}
