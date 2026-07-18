import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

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
  }) {
    callSocket.addHandler(_onEvent);
    peer = PeerSession(
      callApi: callApi,
      sendSignal: (msg) => callSocket.send(msg),
    );
    peer.onLocalStream = (s) async {
      // Force texture refresh — Android often stays black on first assign.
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
  }

  final CallApi callApi;
  final CallSocket callSocket;
  final NotificationService notifications;
  final String? Function() meIdGetter;

  late final PeerSession peer;
  final localRenderer = RTCVideoRenderer();
  final remoteRenderer = RTCVideoRenderer();

  CallPhase phase = CallPhase.idle;
  CallView? call;
  String? remoteUserId;
  bool muted = false;
  bool cameraOn = true;
  bool screenShare = false;
  bool speakerOn = true;
  String? error;
  bool _offerSent = false;
  bool _renderersReady = false;
  DateTime? _activeSince;
  Timer? _ticker;
  int elapsedSec = 0;

  bool get inCall => phase != CallPhase.idle && phase != CallPhase.ended;
  bool get isVideo => call?.call.callType == 'video';

  Future<void> initRenderers() async {
    if (_renderersReady) return;
    await localRenderer.initialize();
    await remoteRenderer.initialize();
    _renderersReady = true;
  }

  Future<bool> _ensurePermissions({required bool video}) async {
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) return false;
    if (video) {
      final cam = await Permission.camera.request();
      if (!cam.isGranted) return false;
    }
    return true;
  }

  Future<void> startCall({
    required String callType,
    required List<String> participantIds,
    String? conversationId,
  }) async {
    final me = meIdGetter();
    if (me == null) return;
    error = null;
    final ok = await _ensurePermissions(video: callType == 'video');
    if (!ok) {
      error = 'Microphone${callType == 'video' ? '/camera' : ''} permission required';
      notifyListeners();
      return;
    }
    await initRenderers();
    await CallAudio.ensureConfigured(video: callType == 'video');
    speakerOn = true;
    try {
      final view = await callApi.start(
        callType: callType,
        participantIds: participantIds,
        conversationId: conversationId,
      );
      call = view;
      remoteUserId = view.otherUserId(me);
      cameraOn = callType == 'video' || view.call.callType == 'video';
      _offerSent = false;
      notifyListeners();
      callSocket.send({'type': 'join-call', 'callId': view.call.id});

      // Other user already called us — we accepted their call via StartCall.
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
      await _reset();
    }
  }

  Future<void> acceptCall() async {
    final me = meIdGetter();
    final c = call;
    if (me == null || c == null) return;
    await notifications.cancelCall();
    final ok = await _ensurePermissions(video: c.call.callType == 'video');
    if (!ok) {
      error = 'Permission denied';
      notifyListeners();
      return;
    }
    await initRenderers();
    await CallAudio.ensureConfigured(video: c.call.callType == 'video');
    speakerOn = true;
    try {
      phase = CallPhase.connecting;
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
      await endCall();
    }
  }

  Future<void> rejectCall() async {
    final c = call;
    await notifications.cancelCall();
    if (c != null) {
      try {
        await callApi.reject(c.call.id);
      } catch (_) {}
      callSocket.send({'type': 'reject', 'callId': c.call.id});
    }
    await _reset();
  }

  Future<void> endCall() async {
    final c = call;
    if (c != null) {
      try {
        await callApi.end(c.call.id);
      } catch (_) {}
      callSocket.send({'type': 'call-end', 'callId': c.call.id});
    }
    await notifications.cancelCall();
    await _reset();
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
    await CallAudio.setSpeaker(speakerOn);
    notifyListeners();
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

  void _startTicker() {
    _ticker?.cancel();
    _activeSince = DateTime.now();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_activeSince != null) {
        elapsedSec = DateTime.now().difference(_activeSince!).inSeconds;
        notifyListeners();
      }
    });
  }

  Future<void> _reset() async {
    _ticker?.cancel();
    elapsedSec = 0;
    _activeSince = null;
    await peer.dispose();
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;
    phase = CallPhase.idle;
    call = null;
    remoteUserId = null;
    muted = false;
    cameraOn = true;
    screenShare = false;
    _offerSent = false;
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

      // Mutual dial: we're calling them and they called us.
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
        notifyListeners();
        notifications.showIncomingCall(
          callId: view.call.id,
          title: view.call.callType == 'video' ? 'Incoming video call' : 'Incoming voice call',
          body: 'Pulse · tap to answer',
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
      phase = CallPhase.connecting;
      notifyListeners();
      peer
          .handleOffer(
            sdp: sdp,
            callId: call!.call.id,
            remoteUserId: from,
            video: isVideo,
          )
          .then((_) {
        phase = CallPhase.active;
        _startTicker();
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
        _startTicker();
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

    if (type == 'reject' || type == 'call-end') {
      if (callId == null || call?.call.id == callId || phase == CallPhase.incoming) {
        notifications.cancelCall();
        _reset();
      }
    }
  }

  Future<void> handleNotificationAction(String? action, String? callId) async {
    if (action == NotificationService.actionAcceptCall) {
      await acceptCall();
    } else if (action == NotificationService.actionDeclineCall) {
      await rejectCall();
    }
  }

  @override
  void dispose() {
    callSocket.removeHandler(_onEvent);
    _ticker?.cancel();
    peer.dispose();
    localRenderer.dispose();
    remoteRenderer.dispose();
    super.dispose();
  }
}
