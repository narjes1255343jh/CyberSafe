
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import 'admin_theme.dart';
import 'admin_add_user_screen.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  bool _isUpdating = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Open Add User page
  Future<void> _openAddUser() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminAddUserScreen(),
      ),
    );
  }

  // Edit user name
  Future<void> _editUser(UserModel user) async {
    final controller = TextEditingController(text: user.name);

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit user name'),
          content: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = controller.text.trim();

                if (value.length < 2) return;

                Navigator.pop(dialogContext, value);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (newName == null || newName.isEmpty || !mounted) return;

    try {
      await _firestore.collection('users').doc(user.uid).update({
        'name': newName,
      });

      if (!mounted) return;

      showAdminSnack(
        context,
        'User name updated successfully',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Could not update user: $e',
        isError: true,
      );
    }
  }

  // Delete user
  Future<void> _deleteUser(UserModel user) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    // Prevent deleting current admin account
    if (user.uid == currentUid) {
      showAdminSnack(
        context,
        'You cannot delete your current account',
        isError: true,
      );
      return;
    }

    // Confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete User'),
          content: Text(
            'Are you sure you want to delete ${user.name}?\n\n'
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminTheme.danger,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isUpdating = true);

    try {
      // Delete Firestore user document
      await _firestore.collection('users').doc(user.uid).delete();

      if (!mounted) return;

      showAdminSnack(
        context,
        'User data deleted from Firestore',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Could not delete user: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  // Change user role
  Future<void> _changeRole(UserModel user, bool makeAdmin) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    if (user.uid == currentUid) {
      showAdminSnack(
        context,
        'You cannot change your own admin role here',
        isError: true,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Change user role'),
          content: Text(
            makeAdmin
                ? 'Give ${user.name} Admin access?'
                : 'Remove Admin access from ${user.name}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isUpdating = true);

    try {
      await _firestore.collection('users').doc(user.uid).update({
        'isAdmin': makeAdmin,
      });

      if (!mounted) return;

      showAdminSnack(
        context,
        makeAdmin
            ? 'User is now an Admin'
            : 'Admin access removed',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Could not change role: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  // Search users
  List<UserModel> _filterUsers(List<UserModel> users) {
    if (_searchQuery.isEmpty) return users;

    return users.where((user) {
      final name = user.name.toLowerCase();
      final email = user.email.toLowerCase();
      final query = _searchQuery.toLowerCase();

      return name.contains(query) || email.contains(query);
    }).toList();
  }

  // User card
  Widget _buildUserCard(UserModel user) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final isCurrentUser = user.uid == currentUid;

    return AdminCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              AdminIconBadge(
                icon: user.isAdmin
                    ? Icons.admin_panel_settings
                    : Icons.person_outline,
                color: user.isAdmin
                    ? AdminTheme.purple
                    : AdminTheme.textGrey,
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name.isEmpty ? 'Unnamed user' : user.name,
                      style: const TextStyle(
                        color: AdminTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email,
                      style: const TextStyle(
                        color: AdminTheme.textGrey,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Edit and Delete buttons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit name',
                    onPressed:
                        _isUpdating ? null : () => _editUser(user),
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AdminTheme.purple,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete user',
                    onPressed: (_isUpdating || isCurrentUser)
                        ? null
                        : () => _deleteUser(user),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AdminTheme.danger,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: user.isAdmin
                      ? AdminTheme.purple.withValues(alpha: 0.10)
                      : AdminTheme.line.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  user.isAdmin ? 'ADMIN' : 'USER',
                  style: TextStyle(
                    color: user.isAdmin
                        ? AdminTheme.purple
                        : AdminTheme.textGrey,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const Spacer(),

              if (isCurrentUser)
                const Text(
                  'Current account',
                  style: TextStyle(
                    color: AdminTheme.textGrey,
                    fontSize: 11,
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Admin access',
                      style: TextStyle(
                        color: AdminTheme.textGrey,
                        fontSize: 12,
                      ),
                    ),
                    Switch(
                      value: user.isAdmin,
                      onChanged: _isUpdating
                          ? null
                          : (value) => _changeRole(user, value),
                      activeThumbColor: Colors.white,
                      activeTrackColor: AdminTheme.purple,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: const AdminAppBar(title: 'Manage Users'),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminPrimaryButton(
                  label: 'Add New User',
                  icon: Icons.person_add_alt_1,
                  onPressed: _openAddUser,
                ),

                const SizedBox(height: 18),

                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.trim();
                    });
                  },
                  decoration: AdminTheme.inputDecoration(
                    label: 'Search by name or email',
                    icon: Icons.search,
                  ).copyWith(
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close),
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore.collection('users').snapshots(),

              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Could not load users. Check Firestore permissions.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AdminTheme.textGrey),
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AdminTheme.purple,
                    ),
                  );
                }

                final users = snapshot.data!.docs
                    .map((doc) => UserModel.fromFirestore(doc))
                    .toList();

                final filteredUsers = _filterUsers(users);

                if (users.isEmpty) {
                  return const Center(
                    child: Text(
                      'No users found',
                      style: TextStyle(color: AdminTheme.textGrey),
                    ),
                  );
                }

                if (filteredUsers.isEmpty) {
                  return const Center(
                    child: Text(
                      'No matching users',
                      style: TextStyle(color: AdminTheme.textGrey),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        '${filteredUsers.length} user(s)',
                        style: const TextStyle(
                          color: AdminTheme.textGrey,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    ...filteredUsers.map(_buildUserCard),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
