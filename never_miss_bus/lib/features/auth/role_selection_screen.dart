import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_language.dart';
import '../../core/constants/enums.dart';
import '../../core/theme/nmb_colors.dart';
import '../../core/theme/nmb_typography.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<_RoleChoice> roles = <_RoleChoice>[
      _RoleChoice(UserRole.student, tr('Student', 'विद्यार्थी'),
          tr('Access classes, homework and bus updates', 'क्लास, होमवर्क और बस अपडेट देखें'), Icons.school_rounded, const Color(0xFF16834A)),
      _RoleChoice(UserRole.teacher, tr('Teacher', 'शिक्षक'),
          tr('Manage your class and daily work', 'अपनी क्लास और दैनिक कार्य संभालें'), Icons.co_present_rounded, const Color(0xFF2878D0)),
      _RoleChoice(UserRole.admin, tr('Admin', 'एडमिन'),
          tr('Manage the complete school system', 'पूरा स्कूल सिस्टम मैनेज करें'), Icons.admin_panel_settings_rounded, const Color(0xFFE17720)),
      _RoleChoice(UserRole.driver, tr('Driver', 'ड्राइवर'),
          tr('Run trips and share safe live location', 'ट्रिप चलाएं और सुरक्षित लोकेशन शेयर करें'), Icons.directions_bus_rounded, const Color(0xFF7B61FF)),
    ];
    return Scaffold(
      backgroundColor: NmbColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          children: <Widget>[
            Image.asset('assets/images/school_logo.png', height: 78),
            const SizedBox(height: 18),
            Text(tr('Who are you?', 'आप कौन हैं?'),
                textAlign: TextAlign.center, style: NmbTypography.screenTitle),
            const SizedBox(height: 6),
            Text(tr('Choose your workspace to continue', 'आगे बढ़ने के लिए अपना workspace चुनें'),
                textAlign: TextAlign.center, style: NmbTypography.bodySecondary),
            const SizedBox(height: 26),
            for (final _RoleChoice role in roles) ...<Widget>[
              _RoleCard(
                role: role,
                onTap: () => context.go('/login/${role.role.name}'),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _RoleChoice {
  const _RoleChoice(this.role, this.title, this.subtitle, this.icon, this.color);
  final UserRole role;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.role, required this.onTap});
  final _RoleChoice role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: role.color.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(role.icon, color: role.color, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(role.title, style: NmbTypography.cardTitle),
                      const SizedBox(height: 4),
                      Text(role.subtitle, style: NmbTypography.bodySecondary),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, color: role.color, size: 18),
              ],
            ),
          ),
        ),
      );
}
