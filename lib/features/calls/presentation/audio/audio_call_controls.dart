import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio_call_theme.dart';

class AudioCallControlBar extends StatelessWidget {
  const AudioCallControlBar({
    super.key,
    required this.muted,
    required this.speakerOn,
    required this.held,
    required this.route,
    required this.onMute,
    required this.onSpeaker,
    required this.onRoute,
    required this.onHoldToggle,
    required this.onKeypad,
    required this.onChat,
    required this.onVideo,
    required this.onEnd,
    this.recording = false,
    this.onRecord,
  });

  final bool muted;
  final bool speakerOn;
  final bool held;
  final AudioOutputRoute route;
  final VoidCallback onMute;
  final VoidCallback onSpeaker;
  final VoidCallback onRoute;
  final VoidCallback onHoldToggle;
  final VoidCallback onKeypad;
  final VoidCallback onChat;
  final VoidCallback onVideo;
  final VoidCallback onEnd;
  final bool recording;
  final VoidCallback? onRecord;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottom + 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              color: AudioCallTheme.glass,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _Btn(
                    icon: muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    label: muted ? 'Unmute' : 'Mute',
                    active: muted,
                    onTap: onMute,
                  ),
                  _Btn(
                    icon: route.icon,
                    label: route.label,
                    active: route != AudioOutputRoute.earpiece,
                    onTap: onRoute,
                  ),
                  _Btn(
                    icon: Icons.volume_up_rounded,
                    label: 'Speaker',
                    active: speakerOn,
                    onTap: onSpeaker,
                  ),
                  _Btn(
                    icon: held ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    label: held ? 'Resume' : 'Hold',
                    active: held,
                    onTap: onHoldToggle,
                  ),
                  _Btn(icon: Icons.dialpad_rounded, label: 'Keypad', onTap: onKeypad),
                  _Btn(icon: Icons.chat_bubble_outline_rounded, label: 'Chat', onTap: onChat),
                  _Btn(icon: Icons.videocam_rounded, label: 'Video', onTap: onVideo),
                  if (onRecord != null)
                    _Btn(
                      icon: Icons.fiber_manual_record,
                      label: recording ? 'Stop' : 'Record',
                      active: recording,
                      onTap: onRecord!,
                    ),
                  _Btn(
                    icon: Icons.call_end_rounded,
                    label: 'End',
                    color: AudioCallTheme.danger,
                    onTap: onEnd,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Btn extends StatefulWidget {
  const _Btn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Color? color;

  @override
  State<_Btn> createState() => _BtnState();
}

class _BtnState extends State<_Btn> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    final bg = widget.color ?? (widget.active ? AudioCallTheme.accent : const Color(0xCC1E1824));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Semantics(
        button: true,
        label: widget.label,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTapDown: (_) => setState(() => _scale = 0.9),
              onTapCancel: () => setState(() => _scale = 1),
              onTapUp: (_) {
                setState(() => _scale = 1);
                HapticFeedback.selectionClick();
                widget.onTap();
              },
              child: AnimatedScale(
                scale: _scale,
                duration: const Duration(milliseconds: 110),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                  child: Icon(widget.icon, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(widget.label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
