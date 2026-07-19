import 'dart:math' as math;

import 'package:flutter/material.dart';

class CallReaction {
  CallReaction({required this.id, required this.emoji, required this.createdAt});
  final String id;
  final String emoji;
  final DateTime createdAt;
}

/// Floating emoji reactions rising over the video surface.
class CallReactionLayer extends StatelessWidget {
  const CallReactionLayer({super.key, required this.reactions});

  final List<CallReaction> reactions;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          for (final r in reactions)
            _FloatingReaction(key: ValueKey(r.id), emoji: r.emoji, createdAt: r.createdAt),
        ],
      ),
    );
  }
}

class _FloatingReaction extends StatefulWidget {
  const _FloatingReaction({super.key, required this.emoji, required this.createdAt});
  final String emoji;
  final DateTime createdAt;

  @override
  State<_FloatingReaction> createState() => _FloatingReactionState();
}

class _FloatingReactionState extends State<_FloatingReaction> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final double _xFactor;
  late final double _size;

  @override
  void initState() {
    super.initState();
    final seed = widget.createdAt.microsecondsSinceEpoch;
    _xFactor = (seed % 100) / 100;
    _size = 28 + (seed % 16).toDouble();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_c.value);
        final x = 24 + _xFactor * (w - 80);
        final y = MediaQuery.sizeOf(context).height * (0.72 - t * 0.55);
        final opacity = (1 - t).clamp(0.0, 1.0);
        final scale = 0.7 + math.sin(t * math.pi) * 0.55;
        return Positioned(
          left: x,
          top: y,
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: scale,
              child: Text(widget.emoji, style: TextStyle(fontSize: _size)),
            ),
          ),
        );
      },
    );
  }
}

const kCallReactionEmojis = ['👍', '❤️', '😂', '👏', '🔥', '😍', '🎉'];

Future<String?> showReactionPicker(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: const Color(0xFF16121A),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final e in kCallReactionEmojis)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.pop(ctx, e),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(e, style: const TextStyle(fontSize: 32)),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
