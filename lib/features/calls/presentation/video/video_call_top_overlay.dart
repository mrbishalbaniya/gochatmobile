import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../models/call_models.dart';
import 'video_call_theme.dart';

class VideoCallTopOverlay extends StatelessWidget {
  const VideoCallTopOverlay({
    super.key,
    required this.visible,
    required this.name,
    required this.status,
    required this.quality,
    required this.encrypted,
    required this.recording,
    required this.online,
    required this.onMinimize,
    required this.onParticipants,
    required this.onMore,
    this.debugBitrate,
  });

  final bool visible;
  final String name;
  final String status;
  final CallNetworkQuality quality;
  final bool encrypted;
  final bool recording;
  final bool online;
  final VoidCallback onMinimize;
  final VoidCallback onParticipants;
  final VoidCallback onMore;
  final String? debugBitrate;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnimatedSlide(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      offset: visible ? Offset.zero : const Offset(0, -0.35),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: visible ? 1 : 0,
        child: IgnorePointer(
          ignoring: !visible,
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, top + 8, 14, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                  decoration: BoxDecoration(
                    color: VideoCallTheme.glass,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  child: Row(
                    children: [
                      _Avatar(name: name, online: online),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF60A5FA)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    status,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _QualityChip(quality: quality),
                                if (encrypted) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.lock_rounded, size: 12, color: VideoCallTheme.encrypt),
                                ],
                                if (recording) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                                  ),
                                ],
                              ],
                            ),
                            if (debugBitrate != null)
                              Text(debugBitrate!, style: const TextStyle(color: Colors.white38, fontSize: 10)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Participants',
                        visualDensity: VisualDensity.compact,
                        onPressed: onParticipants,
                        icon: const Icon(Icons.groups_rounded, color: Colors.white70),
                      ),
                      IconButton(
                        tooltip: 'Picture in picture',
                        visualDensity: VisualDensity.compact,
                        onPressed: onMinimize,
                        icon: const Icon(Icons.picture_in_picture_alt_rounded, color: Colors.white70),
                      ),
                      IconButton(
                        tooltip: 'More',
                        visualDensity: VisualDensity.compact,
                        onPressed: onMore,
                        icon: const Icon(Icons.more_horiz_rounded, color: Colors.white70),
                      ),
                    ],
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

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.online});
  final String name;
  final bool online;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: VideoCallTheme.controlActive.withValues(alpha: 0.35),
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: online ? VideoCallTheme.success : Colors.white38,
              shape: BoxShape.circle,
              border: Border.all(color: VideoCallTheme.surface, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _QualityChip extends StatelessWidget {
  const _QualityChip({required this.quality});
  final CallNetworkQuality quality;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (quality) {
      CallNetworkQuality.excellent => ('Excellent', VideoCallTheme.success),
      CallNetworkQuality.good => ('Good', VideoCallTheme.success),
      CallNetworkQuality.fair => ('Fair', VideoCallTheme.warn),
      CallNetworkQuality.poor => ('Poor', VideoCallTheme.danger),
      CallNetworkQuality.unknown => ('—', Colors.white38),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }
}
