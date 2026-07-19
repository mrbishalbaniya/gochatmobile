import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../models/models.dart';

Future<void> showMessageActionsSheet(
  BuildContext context, {
  required MessageView view,
  required bool mine,
  required ValueChanged<String> onAction,
}) {
  final actions = <(IconData, String, String)>[
    (Icons.reply_rounded, 'Reply', 'reply'),
    (Icons.content_copy_rounded, 'Copy', 'copy'),
    (Icons.emoji_emotions_outlined, 'React', 'react'),
    (Icons.shortcut_rounded, 'Forward', 'forward'),
    (Icons.push_pin_outlined, 'Pin', 'pin'),
    (Icons.star_border_rounded, 'Star', 'star'),
    (Icons.bookmark_border_rounded, 'Bookmark', 'bookmark'),
    if (mine) (Icons.edit_rounded, 'Edit', 'edit'),
    (Icons.translate_rounded, 'Translate', 'translate'),
    (Icons.info_outline_rounded, 'Info', 'info'),
    (Icons.flag_outlined, 'Report', 'report'),
    (Icons.delete_outline_rounded, 'Delete for me', 'delete_me'),
    if (mine) (Icons.delete_forever_rounded, 'Delete for everyone', 'delete_everyone'),
    (Icons.checklist_rounded, 'Select', 'select'),
  ];

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                view.message.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: actions.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final (icon, label, key) = actions[i];
                  final danger = key.startsWith('delete') || key == 'report';
                  return ListTile(
                    leading: Icon(
                      icon,
                      color: danger ? Theme.of(context).colorScheme.error : null,
                    ),
                    title: Text(
                      label,
                      style: TextStyle(
                        color: danger ? Theme.of(context).colorScheme.error : null,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      HapticFeedback.selectionClick();
                      onAction(key);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<String?> showQuickReactionPicker(BuildContext context) {
  const emojis = ['👍', '❤️', '😂', '😮', '😢', '🔥', '👏', '🎉'];
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: emojis
                .map(
                  (e) => InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.pop(ctx, e),
                    child: Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      );
    },
  );
}
