import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../domain/chat_list_item.dart';
import 'chat_chrome.dart';

/// Sticky floating date that updates as messages scroll into view.
class StickyDateHeader extends StatelessWidget {
  const StickyDateHeader({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: DateSeparatorChip(key: ValueKey(label), label),
          ),
        ),
      ),
    );
  }
}

class DateVisibilityTracker extends StatelessWidget {
  const DateVisibilityTracker({
    super.key,
    required this.item,
    required this.child,
    required this.onVisible,
  });

  final ChatDateItem item;
  final Widget child;
  final ValueChanged<String> onVisible;

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key('date-${item.dayKey}'),
      onVisibilityChanged: (info) {
        if (info.visibleFraction > 0.2) onVisible(item.label);
      },
      child: child,
    );
  }
}
