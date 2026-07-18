import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../services/call_api.dart';
import 'android_screen_share.dart';
import 'call_audio.dart';

typedef SignalSender = void Function(Map<String, dynamic> msg);

class PeerSession {
  PeerSession({
    required this.callApi,
    required this.sendSignal,
  });

  final CallApi callApi;
  final SignalSender sendSignal;

  RTCPeerConnection? _pc;
  MediaStream? localStream;
  MediaStream? remoteStream;
  MediaStream? _screenStream;
  final _iceBuf = <RTCIceCandidate>[];
  int _session = 0;
  bool _hasRemoteDescription = false;
  bool _wantVideo = false;

  void Function(MediaStream stream)? onLocalStream;
  void Function(MediaStream stream)? onRemoteStream;

  bool get isLive => _pc != null && _pc!.signalingState != RTCSignalingState.RTCSignalingStateClosed;

  Future<RTCPeerConnection> ensurePc({required bool video}) async {
    _wantVideo = video;
    if (isLive) return _pc!;
    _pc = null;
    final session = _session;
    await CallAudio.ensureConfigured(video: video);
    final ice = await callApi.iceServers();
    if (session != _session) throw Exception('call ended');

    final pc = await createPeerConnection({
      'iceServers': ice.map((s) => s.toMap()).toList(),
      'sdpSemantics': 'unified-plan',
    });

    pc.onTrack = (event) async {
      try {
        event.track.enabled = true;
        if (event.streams.isNotEmpty) {
          remoteStream = event.streams.first;
        } else {
          remoteStream ??= await createLocalMediaStream('remote');
          final exists = remoteStream!.getTracks().any((t) => t.id == event.track.id);
          if (!exists) {
            await remoteStream!.addTrack(event.track);
          }
        }
        final stream = remoteStream;
        if (stream != null) {
          await CallAudio.applyRemoteStream(stream);
          onRemoteStream?.call(stream);
        }
      } catch (_) {}
    };

    pc.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        CallAudio.ensureConfigured(video: _wantVideo);
        if (remoteStream != null) {
          CallAudio.applyRemoteStream(remoteStream!);
          onRemoteStream?.call(remoteStream!);
        }
      }
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        if (_pc == pc) _pc = null;
      }
    };

    if (session != _session) {
      await pc.close();
      throw Exception('call ended');
    }
    _pc = pc;
    return pc;
  }

  void bindIce({required String callId, required String remoteUserId}) {
    _pc?.onIceCandidate = (candidate) {
      if (candidate.candidate == null || candidate.candidate!.isEmpty) return;
      sendSignal({
        'type': 'ice-candidate',
        'callId': callId,
        'to': remoteUserId,
        'payload': {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      });
    };
  }

  Future<MediaStream> _openCameraMic({required bool video}) async {
    if (!video) {
      return navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': false,
      });
    }

    // Prefer Android-friendly mandatory constraints; fall back to plain video:true.
    try {
      return await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {
          'facingMode': 'user',
          'mandatory': {
            'minWidth': '640',
            'minHeight': '480',
            'minFrameRate': '15',
          },
          'optional': [],
        },
      });
    } catch (_) {
      return navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': true,
      });
    }
  }

  Future<MediaStream> getLocal({required bool video}) async {
    if (localStream != null) return localStream!;
    await CallAudio.ensureConfigured(video: video);
    final stream = await _openCameraMic(video: video);
    for (final track in stream.getAudioTracks()) {
      track.enabled = true;
    }
    for (final track in stream.getVideoTracks()) {
      track.enabled = true;
    }
    if (video && stream.getVideoTracks().isEmpty) {
      stream.getTracks().forEach((t) => t.stop());
      throw Exception('Camera unavailable');
    }
    localStream = stream;
    onLocalStream?.call(stream);
    await CallAudio.setSpeaker(true);
    return stream;
  }

  Future<void> attachLocal({required bool video, required String callId, required String remoteUserId}) async {
    final pc = await ensurePc(video: video);
    bindIce(callId: callId, remoteUserId: remoteUserId);
    final stream = await getLocal(video: video);
    final senders = await pc.getSenders();
    for (final track in stream.getTracks()) {
      final exists = senders.any((s) => s.track?.id == track.id);
      if (!exists) await pc.addTrack(track, stream);
    }
  }

  Future<void> createOffer({
    required String callId,
    required String remoteUserId,
    required bool video,
  }) async {
    await attachLocal(video: video, callId: callId, remoteUserId: remoteUserId);
    final pc = _pc;
    if (pc == null) return;
    final offer = await pc.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': video,
    });
    await pc.setLocalDescription(offer);
    sendSignal({
      'type': 'offer',
      'callId': callId,
      'to': remoteUserId,
      'payload': {'sdp': offer.sdp},
    });
  }

  Future<void> handleOffer({
    required String sdp,
    required String callId,
    required String remoteUserId,
    required bool video,
  }) async {
    await attachLocal(video: video, callId: callId, remoteUserId: remoteUserId);
    final pc = _pc;
    if (pc == null) return;
    await pc.setRemoteDescription(RTCSessionDescription(sdp, 'offer'));
    _hasRemoteDescription = true;
    for (final c in _iceBuf) {
      await pc.addCandidate(c);
    }
    _iceBuf.clear();
    final answer = await pc.createAnswer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': video,
    });
    await pc.setLocalDescription(answer);
    sendSignal({
      'type': 'answer',
      'callId': callId,
      'to': remoteUserId,
      'payload': {'sdp': answer.sdp},
    });
  }

  Future<void> handleAnswer(String sdp) async {
    final pc = _pc;
    if (pc == null) return;
    await pc.setRemoteDescription(RTCSessionDescription(sdp, 'answer'));
    _hasRemoteDescription = true;
    for (final c in _iceBuf) {
      await pc.addCandidate(c);
    }
    _iceBuf.clear();
  }

  Future<void> handleIce({
    required String candidate,
    String? sdpMid,
    int? sdpMLineIndex,
  }) async {
    final ice = RTCIceCandidate(candidate, sdpMid, sdpMLineIndex);
    final pc = _pc;
    if (pc == null || !_hasRemoteDescription) {
      _iceBuf.add(ice);
      return;
    }
    await pc.addCandidate(ice);
  }

  Future<void> setMuted(bool muted) async {
    localStream?.getAudioTracks().forEach((t) => t.enabled = !muted);
  }

  Future<void> setCamera(bool on) async {
    if (_screenStream != null) return;
    localStream?.getVideoTracks().forEach((t) => t.enabled = on);
  }

  Future<void> switchCamera() async {
    if (_screenStream != null) return;
    final tracks = localStream?.getVideoTracks() ?? [];
    if (tracks.isEmpty) return;
    await Helper.switchCamera(tracks.first);
  }

  Future<void> startScreenShare({
    required String callId,
    required String remoteUserId,
  }) async {
    final pc = _pc;
    if (pc == null) return;

    await AndroidScreenShare.prepare();

    final display = await navigator.mediaDevices.getDisplayMedia({
      'video': {
        'mediaSource': 'screen',
        'mandatory': {'minFrameRate': 15},
      },
      'audio': false,
    });
    _screenStream = display;
    final screenTrack = display.getVideoTracks().first;
    screenTrack.enabled = true;

    final senders = await pc.getSenders();
    RTCRtpSender? sender;
    for (final s in senders) {
      if (s.track?.kind == 'video') {
        sender = s;
        break;
      }
    }
    if (sender != null) {
      await sender.replaceTrack(screenTrack);
    } else {
      await pc.addTrack(screenTrack, display);
      final offer = await pc.createOffer();
      await pc.setLocalDescription(offer);
      sendSignal({
        'type': 'offer',
        'callId': callId,
        'to': remoteUserId,
        'payload': {'sdp': offer.sdp},
      });
    }

    onLocalStream?.call(display);
    screenTrack.onEnded = () {
      stopScreenShare();
    };
    sendSignal({'type': 'screen-share-on', 'callId': callId});
  }

  Future<void> stopScreenShare() async {
    final pc = _pc;
    final cams = localStream?.getVideoTracks() ?? [];
    final cam = cams.isEmpty ? null : cams.first;
    if (pc != null && cam != null) {
      final senders = await pc.getSenders();
      for (final s in senders) {
        if (s.track?.kind == 'video') {
          await s.replaceTrack(cam);
          break;
        }
      }
    }
    _screenStream?.getTracks().forEach((t) => t.stop());
    _screenStream = null;
    await AndroidScreenShare.stop();
    if (localStream != null) {
      onLocalStream?.call(localStream!);
    }
  }

  Future<void> dispose({bool stopMedia = true}) async {
    _session++;
    _hasRemoteDescription = false;
    final pc = _pc;
    _pc = null;
    try {
      await pc?.close();
    } catch (_) {}
    _iceBuf.clear();
    if (stopMedia) {
      localStream?.getTracks().forEach((t) => t.stop());
      localStream = null;
      _screenStream?.getTracks().forEach((t) => t.stop());
      _screenStream = null;
      remoteStream = null;
    }
    await AndroidScreenShare.stop();
    await CallAudio.reset();
  }
}
