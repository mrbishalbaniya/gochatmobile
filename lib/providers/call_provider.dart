import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../features/calls/domain/call_history.dart';
import '../features/calls/domain/call_network_monitor.dart';
import '../features/calls/domain/call_permissions.dart';
import '../features/calls/presentation/audio/audio_call_theme.dart';
import '../models/call_models.dart';
import '../notifications/notification_service.dart';
import '../services/call_api.dart';
import '../services/call_socket.dart';
import '../webrtc/call_audio.dart';
import '../webrtc/peer_session.dart';

class CallProvider extends ChangeNotifier {
  CallProvider({
    required this.callApi,
    required this.callSocket,
    required this.notifications,
    required this.meIdGetter,
    this.peerNameResolver,
  }) {
    callSocket.addHandler(_onEvent);
    peer = PeerSession(
      callApi: callApi,
      sendSignal: (msg) => callSocket.send(msg),
    );
    peer.onLocalStream = (s) async {
      localRenderer.srcObject = null;
      localRenderer.srcObject = s;
      notifyListeners();
    };
    peer.onRemoteStream = (s) async {
      remoteRenderer.srcObject = null;
      remoteRenderer.srcObject = s;
      CallAudio.applyRemoteStream(s);
      notifyListeners();
    };
    peer.onConnectionState = _onPcState;
    peer.onIceConnectionState = _onIceState;
    _network.onQuality.listen((q) {
      if (!inCall) return;
      if (q == CallNetworkQuality.poor && phase == CallPhase.active) {
        phase = CallPhase.reconnecting;
        notifyListeners();
        _attemptIceRestart();
      } else if (q != CallNetworkQuality.poor && phase == CallPhase.reconnecting) {
        // wait for PC connected callback
        notifyListeners();
      }
    });
  }

  final CallApi callApi;
  final CallSocket callSocket;
  final NotificationService notifications;
  final String? Function() meIdGetter;
  /// Optional: resolve userId → display name for call chrome / history.
  final String? Function(String userId)? peerNameResolver;

  late final PeerSession peer;
  final localRenderer = RTCVideoRenderer();
  final remoteRenderer = RTCVideoRenderer();
  final _permissions = const CallPermissions();
  final _network = CallNetworkMonitor();

  CallPhase phase = CallPhase.idle;
  CallView? call;
  String? remoteUserId;
  bool muted = false;
  bool cameraOn = true;
  bool screenShare = false;
  bool speakerOn = true;
  bool onHold = false;
  bool raisedHand = false;
  bool minimized = false;
  bool mirrorLocal = true;
  AudioOutputRoute audioRoute = AudioOutputRoute.speaker;
  String? error;
  CallEndReason endReason = CallEndReason.none;
  CallNetworkQuality networkQuality = CallNetworkQuality.unknown;
  String? remoteDisplayName;
  List<CallRecord> history = [];
  List<MissedCallRecord> missedCalls = [];
  bool loadingHistory = false;

  bool _offerSent = false;
  bool _renderersReady = false;
  bool _iceRestarting = false;
  DateTime? _activeSince;
  Timer? _ticker;
  Timer? _ringTimeout;
  Timer? _endedDismiss;
  Timer? _statsTimer;
  int elapsedSec = 0;

  bool get inCall => phase.isLive || phase == CallPhase.ended;
  bool get isVideo => call?.call.callType == 'video' || (cameraOn && peer.localStream?.getVideoTracks().isNotEmpty == true);
  bool get isGroup => call?.call.isGroup == true;
  List<CallParticipant> get participants => call?.participants ?? const [];

  Future<void> initRenderers() async {
    if (_renderersReady) return;
    await localRenderer.initialize();
    await remoteRenderer.initialize();
    _renderersReady = true;
  }

