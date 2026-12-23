import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import 'admin_theme.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  // 'all', 'pending' or 'resolved'
  String _filter = 'all';

  // Created once, so the admin check is not repeated on every rebuild.
  Future<DocumentSnapshot<Map<String, dynamic>>>? _adminFuture;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _adminFuture = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
    }
  }

  String _formatDate(dynamic value) {
    if (value is Timestamp) {
      return DateFormat('MMM dd, yyyy HH:mm').format(value.toDate());
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    if (_adminFuture == null) {
      return Scaffold(
        backgroundColor: AdminTheme.background,
        appBar: const AdminAppBar(title: 'Problem reports'),
        body: const AdminEmptyState(
          icon: Icons.lock_outline,
          title: 'Please sign in',
        ),
      );
    }

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _adminFuture,
      builder: (context, adminSnapshot) {
        if (adminSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AdminTheme.background,
            body: Center(
              child: CircularProgressIndicator(color: AdminTheme.purple),
            ),
          );
        }

        final isAdmin = adminSnapshot.data?.data()?['isAdmin'] == true;

        if (!isAdmin) {
          return Scaffold(
            backgroundColor: AdminTheme.background,
            appBar: const AdminAppBar(title: 'Problem reports'),
            body: const AdminEmptyState(
              icon: Icons.lock_outline,
              title: 'Access denied',
              message: 'Only admins can view problem reports.',
            ),
          );
        }

        return Scaffold(
          backgroundColor: AdminTheme.background,
          appBar: const AdminAppBar(title: 'Problem reports'),
          body: _buildReportsStream(),
        );
      },
    );
  }

  Widget _buildReportsStream() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('problem_reports')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AdminEmptyState(
            icon: Icons.error_outline,
            title: 'Could not load reports',
            message: 'Check your connection and Firestore rules.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AdminTheme.purple),
          );
        }

        final reports = snapshot.data?.docs ?? [];

        if (reports.isEmpty) {
          return const AdminEmptyState(
            icon: Icons.inbox_outlined,
            title: 'No problem reports yet',
            message: 'Reports sent by users will show up here.',
          );
        }

        bool isResolvedDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
            (doc.data()['status'] ?? 'pending') == 'resolved';

        final resolvedCount = reports.where(isResolvedDoc).length;
        final pendingCount = reports.length - resolvedCount;

        final visible = reports.where((doc) {
          if (_filter == 'pending') return !isResolvedDoc(doc);
          if (_filter == 'resolved') return isResolvedDoc(doc);
          return true;
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: _buildSummary(reports.length, pendingCount, resolvedCount),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _filterChip('all', 'All', AdminTheme.purple),
                  _filterChip('pending', 'Pending', AdminTheme.warning),
                  _filterChip('resolved', 'Resolved', AdminTheme.success),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const AdminEmptyState(
                      icon: Icons.filter_list_off,
                      title: 'Nothing here',
                      message: 'No reports match this filter.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final doc = visible[index];
                        return _buildReportCard(doc.reference, doc.data());
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _filterChip(String value, String label, Color color) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: AdminFilterChip(
        label: label,
        selected: _filter == value,
        color: color,
        onTap: () => setState(() => _filter = value),
      ),
    );
  }

  Widget _buildSummary(int total, int pending, int resolved) {
    Widget item(String label, int value, Color color) {
      return Expanded(
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                color: color,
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
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AdminTheme.softShadow,
      ),
      child: Row(
        children: [
          item('Total', total, AdminTheme.ink),
          Container(width: 1, height: 40, color: Colors.grey.shade200),
          item('Pending', pending, AdminTheme.warning),
          Container(width: 1, height: 40, color: Colors.grey.shade200),
          item('Resolved', resolved, AdminTheme.success),
        ],
      ),
    );
  }

  Widget _buildReportCard(
    DocumentReference<Map<String, dynamic>> reportRef,
    Map<String, dynamic> data,
  ) {
    final title = (data['title'] ?? 'No title').toString();
    final email = (data['userEmail'] ?? 'Unknown user').toString();
    final isResolved = (data['status'] ?? 'pending').toString() == 'resolved';
    final date = _formatDate(data['createdAt']);
    final color = isResolved ? AdminTheme.success : AdminTheme.warning;

    return AdminCard(
      onTap: () => _showReportDetails(reportRef, data),
      child: Row(
        children: [
          AdminIconBadge(
            icon: isResolved
                ? Icons.check_circle_rounded
                : Icons.report_problem_rounded,
            color: color,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AdminTheme.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AdminTheme.textGrey,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    AdminChip(
                      label: isResolved ? 'Resolved' : 'Pending',
                      color: color,
                    ),
                    if (date.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          date,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AdminTheme.textGrey,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AdminTheme.textGrey),
        ],
      ),
    );
  }

  Future<void> _showReportDetails(
    DocumentReference<Map<String, dynamic>> reportRef,
    Map<String, dynamic> data,
  ) async {
    final title = (data['title'] ?? 'No title').toString();
    final message = (data['message'] ?? '').toString();
    final email = (data['userEmail'] ?? 'Unknown user').toString();
    final isResolved = (data['status'] ?? 'pending').toString() == 'resolved';
    final date = _formatDate(data['createdAt']);
    final color = isResolved ? AdminTheme.success : AdminTheme.warning;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.8,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AdminTheme.ink,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AdminChip(
                        label: isResolved ? 'Resolved' : 'Pending',
                        color: color,
                      ),
                      AdminChip(
                        label: email,
                        color: AdminTheme.info,
                        icon: Icons.person_outline,
                      ),
                      if (date.isNotEmpty)
                        AdminChip(
                          label: date,
                          color: AdminTheme.textGrey,
                          icon: Icons.schedule,
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Problem description',
                    style: TextStyle(
                      color: AdminTheme.ink,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AdminTheme.background,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          message.isEmpty ? 'No description provided.' : message,
                          style: const TextStyle(
                            color: AdminTheme.ink,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (!isResolved)
                    AdminPrimaryButton(
                      label: 'Mark as resolved',
                      icon: Icons.check_circle_outline,
                      color: AdminTheme.success,
                      onPressed: () async {
                        try {
                          await reportRef.update({
                            'status': 'resolved',
                            'resolvedAt': FieldValue.serverTimestamp(),
                          });

                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                          if (!mounted) return;
                          showAdminSnack(
                            context,
                            'Report marked as resolved',
                            isSuccess: true,
                          );
                        } catch (e) {
                          if (!sheetContext.mounted) return;
                          showAdminSnack(
                            sheetContext,
                            'Could not update report: $e',
                            isError: true,
                          );
                        }
                      },
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminTheme.textGrey,
                          side: const BorderSide(color: AdminTheme.line),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Close'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}