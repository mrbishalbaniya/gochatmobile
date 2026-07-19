import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'video_call_theme.dart';

/// Fullscreen remote video with avatar fallback while loading / camera off.
class RemoteVideoStage extends StatelessWidget {
  const RemoteVideoStage({
    super.key,
    required this.renderer,
    required this.peerName,
    required this.cameraOff,
    required this.connecting,
    this.scale = 1,
  });

  final RTCVideoRenderer renderer;
  final String peerName;
  final bool cameraOff;
  final bool connecting;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final hasStream = renderer.srcObject != null && !cameraOff;

    return ColoredBox(
      color: VideoCallTheme.bg,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: hasStream
            ? KeyedSubtree(
                key: ValueKey('remote-${renderer.srcObject?.id}'),
                child: Transform.scale(
                  scale: scale.clamp(1.0, 2.5),
                  child: RTCVideoView(
                    renderer,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  ),
                ),
              )
            : KeyedSubtree(
                key: const ValueKey('remote-avatar'),
                child: _AvatarFallback(name: peerName, connecting: connecting, cameraOff: cameraOff),
              ),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.name, required this.connecting, required this.cameraOff});

  final String name;
  final bool connecting;
  final bool cameraOff;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.4),
          radius: 1.1,
          colors: [Color(0xFF3A2030), VideoCallTheme.bg],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 128,
              height: 128,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    VideoCallTheme.controlActive.withValues(alpha: 0.9),
                    const Color(0xFFD4A574),
                  ],
                ),
                boxShadow: VideoCallTheme.softShadow,
              ),
              child: Text(initial, style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 20),
            Text(name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(
              connecting
                  ? 'Connecting…'
                  : cameraOff
                      ? 'Camera is off'
                      : 'Waiting for video…',
              style: const TextStyle(color: Colors.white60),
            ),
            if (connecting) ...[
              const SizedBox(height: 18),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white70),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
