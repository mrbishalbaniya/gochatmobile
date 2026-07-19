import 'package:flutter/material.dart';

import '../../domain/conversation_kind.dart';

class ConversationKindChip extends StatelessWidget {
  const ConversationKindChip({super.key, required this.kind});

  final ConversationKind kind;

  @override
  Widget build(BuildContext context) {
    if (kind == ConversationKind.direct || kind == ConversationKind.unknown) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final IconData icon;
    switch (kind) {
      case ConversationKind.broadcast:
      case ConversationKind.channel:
        icon = Icons.campaign_outlined;
      case ConversationKind.community:
        icon = Icons.hub_outlined;
      case ConversationKind.privateGroup:
        icon = Icons.lock_outline;
      default:
        icon = Icons.groups_outlined;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onPrimaryContainer),
          const SizedBox(width: 4),
          Text(
            kind.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: scheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}