  String peerLabel() {
    if (remoteDisplayName != null && remoteDisplayName!.trim().isNotEmpty) return remoteDisplayName!;
    final id = remoteUserId;
    if (id != null && peerNameResolver != null) {
      final n = peerNameResolver!(id);
      if (n != null && n.isNotEmpty) return n;
    }
    return isVideo ? 'Video call' : 'Voice call';
  }

  Future<void> startCall({
    required String callType,
    required List<String> participantIds,
    String? conversationId,
    bool isGroup = false,
    String? displayName,
  }) async {
    final me = meIdGetter();
    if (me == null) return;
    error = null;
    endReason = CallEndReason.none;
    remoteDisplayName = displayName;
    minimized = false;

    final perm = await _permissions.ensure(video: callType == 'video', bluetooth: true);
    if (!perm.granted) {
      error = perm.message;
      notifyListeners();
      return;
    }
    await initRenderers();
    await CallAudio.ensureConfigured(video: callType == 'video');
    speakerOn = true;
    _network.start();

    try {
      final view = await callApi.start(
        callType: callType,
        participantIds: participantIds,
        conversationId: conversationId,
        isGroup: isGroup || participantIds.length > 1,
      );
      call = view;
      remoteUserId = view.otherUserId(me);
      cameraOn = callType == 'video' || view.call.callType == 'video';
      _offerSent = false;
      notifyListeners();
      callSocket.send({'type': 'join-call', 'callId': view.call.id});
      _armRingTimeout();

      if (view.joinedExisting ||
          (view.call.initiatorId != me &&
              (view.call.status == 'active' || view.call.status == 'connecting'))) {
        phase = CallPhase.connecting;
        notifyListeners();
        if (remoteUserId != null) {
          await peer.attachLocal(
            video: view.call.callType == 'video',
            callId: view.call.id,
            remoteUserId: remoteUserId!,
          );
        }
        return;
      }

      phase = CallPhase.outgoing;
      HapticFeedback.lightImpact();
      notifyListeners();
      if (remoteUserId != null) {
        await peer.attachLocal(
          video: callType == 'video',
          callId: view.call.id,
          remoteUserId: remoteUserId!,
        );
      }
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      endReason = CallEndReason.failed;
      await _reset();
    }
  }

  Future<void> acceptCall() async {
    final me = meIdGetter();
    final c = call;
    if (me == null || c == null) return;
    await notifications.cancelCall();
    _ringTimeout?.cancel();
    final perm = await _permissions.ensure(video: c.call.callType == 'video', bluetooth: true);
    if (!perm.granted) {
      error = perm.message ?? 'Permission denied';
      notifyListeners();
      return;
    }
    await initRenderers();
    await CallAudio.ensureConfigured(video: c.call.callType == 'video');
    speakerOn = true;
    minimized = false;
    _network.start();
    try {
      phase = CallPhase.connecting;
      HapticFeedback.mediumImpact();
      notifyListeners();
      final view = await callApi.accept(c.call.id);
      call = view;
      remoteUserId = view.otherUserId(me);
      callSocket.send({'type': 'accept', 'callId': c.call.id});
      if (remoteUserId != null) {
        await peer.attachLocal(
          video: c.call.callType == 'video',
          callId: c.call.id,
          remoteUserId: remoteUserId!,
        );
      }
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      endReason = CallEndReason.failed;
      await endCall();
    }
  }

  Future<void> rejectCall() async {
    final c = call;
    await notifications.cancelCall();
    await notifications.cancelOngoingCall();
    _ringTimeout?.cancel();
    endReason = CallEndReason.declined;
    if (c != null) {
      try {
        await callApi.reject(c.call.id);
      } catch (_) {}
      callSocket.send({'type': 'reject', 'callId': c.call.id});
    }
    await _showEndedThenReset();
  }

