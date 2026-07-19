import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../models/call_models.dart';
import '../../../../providers/call_provider.dart';
import '../../../../providers/chat_provider.dart';
import '../../../security/crypto/crypto_service.dart';
import '../incoming_call_pane.dart';
import 'call_chat_overlay.dart';
import 'call_reaction_layer.dart';
import 'call_sheets.dart';
import 'local_preview_pip.dart';
import 'remote_video_stage.dart';
import 'video_call_control_bar.dart';
import 'video_call_theme.dart';
import 'video_call_top_overlay.dart';

String formatCallDuration(int sec) {
  final m = (sec ~/ 60).toString().padLeft(2, '0');
  final s = (sec % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Premium fullscreen video call experience.
class VideoCallScreen extends StatefulWidget {
  const VideoCallScreen({super.key});

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  bool _chromeVisible = true;
  bool _chatOpen = false;
  double _zoom = 1;
  double _baseZoom = 1;
  final _reactions = <CallReaction>[];
  final _chatMessages = <(String, String)>[];
  Timer? _hideTimer;
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bumpChrome();
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _bumpChrome() {
    if (!mounted) return;
    setState(() => _chromeVisible = true);
    _hideTimer?.cancel();
    final phase = context.read<CallProvider>().phase;
    if (phase == CallPhase.active) {
      _hideTimer = Timer(VideoCallTheme.chromeHideAfter, () {
        if (!mounted || _chatOpen) return;
        setState(() => _chromeVisible = false);
      });
    }
  }

  void _toggleChrome() {
    if (_chatOpen) return;
    if (_chromeVisible) {
      _hideTimer?.cancel();
      setState(() => _chromeVisible = false);
    } else {
      _bumpChrome();
    }
  }

  void _addReaction(String emoji) {
    final id = _uuid.v4();
    setState(() => _reactions.add(CallReaction(id: id, emoji: emoji, createdAt: DateTime.now())));
    Future<void>.delayed(const Duration(milliseconds: 2300), () {
      if (!mounted) return;
      setState(() => _reactions.removeWhere((e) => e.id == id));
    });
  }

  Future<void> _onMore(CallProvider call) async {
    final action = await showVideoMoreMenu(context);
    if (!mounted || action == null) return;
    switch (action) {
      case 'hold':
        await call.toggleHold();
      case 'audio':
        await call.switchToAudioOnly();
      case 'blur':
      case 'beauty':
      case 'bg':
      case 'captions':
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${action[0].toUpperCase()}${action.substring(1)} coming soon')),
        );
      case 'invite':
      case 'link':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invite / link sharing uses your existing call invite API')),
        );
      case 'report':
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks — issue noted')));
      case 'settings':
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Call settings coming soon')));
    }
    _bumpChrome();
  }

  String _status(CallProvider call) {
    switch (call.phase) {
      case CallPhase.outgoing:
        return 'Ringing…';
      case CallPhase.connecting:
        return 'Connecting…';
      case CallPhase.reconnecting:
        return 'Reconnecting…';
      case CallPhase.onHold:
        return 'On hold';
      case CallPhase.active:
        return formatCallDuration(call.elapsedSec);
      default:
        return call.phase.statusLabel;
    }
  }

  @override
  Widget build(BuildContext context) {
    final call = context.watch<CallProvider>();
    final phase = call.phase;

    if (phase == CallPhase.ended) {
      return VideoCallEndedPane(reason: call.endReason, duration: call.elapsedSec);
    }
    if (phase == CallPhase.incoming) {
      return IncomingCallPane(
        name: call.peerLabel(),
        video: true,
        onAccept: () => context.read<CallProvider>().acceptCall(),
        onDecline: () => context.read<CallProvider>().rejectCall(),
      );
    }

    final connecting = phase == CallPhase.connecting || phase == CallPhase.outgoing;
    final remoteCameraOff = false; // remote media state not always signaled; avatar handles missing stream
    final topInset = MediaQuery.paddingOf(context).top + 88;
    final bottomInset = MediaQuery.paddingOf(context).bottom + (_chromeVisible ? 120 : 28);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: VideoCallTheme.bg,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleChrome,
          onDoubleTap: () {
            HapticFeedback.lightImpact();
            setState(() => _zoom = _zoom > 1.05 ? 1.0 : 1.35);
            _bumpChrome();
          },
          onLongPress: () async {
            final emoji = await showReactionPicker(context);
            if (emoji != null) _addReaction(emoji);
          },
          onScaleStart: (_) => _baseZoom = _zoom,
          onScaleUpdate: (d) {
            if (d.pointerCount >= 2) {
              setState(() => _zoom = (_baseZoom * d.scale).clamp(1.0, 2.5));
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              RemoteVideoStage(
                renderer: call.remoteRenderer,
                peerName: call.peerLabel(),
                cameraOff: remoteCameraOff || !call.cameraOn && call.remoteRenderer.srcObject == null,
                connecting: connecting || phase == CallPhase.reconnecting,
                scale: _zoom,
              ),
              CallReactionLayer(reactions: _reactions),
              if (call.localRenderer.srcObject != null)
                LocalPreviewPip(
                  renderer: call.localRenderer,
                  mirror: call.mirrorLocal && !call.screenShare,
                  screenShare: call.screenShare,
                  visible: _chromeVisible || call.screenShare,
                  topInset: topInset,
                  bottomInset: bottomInset,
                ),
              CallNetworkBanner(
                quality: call.networkQuality,
                reconnecting: phase == CallPhase.reconnecting,
                message: call.error,
              ),
              VideoCallTopOverlay(
                visible: _chromeVisible,
                name: call.peerLabel(),
                status: _status(call),
                quality: call.networkQuality,
                encrypted: context.read<CryptoService>().callsAreE2ee,
                recording: false,
                online: phase == CallPhase.active,
                debugBitrate: call.networkQuality == CallNetworkQuality.unknown
                    ? null
                    : '${call.networkQuality.name} · ${context.read<CryptoService>().callSecurityLabel}',
                onMinimize: () => call.minimize(),
                onParticipants: () {
                  showParticipantsSheet(
                    context,
                    participants: call.participants,
                    nameOf: (id) => call.peerNameResolver?.call(id) ?? id,
                  );
                },
                onMore: () => _onMore(call),
              ),
              if (_chatOpen)
                CallChatOverlay(
                  messages: _chatMessages,
                  onClose: () => setState(() => _chatOpen = false),
                  onSend: (text) async {
                    setState(() => _chatMessages.add(('You', text)));
                    final convId = call.call?.call.conversationId;
                    final me = call.meIdGetter();
                    if (convId != null && me != null) {
                      try {
                        await context.read<ChatProvider>().sendText(text, meId: me);
                      } catch (_) {}
                    }
                  },
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: VideoCallControlBar(
                  visible: _chromeVisible && !_chatOpen,
                  muted: call.muted,
                  cameraOn: call.cameraOn,
                  speakerOn: call.speakerOn,
                  screenShare: call.screenShare,
                  unreadChat: 0,
                  onMute: () {
                    call.toggleMute();
                    _bumpChrome();
                  },
                  onCamera: () {
                    call.toggleCamera();
                    _bumpChrome();
                  },
                  onFlip: () {
                    call.flipCamera();
                    _bumpChrome();
                  },
                  onSpeaker: () {
                    call.toggleSpeaker();
                    _bumpChrome();
                  },
                  onShare: () {
                    call.toggleScreenShare();
                    _bumpChrome();
                  },
                  onChat: () {
                    setState(() {
                      _chatOpen = true;
                      _chromeVisible = true;
                    });
                  },
                  onReactions: () async {
                    final emoji = await showReactionPicker(context);
                    if (emoji != null) _addReaction(emoji);
                    _bumpChrome();
                  },
                  onMore: () => _onMore(call),
                  onEnd: () {
                    if (phase == CallPhase.outgoing) {
                      call.cancelOutgoing();
                    } else {
                      call.endCall();
                    }
                  },
                ),
              ),
              if (phase == CallPhase.outgoing || phase == CallPhase.connecting)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 150,
                  child: Center(
                    child: Text(
                      phase == CallPhase.outgoing ? 'Calling…' : 'Connecting media…',
                      style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class VideoCallEndedPane extends StatelessWidget {
  const VideoCallEndedPane({super.key, required this.reason, required this.duration});

  final CallEndReason reason;
  final int duration;

  @override
  Widget build(BuildContext context) {
    final title = reason.label.isEmpty ? 'Call ended' : reason.label;
    return Material(
      color: VideoCallTheme.bg,
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.85, end: 1),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
                child: Icon(
                  reason == CallEndReason.missed || reason == CallEndReason.declined
                      ? Icons.call_missed_rounded
                      : Icons.call_end_rounded,
                  color: Colors.white70,
                  size: 36,
                ),
              ),
              const SizedBox(height: 18),
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
              if (duration > 0) ...[
                const SizedBox(height: 8),
                Text(formatCallDuration(duration), style: const TextStyle(color: Colors.white54, fontSize: 16)),
              ],
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_rounded, size: 14, color: VideoCallTheme.encrypt),
                  const SizedBox(width: 6),
                  Text(
                    context.read<CryptoService>().callSecurityLabel,
                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
