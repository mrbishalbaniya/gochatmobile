import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'video_call_theme.dart';

class VideoCallControlBar extends StatelessWidget {
  const VideoCallControlBar({
    super.key,
    required this.visible,
    required this.muted,
    required this.cameraOn,
    required this.speakerOn,
    required this.screenShare,
    required this.onMute,
    required this.onCamera,
    required this.onFlip,
    required this.onSpeaker,
    required this.onShare,
    required this.onChat,
    required this.onReactions,
    required this.onMore,
    required this.onEnd,
    this.unreadChat = 0,
  });

  final bool visible;
  final bool muted;
  final bool cameraOn;
  final bool speakerOn;
  final bool screenShare;
  final VoidCallback onMute;
  final VoidCallback onCamera;
  final VoidCallback onFlip;
  final VoidCallback onSpeaker;
  final VoidCallback onShare;
  final VoidCallback onChat;
  final VoidCallback onReactions;
  final VoidCallback onMore;
  final VoidCallback onEnd;
  final int unreadChat;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return AnimatedSlide(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      offset: visible ? Offset.zero : const Offset(0, 0.55),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: visible ? 1 : 0,
        child: IgnorePointer(
          ignoring: !visible,
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, bottom + 14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  decoration: BoxDecoration(
                    color: VideoCallTheme.glass,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    boxShadow: VideoCallTheme.softShadow,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        VideoControlButton(
                          icon: muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                          label: 'Mute',
                          active: muted,
                          onTap: onMute,
                        ),
                        const SizedBox(width: 8),
                        VideoControlButton(
                          icon: cameraOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                          label: 'Camera',
                          active: !cameraOn,
                          onTap: onCamera,
                        ),
                        const SizedBox(width: 8),
                        VideoControlButton(
                          icon: Icons.cameraswitch_rounded,
                          label: 'Flip',
                          onTap: onFlip,
                        ),
                        const SizedBox(width: 8),
                        VideoControlButton(
                          icon: speakerOn ? Icons.volume_up_rounded : Icons.hearing_rounded,
                          label: 'Audio',
                          active: speakerOn,
                          onTap: onSpeaker,
                        ),
                        const SizedBox(width: 8),
                        VideoControlButton(
                          icon: Icons.present_to_all_rounded,
                          label: 'Share',
                          active: screenShare,
                          onTap: onShare,
                        ),
                        const SizedBox(width: 8),
                        VideoControlButton(
                          icon: Icons.chat_bubble_rounded,
                          label: 'Chat',
                          badge: unreadChat > 0 ? '$unreadChat' : null,
                          onTap: onChat,
                        ),
                        const SizedBox(width: 8),
                        VideoControlButton(
                          icon: Icons.emoji_emotions_outlined,
                          label: 'React',
                          onTap: onReactions,
                        ),
                        const SizedBox(width: 8),
                        VideoControlButton(
                          icon: Icons.more_horiz_rounded,
                          label: 'More',
                          onTap: onMore,
                        ),
                        const SizedBox(width: 8),
                        VideoControlButton(
                          icon: Icons.call_end_rounded,
                          label: 'End',
                          color: VideoCallTheme.danger,
                          onTap: onEnd,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VideoControlButton extends StatefulWidget {
  const VideoControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.color,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Color? color;
  final String? badge;

  @override
  State<VideoControlButton> createState() => _VideoControlButtonState();
}

class _VideoControlButtonState extends State<VideoControlButton> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    final bg = widget.color ?? (widget.active ? VideoCallTheme.controlActive : VideoCallTheme.control);
    return Semantics(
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
              duration: const Duration(milliseconds: 120),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: bg,
                      shape: BoxShape.circle,
                      boxShadow: widget.color != null ? VideoCallTheme.softShadow : null,
                    ),
                    child: Icon(widget.icon, color: Colors.white, size: 22),
                  ),
                  if (widget.badge != null)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: VideoCallTheme.controlActive,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(widget.badge!, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(widget.label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        ],
      ),
    );
  }
}
