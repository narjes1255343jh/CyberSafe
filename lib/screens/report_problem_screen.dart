import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'admin_theme.dart';

class ReportProblemScreen extends StatefulWidget {
  const ReportProblemScreen({super.key});

  @override
  State<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends State<ReportProblemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendReport() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showAdminSnack(context, 'Please sign in first.', isError: true);
      return;
    }

    setState(() => _isSending = true);

    try {
      await FirebaseFirestore.instance.collection('problem_reports').add({
        'userId': user.uid,
        'userEmail': user.email ?? '',
        'title': _titleController.text.trim(),
        'message': _messageController.text.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      showAdminSnack(context, 'Report sent. Thank you!', isSuccess: true);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      showAdminSnack(context, 'Could not send report: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: const AdminAppBar(title: 'Report a problem'),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminCard(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(18),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AdminIconBadge(
                          icon: Icons.support_agent_rounded,
                          color: AdminTheme.purple,
                          size: 52,
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Found a problem?',
                                style: TextStyle(
                                  color: AdminTheme.ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Tell us what happened. An admin will review your report.',
                                style: TextStyle(
                                  color: AdminTheme.textGrey,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  AdminCard(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _titleController,
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(color: AdminTheme.ink),
                          decoration: AdminTheme.inputDecoration(
                            label: 'Title',
                            hint: 'Example: Quiz does not open',
                            icon: Icons.title_rounded,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter a title';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _messageController,
                          minLines: 5,
                          maxLines: 8,
                          maxLength: 1000,
                          style: const TextStyle(color: AdminTheme.ink),
                          decoration: AdminTheme.inputDecoration(
                            label: 'What happened?',
                            hint: 'Explain the problem in a few sentences',
                          ).copyWith(alignLabelWithHint: true),
                          validator: (value) {
                            if (value == null || value.trim().length < 10) {
                              return 'Describe the problem (at least 10 characters)';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  AdminPrimaryButton(
                    label: 'Send report',
                    icon: Icons.send_rounded,
                    loading: _isSending,
                    onPressed: _sendReport,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}