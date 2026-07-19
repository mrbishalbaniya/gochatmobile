import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio_call_theme.dart';
import 'call_avatar.dart';

/// Premium incoming voice call with pulse + slide-to-answer.
class IncomingAudioCallPane extends StatefulWidget {
  const IncomingAudioCallPane({
    super.key,
    required this.name,
    required this.onAccept,
    required this.onDecline,
    this.onQuickReply,
  });

  final String name;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback? onQuickReply;

  @override
  State<IncomingAudioCallPane> createState() => _IncomingAudioCallPaneState();
}

class _IncomingAudioCallPaneState extends State<IncomingAudioCallPane> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  double _slide = 0;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    HapticFeedback.vibrate();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: AudioCallTheme.bg,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 36),
              const Text('Incoming voice call', style: TextStyle(color: Colors.white54, letterSpacing: 0.4)),
              const Spacer(),
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) {
                  final t = _pulse.value;
                  return Transform.scale(scale: 1 + t * 0.03, child: child);
                },
                child: CallAvatar(name: widget.name, size: 160, speaking: true, online: true),
              ),
              const SizedBox(height: 8),
              Text(widget.name, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_rounded, color: Color(0xFF60A5FA), size: 18),
                  SizedBox(width: 6),
                  Text('Pulse · Encrypted', style: TextStyle(color: Colors.white54)),
                ],
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: _SlideToAnswer(
                  value: _slide,
                  onChanged: (v) => setState(() => _slide = v),
                  onComplete: () {
                    HapticFeedback.mediumImpact();
                    widget.onAccept();
                  },
                ),
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _Action(color: AudioCallTheme.danger, icon: Icons.call_end_rounded, label: 'Decline', onTap: widget.onDecline),
                  if (widget.onQuickReply != null)
                    _Action(color: Colors.white24, icon: Icons.message_rounded, label: 'Reply', onTap: widget.onQuickReply!),
                  _Action(color: AudioCallTheme.success, icon: Icons.call_rounded, label: 'Accept', onTap: widget.onAccept, large: true),
                ],
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideToAnswer extends StatelessWidget {
  const _SlideToAnswer({required this.value, required this.onChanged, required this.onComplete});

  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Slide to answer',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final max = constraints.maxWidth - 64;
          return Container(
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Stack(
              children: [
                const Center(
                  child: Text('Slide to answer', style: TextStyle(color: Colors.white38, fontWeight: FontWeight.w600)),
                ),
                Positioned(
                  left: value * max,
                  top: 6,
                  child: GestureDetector(
                    onHorizontalDragUpdate: (d) {
                      final next = ((value * max + d.delta.dx) / max).clamp(0.0, 1.0);
                      onChanged(next);
                      if (next > 0.92) onComplete();
                    },
                    onHorizontalDragEnd: (_) {
                      if (value < 0.92) onChanged(0);
                    },
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(color: AudioCallTheme.success, shape: BoxShape.circle),
                      child: const Icon(Icons.call_rounded, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.color,
    required this.icon,
    required this.label,
    required this.onTap,
    this.large = false,
  });

  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 72.0 : 60.0;
    return Column(
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              HapticFeedback.mediumImpact();
              onTap();
            },
            child: SizedBox(width: size, height: size, child: Icon(icon, color: Colors.white, size: large ? 30 : 26)),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}