  Future<void> endCall({CallEndReason reason = CallEndReason.completed}) async {
    final c = call;
    _ringTimeout?.cancel();
    endReason = reason;
    if (c != null) {
      try {
        await callApi.end(c.call.id);
      } catch (_) {}
      callSocket.send({'type': 'call-end', 'callId': c.call.id});
      _reportQualityQuietly(c.call.id);
    }
    await notifications.cancelCall();
    await notifications.cancelOngoingCall();
    await _showEndedThenReset();
  }

  Future<void> cancelOutgoing() async {
    endReason = CallEndReason.cancelled;
    await endCall(reason: CallEndReason.cancelled);
  }

  void minimize() {
    minimized = true;
    notifyListeners();
  }

  void expand() {
    minimized = false;
    notifyListeners();
  }

  Future<void> toggleMute() async {
    muted = !muted;
    await peer.setMuted(muted);
    final id = call?.call.id;
    if (id != null) {
      callApi.media(id, muted: muted).then((_) {}, onError: (_) {});
      callSocket.send({'type': muted ? 'mute' : 'unmute', 'callId': id});
    }
    notifyListeners();
  }

  Future<void> toggleSpeaker() async {
    speakerOn = !speakerOn;
    audioRoute = speakerOn ? AudioOutputRoute.speaker : AudioOutputRoute.earpiece;
    await CallAudio.setRoute(audioRoute);
    notifyListeners();
    _refreshOngoingNotification();
  }

  Future<void> setAudioRoute(AudioOutputRoute route) async {
    audioRoute = route;
    speakerOn = route != AudioOutputRoute.earpiece;
    await CallAudio.setRoute(route);
    notifyListeners();
    _refreshOngoingNotification();
  }

  Future<void> toggleCamera() async {
    cameraOn = !cameraOn;
    await peer.setCamera(cameraOn);
    final id = call?.call.id;
    if (id != null) {
      callApi.media(id, cameraOn: cameraOn).then((_) {}, onError: (_) {});
      callSocket.send({'type': cameraOn ? 'camera-on' : 'camera-off', 'callId': id});
    }
    notifyListeners();
  }

