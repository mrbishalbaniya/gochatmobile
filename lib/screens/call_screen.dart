import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';

import '../models/call_models.dart';
import '../providers/call_provider.dart';
import '../theme/pulse_theme.dart';

class CallOverlay extends StatelessWidget {
  const CallOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final call = context.watch<CallProvider>();
    if (!call.inCall) return const SizedBox.shrink();
    return const Positioned.fill(child: CallScreen());
  }
}

class CallScreen extends StatelessWidget {
  const CallScreen({super.key});

  String _mmss(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final call = context.watch<CallProvider>();
    final video = call.isVideo;
    final phase = call.phase;

    String status;
    switch (phase) {
      case CallPhase.incoming:
        status = 'Incoming';
        break;
      case CallPhase.outgoing:
        status = 'Calling…';
        break;
      case CallPhase.connecting:
        status = 'Connecting…';
        break;
      case CallPhase.active:
        status = _mmss(call.elapsedSec);
        break;
      default:
        status = '';
    }

    return Material(
      color: const Color(0xFF0C0A0B),
      child: SafeArea(
        child: Stack(
          children: [
            if (video)
              Positioned.fill(
                child: call.remoteRenderer.srcObject != null
                    ? RTCVideoView(
                        call.remoteRenderer,
                        key: ValueKey(call.remoteRenderer.srcObject?.id),
                        objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                      )
                    : const ColoredBox(
                        color: Color(0xFF0C0A0B),
                        child: Center(
                          child: Text(
                            'Waiting for video…',
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                      ),
              )
            else
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topCenter,
                      radius: 1.1,
                      colors: [Color(0xFF3A1F2A), Color(0xFF0C0A0B)],
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: PulseColors.primary.withValues(alpha: 0.2),
                          ),
                          child: Text(
                            (call.call?.call.callType ?? 'C')[0].toUpperCase(),
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w600,
                              color: PulseColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(status, style: const TextStyle(color: Colors.white70, fontSize: 18)),
                      ],
                    ),
                  ),
                ),
              ),
            if (video && call.localRenderer.srcObject != null)
              Positioned(
                right: 16,
                bottom: 140,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 100,
                    height: 140,
                    child: RTCVideoView(
                      call.localRenderer,
                      key: ValueKey('local-${call.localRenderer.srcObject?.id}-${call.screenShare}'),
                      mirror: !call.screenShare,
                      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              top: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PULSE',
                    style: TextStyle(
                      color: Colors.white38,
                      letterSpacing: 3,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${phase == CallPhase.incoming ? 'Incoming' : phase == CallPhase.outgoing ? 'Ringing' : 'In call'}'
                    '${video ? ' · Video' : ' · Voice'}',
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
                  ),
                  if (phase == CallPhase.active)
                    Text(status, style: const TextStyle(color: Colors.white60)),
                  if (call.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(call.error!, style: const TextStyle(color: Colors.redAccent)),
                    ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 28,
              child: phase == CallPhase.incoming
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Control(
                          icon: Icons.call_end,
                          label: 'Decline',
                          color: Colors.red,
                          onTap: () => context.read<CallProvider>().rejectCall(),
                        ),
                        const SizedBox(width: 36),
                        _Control(
                          icon: Icons.call,
                          label: 'Accept',
                          color: Colors.green,
                          onTap: () => context.read<CallProvider>().acceptCall(),
                        ),
                      ],
                    )
                  : Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 18,
                      runSpacing: 16,
                      children: [
                        _Control(
                          icon: call.muted ? Icons.mic_off : Icons.mic,
                          label: call.muted ? 'Unmute' : 'Mute',
                          onTap: () => context.read<CallProvider>().toggleMute(),
                        ),
                        _Control(
                          icon: call.speakerOn ? Icons.volume_up : Icons.volume_off,
                          label: 'Speaker',
                          active: call.speakerOn,
                          onTap: () => context.read<CallProvider>().toggleSpeaker(),
                        ),
                        if (video)
                          _Control(
                            icon: call.cameraOn ? Icons.videocam : Icons.videocam_off,
                            label: 'Camera',
                            onTap: () => context.read<CallProvider>().toggleCamera(),
                          ),
                        if (video)
                          _Control(
                            icon: Icons.present_to_all,
                            label: 'Share',
                            active: call.screenShare,
                            onTap: () => context.read<CallProvider>().toggleScreenShare(),
                          ),
                        if (video)
                          _Control(
                            icon: Icons.cameraswitch,
                            label: 'Flip',
                            onTap: () => context.read<CallProvider>().flipCamera(),
                          ),
                        _Control(
                          icon: Icons.call_end,
                          label: 'End',
                          color: Colors.red,
                          onTap: () => context.read<CallProvider>().endCall(),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Control extends StatelessWidget {
  const _Control({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? (active ? PulseColors.primary : Colors.white24);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: bg,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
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
    );
  }
}
