import 'package:flutter/material.dart';

import '../../domain/member_role.dart';

class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.role, this.compact = false});

  final MemberRole role;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (role == MemberRole.member || role == MemberRole.unknown) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final Color color;
    switch (role) {
      case MemberRole.owner:
        color = const Color(0xFFD97706);
      case MemberRole.superAdmin:
      case MemberRole.admin:
        color = scheme.primary;
      case MemberRole.moderator:
        color = const Color(0xFF059669);
      case MemberRole.guest:
        color = scheme.outline;
      case MemberRole.readOnly:
        color = scheme.tertiary;
      default:
        color = scheme.primary;
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 5 : 7, vertical: compact ? 1 : 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        compact
            ? (role.label.length <= 3 ? role.label.toUpperCase() : role.label.substring(0, 3).toUpperCase())
            : role.label,
        style: TextStyle(
          fontSize: compact ? 9 : 10,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
