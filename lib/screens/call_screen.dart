import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/calls/presentation/audio/audio_call_screen.dart';
import '../features/calls/presentation/call_history_screen.dart';
import '../features/calls/presentation/video/video_call_screen.dart';
import '../models/call_models.dart';
import '../providers/call_provider.dart';
import '../theme/pulse_theme.dart';

class CallOverlay extends StatelessWidget {
  const CallOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final call = context.watch<CallProvider>();
    if (!call.inCall) return const SizedBox.shrink();
    if (call.minimized && call.phase != CallPhase.incoming && call.phase != CallPhase.ended) {
      return const Positioned(
        right: 12,
        top: 72,
        child: Material(
          type: MaterialType.transparency,
          child: _MinimizedCallBubble(),
        ),
      );
    }
    // Nested Navigator supplies Overlay (tooltips) + route context (sheets)
    // because CallOverlay is mounted outside MaterialApp's navigator in [PulseApp].
    return const Positioned.fill(
      child: _CallNavigatorHost(),
    );
  }
}

class _CallNavigatorHost extends StatelessWidget {
  const _CallNavigatorHost();

  @override
  Widget build(BuildContext context) {
    return Navigator(
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => const CallScreen(),
      ),
    );
  }
}

class _MinimizedCallBubble extends StatelessWidget {
  const _MinimizedCallBubble();

  @override
  Widget build(BuildContext context) {
    final call = context.watch<CallProvider>();
    return Material(
      elevation: 12,
      borderRadius: BorderRadius.circular(20),
      color: const Color(0xEE16121A),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.read<CallProvider>().expand(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                call.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                color: PulseColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                call.phase == CallPhase.active
                    ? formatCallDuration(call.elapsedSec)
                    : call.phase.statusLabel,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 8),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => context.read<CallProvider>().endCall(),
                icon: const Icon(Icons.call_end, color: Colors.redAccent, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Routes video → [VideoCallScreen], voice → [AudioCallScreen].
class CallScreen extends StatelessWidget {
  const CallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final call = context.watch<CallProvider>();
    final isVideoCall = call.call?.call.callType == 'video' || call.isVideo;

    if (isVideoCall) {
      return const VideoCallScreen();
    }
    return const AudioCallScreen();
  }
}

void openCallHistory(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CallHistoryScreen()));
}
