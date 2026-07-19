import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/pulse_theme.dart';

/// Premium incoming call experience with pulse rings + accept/decline.
class IncomingCallPane extends StatefulWidget {
  const IncomingCallPane({
    super.key,
    required this.name,
    required this.video,
    required this.onAccept,
    required this.onDecline,
  });

  final String name;
  final bool video;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  State<IncomingCallPane> createState() => _IncomingCallPaneState();
}

class _IncomingCallPaneState extends State<IncomingCallPane> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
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
        color: const Color(0xFF0C0A0B),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 48),
              Text(
                widget.video ? 'Incoming video call' : 'Incoming voice call',
                style: const TextStyle(color: Colors.white54, letterSpacing: 0.5),
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) {
                  final t = _pulse.value;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      for (final scale in [1.0 + t * 0.55, 1.25 + t * 0.45])
                        Container(
                          width: 140 * scale,
                          height: 140 * scale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: PulseColors.primary.withValues(alpha: 0.25 * (1 - t))),
                          ),
                        ),
                      child!,
                    ],
                  );
                },
                child: Container(
                  width: 120,
                  height: 120,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [PulseColors.primary, PulseColors.primary.withValues(alpha: 0.6)],
                    ),
                  ),
                  child: Text(
                    widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
                    style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(widget.name, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_rounded, color: Colors.lightBlueAccent, size: 18),
                  SizedBox(width: 6),
                  Text('Pulse', style: TextStyle(color: Colors.white54)),
                ],
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _RoundAction(
                      color: Colors.red,
                      icon: Icons.call_end_rounded,
                      label: 'Decline',
                      onTap: widget.onDecline,
                    ),
                    _RoundAction(
                      color: Colors.green,
                      icon: Icons.call_rounded,
                      label: 'Accept',
                      onTap: widget.onAccept,
                      large: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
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
    final size = large ? 72.0 : 64.0;
    return Semantics(
      button: true,
      label: label,
      child: Column(
        children: [
          Material(
            color: color,
            shape: const CircleBorder(),
            elevation: 4,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                HapticFeedback.mediumImpact();
                onTap();
              },
              child: SizedBox(width: size, height: size, child: Icon(icon, color: Colors.white, size: large ? 32 : 28)),
            ),
          ),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}
