import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/pulse_theme.dart';

class CallControlsBar extends StatelessWidget {
  const CallControlsBar({
    super.key,
    required this.video,
    required this.muted,
    required this.speakerOn,
    required this.cameraOn,
    required this.screenShare,
    required this.onHold,
    required this.raisedHand,
    required this.onMute,
    required this.onSpeaker,
    required this.onCamera,
    required this.onShare,
    required this.onFlip,
    required this.onHoldToggle,
    required this.onRaiseHand,
    required this.onSwitchMode,
    required this.onEnd,
  });

  final bool video;
  final bool muted;
  final bool speakerOn;
  final bool cameraOn;
  final bool screenShare;
  final bool onHold;
  final bool raisedHand;
  final VoidCallback onMute;
  final VoidCallback onSpeaker;
  final VoidCallback onCamera;
  final VoidCallback onShare;
  final VoidCallback onFlip;
  final VoidCallback onHoldToggle;
  final VoidCallback onRaiseHand;
  final VoidCallback onSwitchMode;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 14,
        children: [
          CallControlButton(
            icon: muted ? Icons.mic_off_rounded : Icons.mic_rounded,
            label: muted ? 'Unmute' : 'Mute',
            onTap: onMute,
            active: muted,
          ),
          CallControlButton(
            icon: speakerOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            label: 'Speaker',
            onTap: onSpeaker,
            active: speakerOn,
          ),
          CallControlButton(
            icon: Icons.bluetooth_audio_rounded,
            label: 'Audio',
            onTap: onSpeaker,
            tooltip: 'Toggle speaker / earpiece routing',
          ),
          if (video) ...[
            CallControlButton(
              icon: cameraOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
              label: 'Camera',
              onTap: onCamera,
              active: !cameraOn,
            ),
            CallControlButton(
              icon: Icons.present_to_all_rounded,
              label: 'Share',
              onTap: onShare,
              active: screenShare,
            ),
            CallControlButton(
              icon: Icons.cameraswitch_rounded,
              label: 'Flip',
              onTap: onFlip,
            ),
          ],
          CallControlButton(
            icon: video ? Icons.call_rounded : Icons.videocam_rounded,
            label: video ? 'Voice' : 'Video',
            onTap: onSwitchMode,
          ),
          CallControlButton(
            icon: onHold ? Icons.play_arrow_rounded : Icons.pause_rounded,
            label: onHold ? 'Resume' : 'Hold',
            onTap: onHoldToggle,
            active: onHold,
          ),
          CallControlButton(
            icon: Icons.back_hand_rounded,
            label: 'Hand',
            onTap: onRaiseHand,
            active: raisedHand,
          ),
          CallControlButton(
            icon: Icons.call_end_rounded,
            label: 'End',
            color: Colors.red,
            onTap: onEnd,
          ),
        ],
      ),
    );
  }
}

class CallControlButton extends StatelessWidget {
  const CallControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.active = false,
    this.tooltip,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool active;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? (active ? PulseColors.primary : Colors.white24);
    return Semantics(
      button: true,
      label: tooltip ?? label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: bg,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                HapticFeedback.selectionClick();
                onTap();
              },
              child: SizedBox(
                width: 56,
                height: 56,
                child: Icon(icon, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }
}
