import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../models/call_models.dart';
import '../../../../providers/call_provider.dart';
import '../../../../providers/chat_provider.dart';
import '../video/call_chat_overlay.dart';
import '../video/call_reaction_layer.dart';
import '../video/video_call_screen.dart' show VideoCallEndedPane, formatCallDuration;
import 'audio_call_controls.dart';
import 'audio_call_theme.dart';
import 'audio_device_sheet.dart';
import 'call_avatar.dart';
import 'incoming_audio_call.dart';

/// Premium fullscreen voice call experience.
class AudioCallScreen extends StatefulWidget {
  const AudioCallScreen({super.key});

  @override
  State<AudioCallScreen> createState() => _AudioCallScreenState();
}

class _AudioCallScreenState extends State<AudioCallScreen> {
  bool _chatOpen = false;
  bool _keypadOpen = false;
  bool _recordingHint = false;
  String _dialed = '';
  final _reactions = <CallReaction>[];
  final _chatMessages = <(String, String)>[];
  final _uuid = const Uuid();

  void _addReaction(String emoji) {
    final id = _uuid.v4();
    setState(() => _reactions.add(CallReaction(id: id, emoji: emoji, createdAt: DateTime.now())));
    Future<void>.delayed(const Duration(milliseconds: 2300), () {
      if (!mounted) return;
      setState(() => _reactions.removeWhere((e) => e.id == id));
    });
  }

  String _status(CallProvider call) {
    switch (call.phase) {
      case CallPhase.outgoing:
        return 'Calling…';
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

  Future<void> _pickRoute(CallProvider call) async {
    final picked = await showAudioDeviceSheet(context, current: call.audioRoute);
    if (picked != null) await call.setAudioRoute(picked);
  }

  @override
  Widget build(BuildContext context) {
    final call = context.watch<CallProvider>();
    final phase = call.phase;

    if (phase == CallPhase.ended) {
      return VideoCallEndedPane(reason: call.endReason, duration: call.elapsedSec);
    }

    if (phase == CallPhase.incoming) {
      return IncomingAudioCallPane(
        name: call.peerLabel(),
        onAccept: () => context.read<CallProvider>().acceptCall(),
        onDecline: () => context.read<CallProvider>().rejectCall(),
        onQuickReply: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Quick reply — open chat after declining')),
          );
        },
      );
    }

    final speaking = phase == CallPhase.active && !call.muted && !call.onHold;
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: AudioCallTheme.bg,
        child: GestureDetector(
          onDoubleTap: () async {
            final emoji = await showReactionPicker(context);
            if (emoji != null) _addReaction(emoji);
          },
          onLongPress: () async {
            final emoji = await showReactionPicker(context);
            if (emoji != null) _addReaction(emoji);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.55),
                    radius: 1.2,
                    colors: [Color(0xFF3A2030), AudioCallTheme.bg],
                  ),
                ),
              ),
              CallReactionLayer(reactions: _reactions),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, top > 0 ? 4 : 12, 8, 0),
                      child: Row(
                        children: [
                          const Text(
                            'PULSE',
                            style: TextStyle(color: Colors.white38, letterSpacing: 3, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          _QualityPill(quality: call.networkQuality),
                          IconButton(
                            tooltip: 'Minimize',
                            onPressed: call.minimize,
                            icon: const Icon(Icons.picture_in_picture_alt_rounded, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(flex: 2),
                    CallAvatar(
                      name: call.peerLabel(),
                      speaking: speaking,
                      muted: call.muted,
                      online: phase == CallPhase.active,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          call.peerLabel(),
                          style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.verified_rounded, color: Color(0xFF60A5FA), size: 20),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(_status(call), style: const TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_rounded, size: 14, color: AudioCallTheme.encrypt),
                        const SizedBox(width: 6),
                        Text(
                          call.audioRoute.label,
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        if (call.muted) ...[
                          const SizedBox(width: 10),
                          const Text('Muted', style: TextStyle(color: AudioCallTheme.warn, fontSize: 12)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 36),
                      child: VoiceWaveform(active: speaking, height: 44),
                    ),
                    if (phase == CallPhase.reconnecting || call.networkQuality == CallNetworkQuality.poor)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AudioCallTheme.warn.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (phase == CallPhase.reconnecting)
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black87),
                                )
                              else
                                const Icon(Icons.signal_cellular_connected_no_internet_4_bar_rounded, size: 16, color: Colors.black87),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  phase == CallPhase.reconnecting
                                      ? 'Reconnecting… recovering audio'
                                      : 'Poor connection — audio quality may drop',
                                  style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_dialed.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_dialed, style: const TextStyle(color: Colors.white54, letterSpacing: 2)),
                      ),
                    const Spacer(flex: 3),
                    if (!_chatOpen && !_keypadOpen)
                      AudioCallControlBar(
                        muted: call.muted,
                        speakerOn: call.speakerOn,
                        held: call.onHold,
                        route: call.audioRoute,
                        recording: _recordingHint,
                        onMute: call.toggleMute,
                        onSpeaker: call.toggleSpeaker,
                        onRoute: () => _pickRoute(call),
                        onHoldToggle: call.toggleHold,
                        onKeypad: () => setState(() => _keypadOpen = true),
                        onChat: () => setState(() => _chatOpen = true),
                        onVideo: call.switchToVideo,
                        onRecord: () {
                          setState(() => _recordingHint = !_recordingHint);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(_recordingHint
                                  ? 'Recording placeholder — enable when backend supports it'
                                  : 'Recording stopped'),
                            ),
                          );
                        },
                        onEnd: () {
                          if (phase == CallPhase.outgoing) {
                            call.cancelOutgoing();
                          } else {
                            call.endCall();
                          }
                        },
                      ),
                  ],
                ),
              ),
              if (_keypadOpen)
                AudioKeypadOverlay(
                  onDigit: (d) => setState(() => _dialed = '$_dialed$d'),
                  onClose: () => setState(() => _keypadOpen = false),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _QualityPill extends StatelessWidget {
  const _QualityPill({required this.quality});
  final CallNetworkQuality quality;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (quality) {
      CallNetworkQuality.excellent => ('Excellent', AudioCallTheme.success),
      CallNetworkQuality.good => ('Good', AudioCallTheme.success),
      CallNetworkQuality.fair => ('Fair', AudioCallTheme.warn),
      CallNetworkQuality.poor => ('Poor', AudioCallTheme.danger),
      CallNetworkQuality.unknown => ('Secure', AudioCallTheme.encrypt),
    };
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
