import 'package:flutter/material.dart';

import '../../../../models/models.dart';
import '../../../../theme/pulse_theme.dart';
import '../../../../widgets/common.dart';
import '../../domain/mentions.dart';
import '../../domain/member_role.dart';
import 'role_badge.dart';

typedef MentionSelected = void Function(MentionSuggestion suggestion);

/// Overlay list for @username / @everyone suggestions.
class MentionSuggestionsBar extends StatelessWidget {
  const MentionSuggestionsBar({
    super.key,
    required this.suggestions,
    required this.onSelected,
  });

  final List<MentionSuggestion> suggestions;
  final MentionSelected onSelected;

  static List<MentionSuggestion> buildSuggestions({
    required String query,
    required List<User> members,
    required Map<String, MemberRole> roles,
    required bool canMentionEveryone,
  }) {
    final q = query.toLowerCase();
    final out = <MentionSuggestion>[];
    if (canMentionEveryone && ('everyone'.startsWith(q) || q.isEmpty)) {
      out.add(
        MentionSuggestion(
          kind: MentionKind.everyone,
          insertText: '@everyone',
          label: 'everyone',
          subtitle: 'Notify all members',
        ),
      );
    }
    if ('admins'.startsWith(q) || q.isEmpty) {
      out.add(
        MentionSuggestion(
          kind: MentionKind.admins,
          insertText: '@admins',
          label: 'admins',
          subtitle: 'Notify admins',
        ),
      );
    }
    for (final u in members) {
      final name = u.displayName.isNotEmpty ? u.displayName : u.username;
      final uname = u.username.toLowerCase();
      if (q.isNotEmpty && !uname.startsWith(q) && !name.toLowerCase().contains(q)) {
        continue;
      }
      out.add(
        MentionSuggestion(
          kind: MentionKind.user,
          insertText: '@${u.username}',
          label: name,
          subtitle: '@${u.username}',
          userId: u.id,
          role: roles[u.id],
        ),
      );
    }
    return out.take(8).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) return const SizedBox.shrink();
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(14),
      color: PulseColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 220),
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 6),
          itemCount: suggestions.length,
          separatorBuilder: (_, index) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final s = suggestions[i];
            return ListTile(
              dense: true,
              leading: s.kind == MentionKind.user
                  ? PulseAvatar(name: s.label, size: 32)
                  : CircleAvatar(
                      radius: 16,
                      backgroundColor: PulseColors.primary.withValues(alpha: 0.15),
                      child: Icon(
                        s.kind == MentionKind.everyone ? Icons.campaign_outlined : Icons.shield_outlined,
                        size: 16,
                        color: PulseColors.primary,
                      ),
                    ),
              title: Row(
                children: [
                  Flexible(child: Text(s.label, overflow: TextOverflow.ellipsis)),
                  if (s.role != null) ...[
                    const SizedBox(width: 6),
                    RoleBadge(role: s.role!, compact: true),
                  ],
                ],
              ),
              subtitle: s.subtitle == null ? null : Text(s.subtitle!),
              onTap: () => onSelected(s),
            );
          },
        ),
      ),
    );
  }
}
