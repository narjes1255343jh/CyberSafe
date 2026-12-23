import 'package:material_ui/material_ui.dart';

import 'admin_theme.dart';

class CyberTipsScreen extends StatelessWidget {
  /// True when shown as a tab of the home screen (no back button).
  final bool isTab;

  const CyberTipsScreen({super.key, this.isTab = false});

  static const List<_Tip> _tips = [
    _Tip(
      icon: Icons.phishing_rounded,
      title: 'Recognize phishing',
      description:
          'Check the sender, inspect links before opening them, and never share passwords or verification codes by email or message.',
      tag: 'Phishing',
      color: Color(0xFFE76F51),
    ),
    _Tip(
      icon: Icons.key_rounded,
      title: 'Create strong passwords',
      description:
          'Use a long, unique password for every account. A password manager can help you store them safely.',
      tag: 'Passwords',
      color: Color(0xFF6554A8),
    ),
    _Tip(
      icon: Icons.verified_user_rounded,
      title: 'Enable two-factor authentication',
      description:
          'Add a second verification step to important accounts. Prefer an authenticator app or passkey when available.',
      tag: 'Account security',
      color: Color(0xFF219E83),
    ),
    _Tip(
      icon: Icons.router_rounded,
      title: 'Be careful on public Wi-Fi',
      description:
          'Avoid sensitive operations on unknown networks. Disable automatic connection and verify the network name.',
      tag: 'Network security',
      color: Color(0xFF3985C6),
    ),
    _Tip(
      icon: Icons.system_security_update_good_rounded,
      title: 'Keep devices updated',
      description:
          'Install operating-system, browser, and application updates to receive important security fixes.',
      tag: 'Device security',
      color: Color(0xFFDB9B32),
    ),
    _Tip(
      icon: Icons.fingerprint_rounded,
      title: 'Protect personal information',
      description:
          'Limit what you publish, review application permissions, and think before sharing documents or location details.',
      tag: 'Privacy',
      color: Color(0xFF9B59B6),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        // Reminder first: the one sentence worth remembering
        AdminCard(
          color: AdminTheme.purpleSoft,
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(18),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.tips_and_updates_rounded,
                color: AdminTheme.purple,
                size: 28,
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Think before you click',
                      style: TextStyle(
                        color: AdminTheme.ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'One careful decision can protect all your personal data.',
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

        AdminSectionTitle(
          'Security essentials',
          trailing: AdminChip(label: '${_tips.length} tips'),
        ),

        for (final tip in _tips)
          AdminCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminIconBadge(icon: tip.icon, color: tip.color, size: 50),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tip.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AdminTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tip.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AdminTheme.textGrey,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      AdminChip(label: tip.tag, color: tip.color),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    if (isTab) {
      return Scaffold(
        backgroundColor: AdminTheme.background,
        body: Column(
          children: [
            const AdminTabHeader(
              title: 'Cyber tips',
              subtitle: 'Simple habits to stay safe online',
              icon: Icons.lightbulb_rounded,
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: const AdminAppBar(title: 'Cyber tips'),
      body: body,
    );
  }
}

class _Tip {
  final IconData icon;
  final String title;
  final String description;
  final String tag;
  final Color color;

  const _Tip({
    required this.icon,
    required this.title,
    required this.description,
    required this.tag,
    required this.color,
  });
}