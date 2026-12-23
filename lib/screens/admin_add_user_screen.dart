
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import 'admin_theme.dart';

class AdminAddUserScreen extends StatefulWidget {
  const AdminAddUserScreen({super.key});

  @override
  State<AdminAddUserScreen> createState() => _AdminAddUserScreenState();
}

class _AdminAddUserScreenState extends State<AdminAddUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isAdmin = false;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _createUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await _authService.createUserByAdmin(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        isAdmin: _isAdmin,
      );

      if (!mounted) return;

      showAdminSnack(
        context,
        'User created successfully',
        isSuccess: true,
      );

      _formKey.currentState!.reset();
      _nameController.clear();
      _emailController.clear();
      _passwordController.clear();

      setState(() {
        _isAdmin = false;
        _obscurePassword = true;
      });

    } catch (e) {
      if (!mounted) return;

      showAdminSnack(
        context,
        'Could not create user: $e',
        isError: true,
      );

    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: const AdminAppBar(title: 'Add user'),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Form(
          key: _formKey,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [

              // ACCOUNT DETAILS
              AdminCard(
                padding: const EdgeInsets.all(20),
                margin: const EdgeInsets.only(bottom: 16),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    const AdminSectionTitle('Account details'),

                    const SizedBox(height: 16),

                    // NAME
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        color: AdminTheme.ink,
                      ),
                      decoration: AdminTheme.inputDecoration(
                        label: 'Name',
                        icon: Icons.person_outline,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Name is required';
                        }

                        if (value.trim().length < 2) {
                          return 'Name must contain at least 2 characters';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // EMAIL
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      style: const TextStyle(
                        color: AdminTheme.ink,
                      ),
                      decoration: AdminTheme.inputDecoration(
                        label: 'Email',
                        icon: Icons.email_outlined,
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';

                        if (email.isEmpty) {
                          return 'Email is required';
                        }

                        if (!RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(email)) {
                          return 'Enter a valid email';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // PASSWORD
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      enableSuggestions: false,
                      autocorrect: false,
                      style: const TextStyle(
                        color: AdminTheme.ink,
                      ),

                      decoration: AdminTheme.inputDecoration(
                        label: 'Initial password',
                        icon: Icons.lock_outline,

                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Show password'
                              : 'Hide password',

                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AdminTheme.textGrey,
                          ),

                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),

                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Password is required';
                        }

                        if (value.length < 6) {
                          return 'Use at least 6 characters';
                        }

                        return null;
                      },
                    ),
                  ],
                ),
              ),

              // USER ROLE
              AdminCard(
                margin: const EdgeInsets.only(bottom: 24),

                onTap: () {
                  setState(() {
                    _isAdmin = !_isAdmin;
                  });
                },

                child: Row(
                  children: [

                    AdminIconBadge(
                      icon: Icons.admin_panel_settings,
                      color: _isAdmin
                          ? AdminTheme.purple
                          : AdminTheme.textGrey,
                    ),

                    const SizedBox(width: 14),

                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [

                          Text(
                            'Admin access',
                            style: TextStyle(
                              color: AdminTheme.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          SizedBox(height: 4),

                          Text(
                            'Can manage questions, challenges, users and reports',
                            style: TextStyle(
                              color: AdminTheme.textGrey,
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Switch(
                      value: _isAdmin,

                      onChanged: (value) {
                        setState(() {
                          _isAdmin = value;
                        });
                      },

                      thumbColor: WidgetStateProperty.all(
                        Colors.white,
                      ),

                      trackColor: WidgetStateProperty.resolveWith(
                        (states) {
                          if (states.contains(WidgetState.selected)) {
                            return AdminTheme.purple;
                          }

                          return AdminTheme.line;
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // CREATE USER BUTTON
              AdminPrimaryButton(
                label: 'Create user',
                icon: Icons.person_add_alt_1,
                loading: _isLoading,
                onPressed: _isLoading ? null : _createUser,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
