import 'package:flutter/material.dart';

import '../../../../models/models.dart';

class PinnedMessagesBanner extends StatelessWidget {
  const PinnedMessagesBanner({
    super.key,
    required this.pinned,
    required this.onTap,
    required this.onClose,
  });

  final List<MessageView> pinned;
  final ValueChanged<MessageView> onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    if (pinned.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final first = pinned.first;
    final body = first.isGone
        ? 'Pinned message was deleted'
        : (first.message.body.isEmpty ? 'Pinned media' : first.message.body);

    return Material(
      color: scheme.surface,
      elevation: 1,
      child: InkWell(
        onTap: () => onTap(first),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          child: Row(
            children: [
              Icon(Icons.push_pin_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pinned.length == 1 ? 'Pinned message' : '${pinned.length} pinned messages',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                    Text(
                      body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onClose,
                icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SearchMatchBar extends StatelessWidget {
  const SearchMatchBar({
    super.key,
    required this.current,
    required this.total,
    required this.onPrev,
    required this.onNext,
  });

  final int current;
  final int total;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Text(
              '${current + 1} of $total',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const Spacer(),
            IconButton(tooltip: 'Previous', onPressed: onPrev, icon: const Icon(Icons.keyboard_arrow_up_rounded)),
            IconButton(tooltip: 'Next', onPressed: onNext, icon: const Icon(Icons.keyboard_arrow_down_rounded)),
          ],
        ),
      ),
    );
  }
}
