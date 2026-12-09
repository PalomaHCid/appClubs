import 'package:flutter/material.dart';

import '../common/theme/campus_theme.dart';
import '../common/widgets/campus_animations.dart';

class ManagementActionCard extends StatelessWidget {
  const ManagementActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool primary;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final accent = !enabled
        ? CampusTheme.muted
        : destructive
        ? CampusTheme.error
        : CampusTheme.blue;
    final filled = primary && enabled && !destructive;
    final foreground = filled ? Colors.white : accent;

    return CampusPressAnimation(
      enabled: enabled,
      child: Semantics(
        button: true,
        enabled: enabled,
        child: Material(
          color: filled ? CampusTheme.blue : CampusTheme.cream,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              constraints: const BoxConstraints(minHeight: 80),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: accent.withValues(alpha: 0.20)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: foreground.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: foreground, size: 25),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: CampusTheme.cardTitle.copyWith(
                            color: filled ? Colors.white : accent,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          subtitle,
                          style: CampusTheme.caption.copyWith(
                            color: filled ? Colors.white : CampusTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded, color: foreground),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
