import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// Android WebRTC audio routing — without this, remote audio is silent or earpiece-only.
class CallAudio {
  static bool _configured = false;

  static Future<void> ensureConfigured({required bool video}) async {
    if (kIsWeb || !Platform.isAndroid) {
      await _setSpeaker(video || true);
      return;
    }

    final config = video
        ? AndroidAudioConfiguration(
            manageAudioFocus: true,
            androidAudioMode: AndroidAudioMode.inCommunication,
            androidAudioFocusMode: AndroidAudioFocusMode.gain,
            androidAudioStreamType: AndroidAudioStreamType.voiceCall,
            androidAudioAttributesUsageType: AndroidAudioAttributesUsageType.voiceCommunication,
            androidAudioAttributesContentType: AndroidAudioAttributesContentType.speech,
          )
        : AndroidAudioConfiguration.communication;

    try {
      await Helper.setAndroidAudioConfiguration(config);
      _configured = true;
    } catch (_) {
      // Older plugin builds may ignore this; speaker toggle still helps.
    }

    await _setSpeaker(true);
  }

  static Future<void> _setSpeaker(bool on) async {
    try {
      await Helper.setSpeakerphoneOn(on);
    } catch (_) {}
  }

  static Future<void> setSpeaker(bool on) async {
    await _setSpeaker(on);
  }

  static Future<void> applyRemoteStream(MediaStream stream) async {
    for (final track in stream.getAudioTracks()) {
      track.enabled = true;
      try {
        track.enableSpeakerphone(true);
      } catch (_) {}
    }
    await _setSpeaker(true);
    // Re-assert after AudioManager settles (common Android race).
    Future<void>.delayed(const Duration(milliseconds: 800), () async {
      await _setSpeaker(true);
    });
  }

  static Future<void> reset() async {
    if (!_configured) return;
    try {
      await Helper.setSpeakerphoneOn(false);
    } catch (_) {}
  }
}
