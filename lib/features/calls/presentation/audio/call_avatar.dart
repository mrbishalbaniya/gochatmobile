import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'audio_call_theme.dart';

/// Large call avatar with pulse rings and speaking glow.
class CallAvatar extends StatefulWidget {
  const CallAvatar({
    super.key,
    required this.name,
    this.size = 148,
    this.speaking = false,
    this.muted = false,
    this.online = true,
  });

  final String name;
  final double size;
  final bool speaking;
  final bool muted;
  final bool online;

  @override
  State<CallAvatar> createState() => _CallAvatarState();
}

class _CallAvatarState extends State<CallAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.name.trim().isNotEmpty ? widget.name.trim()[0].toUpperCase() : '?';
    return Semantics(
      label: '${widget.name} avatar${widget.speaking ? ', speaking' : ''}${widget.muted ? ', muted' : ''}',
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final t = _pulse.value;
          return SizedBox(
            width: widget.size + 72,
            height: widget.size + 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.speaking || !widget.muted)
                  for (var i = 0; i < 3; i++)
                    CustomPaint(
                      size: Size(widget.size + 72, widget.size + 72),
                      painter: _RingPainter(
                        progress: (t + i / 3) % 1.0,
                        color: AudioCallTheme.accent,
                        intensity: widget.speaking ? 1 : 0.45,
                      ),
                    ),
                Container(
                  width: widget.size,
                  height: widget.size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AudioCallTheme.accent,
                        AudioCallTheme.accentSoft.withValues(alpha: 0.85),
                      ],
                    ),
                    boxShadow: widget.speaking ? AudioCallTheme.glow : null,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: widget.speaking ? 0.45 : 0.18),
                      width: 2,
                    ),
                  ),
                  child: Text(
                    initial,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: widget.size * 0.36,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Positioned(
                  right: 28,
                  bottom: 28,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: widget.online ? AudioCallTheme.success : Colors.white38,
                      shape: BoxShape.circle,
                      border: Border.all(color: AudioCallTheme.bg, width: 2.5),
                    ),
                  ),
                ),
                if (widget.muted)
                  Positioned(
                    left: 28,
                    bottom: 28,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: AudioCallTheme.danger, shape: BoxShape.circle),
                      child: const Icon(Icons.mic_off_rounded, size: 14, color: Colors.white),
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

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.intensity});

  final double progress;
  final Color color;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.28 + progress * size.width * 0.22;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = color.withValues(alpha: (1 - progress) * 0.5 * intensity);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.intensity != intensity;
}

/// Horizontal live waveform bars (simulated VAD-driven animation).
class VoiceWaveform extends StatefulWidget {
  const VoiceWaveform({
    super.key,
    required this.active,
    this.height = 48,
    this.barCount = 28,
  });

  final bool active;
  final double height;
  final int barCount;

  @override
  State<VoiceWaveform> createState() => _VoiceWaveformState();
}

class _VoiceWaveformState extends State<VoiceWaveform> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.active ? 'Voice activity' : 'Silent',
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            return CustomPaint(
              painter: _WaveBarsPainter(
                progress: _c.value,
                active: widget.active,
                barCount: widget.barCount,
                color: AudioCallTheme.accent,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WaveBarsPainter extends CustomPainter {
  _WaveBarsPainter({
    required this.progress,
    required this.active,
    required this.barCount,
    required this.color,
  });

  final double progress;
  final bool active;
  final int barCount;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: active ? 0.9 : 0.28);
    final gap = 4.0;
    final barW = (size.width - gap * (barCount - 1)) / barCount;
    for (var i = 0; i < barCount; i++) {
      final phase = progress * math.pi * 2 + i * 0.45;
      final amp = active ? (0.25 + (math.sin(phase).abs() * 0.75)) : 0.18;
      final h = size.height * amp;
      final x = i * (barW + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, (size.height - h) / 2, barW, h),
        const Radius.circular(99),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveBarsPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.active != active;
}
