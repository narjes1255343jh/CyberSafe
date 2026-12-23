
import 'package:material_ui/material_ui.dart';

/// Category colors and icons used throughout CyberSafe.
class CategoryVisuals {
  CategoryVisuals._();

  static const List<String> official = [
    'Network Security',
    'Cryptography',
    'Ethical Hacking',
    'Web Security',
    'Malware Analysis',
    'Digital Forensics',
    'Linux Security',
    'Cloud Security',
    'Access Control',
    'Incident Response',
  ];

  static const List<Color> _palette = [
    Color(0xFF6554A8),
    Color(0xFF3B82A0),
    Color(0xFF38A58B),
    Color(0xFFE5A443),
    Color(0xFFE87991),
    Color(0xFF5B7DB1),
    Color(0xFF8E6BBF),
    Color(0xFFD97706),
    Color(0xFF2F9E9E),
    Color(0xFFDC4B5C),
  ];

  static String _normalize(String category) {
    return category
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ')
        .toLowerCase();
  }

  static int _indexOf(String category) {
    final key = _normalize(category);

    return official.indexWhere(
      (name) => _normalize(name) == key,
    );
  }

  /// Returns a stable color for every category.
  static Color color(String category) {
    final index = _indexOf(category);

    if (index >= 0) {
      return _palette[index % _palette.length];
    }

    // Generate a stable palette index for custom categories.
    final key = _normalize(category);
    final hash = key.codeUnits.fold<int>(
      0,
      (previous, unit) => (previous * 31 + unit) & 0x7fffffff,
    );

    return _palette[hash % _palette.length];
  }

  /// Returns an icon according to the category name.
  static IconData icon(String category) {
    switch (_normalize(category)) {
      case 'network security':
        return Icons.router_rounded;

      case 'cryptography':
        return Icons.lock_rounded;

      case 'ethical hacking':
        return Icons.code_rounded;

      case 'web security':
        return Icons.language_rounded;

      case 'malware analysis':
        return Icons.bug_report_rounded;

      case 'digital forensics':
        return Icons.search_rounded;

      case 'linux security':
        return Icons.terminal_rounded;

      case 'cloud security':
        return Icons.cloud_rounded;

      case 'access control':
        return Icons.admin_panel_settings_rounded;

      case 'incident response':
        return Icons.security_rounded;

      case 'phishing':
        return Icons.phishing_rounded;

      case 'password security':
        return Icons.password_rounded;

      case 'data protection':
        return Icons.shield_rounded;

      case 'mobile security':
        return Icons.phone_android_rounded;

      case 'database security':
        return Icons.storage_rounded;

      case 'firewall':
        return Icons.security_rounded;

      case 'identity management':
        return Icons.badge_rounded;

      case 'social engineering':
        return Icons.people_alt_rounded;

      case 'wireless security':
        return Icons.wifi_rounded;

      case 'email security':
        return Icons.email_rounded;

      default:
        return Icons.category_rounded;
    }
  }
}