  Future<void> toggleScreenShare() async {
    final id = call?.call.id;
    final remote = remoteUserId;
    if (id == null || remote == null) return;
    try {
      if (!screenShare) {
        await peer.startScreenShare(callId: id, remoteUserId: remote);
        screenShare = true;
        await callApi.media(id, screenShare: true);
      } else {
        await peer.stopScreenShare();
        screenShare = false;
        callSocket.send({'type': 'screen-share-off', 'callId': id});
        await callApi.media(id, screenShare: false);
      }
      notifyListeners();
    } catch (e) {
      screenShare = false;
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> flipCamera() => peer.switchCamera();

  Future<void> toggleHold() async {
    final id = call?.call.id;
    if (id == null) return;
    onHold = !onHold;
    if (onHold) {
      await peer.setMuted(true);
      await peer.setCamera(false);
      phase = CallPhase.onHold;
      callSocket.send({'type': 'hold', 'callId': id});
    } else {
      await peer.setMuted(muted);
      await peer.setCamera(cameraOn);
      phase = CallPhase.active;
      callSocket.send({'type': 'resume', 'callId': id});
    }
    notifyListeners();
  }

  Future<void> toggleRaiseHand() async {
    final id = call?.call.id;
    if (id == null) return;
    raisedHand = !raisedHand;
    callApi.media(id, raisedHand: raisedHand).then((_) {}, onError: (_) {});
    callSocket.send({'type': 'raise-hand', 'callId': id, 'payload': {'raised': raisedHand}});
    notifyListeners();
  }

  /// Voice ↔ video switching (renegotiate when upgrading).
  Future<void> switchToVideo() async {
    final id = call?.call.id;
    final remote = remoteUserId;
    if (id == null || remote == null) return;
    final perm = await _permissions.ensure(video: true);
    if (!perm.granted) {
      error = perm.message;
      notifyListeners();
      return;
    }
    try {
      await peer.upgradeToVideo(callId: id, remoteUserId: remote);
      cameraOn = true;
      callApi.media(id, cameraOn: true).then((_) {}, onError: (_) {});
      notifyListeners();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> switchToAudioOnly() async {
    final id = call?.call.id;
    await peer.downgradeToAudio();
    cameraOn = false;
    if (id != null) {
      callApi.media(id, cameraOn: false).then((_) {}, onError: (_) {});
      callSocket.send({'type': 'camera-off', 'callId': id});
    }
    notifyListeners();
  }

  Future<void> loadHistory() async {
    loadingHistory = true;
    notifyListeners();
    try {
      history = await callApi.history();
      missedCalls = await callApi.missed();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      loadingHistory = false;
      notifyListeners();
    }
  }

  Future<void> inviteParticipants(List<String> userIds) async {
    final id = call?.call.id;
    if (id == null || userIds.isEmpty) return;
    try {
      await callApi.invite(id, userIds);
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
    }
  }

  void _armRingTimeout() {
    _ringTimeout?.cancel();
    _ringTimeout = Timer(const Duration(seconds: 45), () {
      if (phase == CallPhase.outgoing || phase == CallPhase.incoming) {
        endCall(reason: CallEndReason.timeout);
      }
    });
  }

  void _startTicker() {
    _ticker?.cancel();
    _activeSince = DateTime.now();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_activeSince != null) {
        elapsedSec = DateTime.now().difference(_activeSince!).inSeconds;
        notifyListeners();
        if (elapsedSec == 1 || elapsedSec % 15 == 0) {
          _refreshOngoingNotification();
        }
      }
    });
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(const Duration(seconds: 5), (_) => _pollStats());
    _refreshOngoingNotification();
  }

  void _refreshOngoingNotification() {
    final c = call;
    if (c == null || phase == CallPhase.idle || phase == CallPhase.ended) return;
    if (phase == CallPhase.incoming) return;
    notifications.showOngoingCall(
      callId: c.call.id,
      title: peerLabel(),
      body: phase == CallPhase.active
          ? '${c.call.callType == 'video' ? 'Video' : 'Voice'} · ${_mmss(elapsedSec)}'
          : phase.statusLabel,
      video: c.call.callType == 'video',
    );
  }

  String _mmss(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _pollStats() async {
    final snap = await peer.collectStats();
    if (snap == null) return;
    networkQuality = snap.quality;
    _network.applyStats(latencyMs: snap.latencyMs, packetLoss: snap.packetLoss);
    notifyListeners();
  }

  void _reportQualityQuietly(String callId) {
    peer.collectStats().then((snap) {
      if (snap == null) return;
      callApi.reportQuality(callId, {
        ...snap.toReportJson(),
        'connectionType': _network.connectionType,
      }).then((_) {}, onError: (_) {});
    });
  }

  void _onPcState(RTCPeerConnectionState state) {
    if (!inCall) return;
    if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
      if (phase == CallPhase.reconnecting || phase == CallPhase.connecting) {
        phase = CallPhase.active;
        if (_activeSince == null) _startTicker();
        notifyListeners();
      }
      _iceRestarting = false;
    } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
        state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
      if (phase == CallPhase.active || phase == CallPhase.connecting) {
        phase = CallPhase.reconnecting;
        notifyListeners();
        _attemptIceRestart();
      }
    }
  }

  void _onIceState(RTCIceConnectionState state) {
    if (state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
      _attemptIceRestart();
    } else if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
        state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
      if (phase == CallPhase.reconnecting) {
        phase = CallPhase.active;
        notifyListeners();
      }
    }
  }

  Future<void> _attemptIceRestart() async {
    if (_iceRestarting) return;
    final id = call?.call.id;
    final remote = remoteUserId;
    if (id == null || remote == null) return;
    _iceRestarting = true;
    try {
      await peer.restartIce(callId: id, remoteUserId: remote, video: isVideo);
    } catch (_) {
      _iceRestarting = false;
    }
  }

  Future<void> _showEndedThenReset() async {
    phase = CallPhase.ended;
    minimized = false;
    await notifications.cancelCall();
    await notifications.cancelOngoingCall();
    if (endReason != CallEndReason.none && endReason != CallEndReason.completed) {
      notifications.showCallEnded(title: endReason.label, body: peerLabel());
    }
    notifyListeners();
    _endedDismiss?.cancel();
    _endedDismiss = Timer(const Duration(milliseconds: 1600), () {
      _reset();
    });
  }

  Future<void> _reset() async {
    _ticker?.cancel();
    _statsTimer?.cancel();
    _ringTimeout?.cancel();
    _endedDismiss?.cancel();
    elapsedSec = 0;
    _activeSince = null;
    _network.stop();
    await notifications.cancelOngoingCall();
    await peer.dispose();
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;
    phase = CallPhase.idle;
    call = null;
    remoteUserId = null;
    muted = false;
    cameraOn = true;
    screenShare = false;
    onHold = false;
    raisedHand = false;
    minimized = false;
    audioRoute = AudioOutputRoute.speaker;
    speakerOn = true;
    _offerSent = false;
    _iceRestarting = false;
    networkQuality = CallNetworkQuality.unknown;
    notifyListeners();
  }

  Future<void> _switchToIncomingAndAccept(CallView view, String oldCallId) async {
    try {
      await callApi.end(oldCallId);
    } catch (_) {}
    callSocket.send({'type': 'call-end', 'callId': oldCallId});
    await peer.dispose();
    final me = meIdGetter();
    if (me == null) return;
    call = view;
    remoteUserId = view.otherUserId(me);
    cameraOn = view.call.callType == 'video';
    phase = CallPhase.incoming;
    _offerSent = false;
    notifyListeners();
    await acceptCall();
  }

  void _onEvent(Map<String, dynamic> evt) {
    final me = meIdGetter();
    if (me == null) return;
    final type = evt['type'] as String? ?? '';
    final callId = evt['callId'] as String?;
    final payload = evt['payload'];

    if (type == 'call-invite' && payload is Map<String, dynamic>) {
      final view = CallView.fromJson(payload);
      if (!view.amInvited(me)) return;
      if (view.call.initiatorId == me) {
        call = view;
        remoteUserId = view.otherUserId(me);
        phase = CallPhase.outgoing;
        cameraOn = view.call.callType == 'video';
        notifyListeners();
        callSocket.send({'type': 'join-call', 'callId': view.call.id});
        return;
      }

      final samePeer = remoteUserId != null && view.otherUserId(me) == remoteUserId;

      if (phase == CallPhase.outgoing && samePeer) {
        final mine = call;
        if (mine != null && view.call.id != mine.call.id) {
          final keepIncoming = view.call.id.compareTo(mine.call.id) < 0;
          if (keepIncoming) {
            _switchToIncomingAndAccept(view, mine.call.id);
          } else {
            callApi.reject(view.call.id).then((_) {}, onError: (_) {});
          }
        }
        return;
      }

      if (phase == CallPhase.idle) {
        call = view;
        remoteUserId = view.otherUserId(me);
        phase = CallPhase.incoming;
        cameraOn = view.call.callType == 'video';
        minimized = false;
        HapticFeedback.heavyImpact();
        notifyListeners();
        _armRingTimeout();
        _network.start();
        notifications.showIncomingCall(
          callId: view.call.id,
          title: view.call.callType == 'video' ? 'Incoming video call' : 'Incoming voice call',
          body: peerLabel(),
          video: view.call.callType == 'video',
        );
      }
      return;
    }

    if ((type == 'accept' || type == 'participant-update') && callId != null && call?.call.id == callId) {
      if (payload is Map<String, dynamic> && payload['call'] != null) {
        call = CallView.fromJson(payload);
      }
      if (phase == CallPhase.outgoing) {
        _ringTimeout?.cancel();
        phase = CallPhase.connecting;
        notifyListeners();
        if (!_offerSent && remoteUserId != null) {
          _offerSent = true;
          peer
              .createOffer(
                callId: callId,
                remoteUserId: remoteUserId!,
                video: isVideo,
              )
              .then((_) {
            phase = CallPhase.active;
            _startTicker();
            notifyListeners();
          }).catchError((e) {
            error = e.toString();
            notifyListeners();
          });
        }
      }
      return;
    }

    if (type == 'offer' && payload is Map<String, dynamic>) {
      final sdp = payload['sdp'] as String?;
      final to = payload['to'] as String?;
      final from = payload['from'] as String? ?? remoteUserId;
      if (sdp == null || (to != null && to != me) || from == null || call == null) return;
      if (phase != CallPhase.active && phase != CallPhase.reconnecting) {
        phase = CallPhase.connecting;
        notifyListeners();
      }
      peer
          .handleOffer(
            sdp: sdp,
            callId: call!.call.id,
            remoteUserId: from,
            video: isVideo,
          )
          .then((_) {
        phase = CallPhase.active;
        if (_activeSince == null) _startTicker();
        _iceRestarting = false;
        notifyListeners();
      });
      return;
    }

    if (type == 'answer' && payload is Map<String, dynamic>) {
      final sdp = payload['sdp'] as String?;
      final to = payload['to'] as String?;
      if (sdp == null || (to != null && to != me)) return;
      peer.handleAnswer(sdp).then((_) {
        phase = CallPhase.active;
        if (_activeSince == null) _startTicker();
        _iceRestarting = false;
        notifyListeners();
      });
      return;
    }

    if (type == 'ice-candidate' && payload is Map<String, dynamic>) {
      final to = payload['to'] as String?;
      if (to != null && to != me) return;
      final candidate = payload['candidate'] as String?;
      if (candidate == null) return;
      peer.handleIce(
        candidate: candidate,
        sdpMid: payload['sdpMid'] as String?,
        sdpMLineIndex: (payload['sdpMLineIndex'] as num?)?.toInt(),
      );
      return;
    }

    if (type == 'hold' && callId == call?.call.id) {
      phase = CallPhase.onHold;
      notifyListeners();
      return;
    }
    if (type == 'resume' && callId == call?.call.id) {
      phase = CallPhase.active;
      notifyListeners();
      return;
    }

    if (type == 'reject' || type == 'call-end') {
      if (callId == null || call?.call.id == callId || phase == CallPhase.incoming) {
        notifications.cancelCall();
        if (type == 'reject') {
          endReason = phase == CallPhase.outgoing ? CallEndReason.declined : CallEndReason.cancelled;
        } else if (phase == CallPhase.incoming) {
          endReason = CallEndReason.missed;
          notifications.showMissedCall(
            title: 'Missed ${call?.call.callType == 'video' ? 'video' : 'voice'} call',
            body: peerLabel(),
          );
        } else {
          endReason = CallEndReason.completed;
        }
        _showEndedThenReset();
      }
    }
  }

  Future<void> handleNotificationAction(String? action, String? callId) async {
    if (action == NotificationService.actionAcceptCall) {
      await acceptCall();
    } else if (action == NotificationService.actionDeclineCall) {
      if (phase == CallPhase.incoming) {
        await rejectCall();
      } else {
        await endCall();
      }
    }
  }

  @override
  void dispose() {
    callSocket.removeHandler(_onEvent);
    _ticker?.cancel();
    _statsTimer?.cancel();
    _ringTimeout?.cancel();
    _endedDismiss?.cancel();
    _network.dispose();
    peer.dispose();
    localRenderer.dispose();
    remoteRenderer.dispose();
    super.dispose();
  }
}
