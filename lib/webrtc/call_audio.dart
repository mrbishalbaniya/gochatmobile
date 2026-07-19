import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../features/calls/presentation/audio/audio_call_theme.dart';

/// Android / iOS WebRTC audio routing for voice calls.
class CallAudio {
  static bool _configured = false;
  static AudioOutputRoute currentRoute = AudioOutputRoute.speaker;

  static Future<void> ensureConfigured({required bool video}) async {
    if (kIsWeb) {
      await setRoute(AudioOutputRoute.speaker);
      return;
    }

    if (Platform.isAndroid) {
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
      } catch (_) {}
    } else {
      _configured = true;
    }

    // Video defaults to speaker; voice defaults to speaker for predictability
    // (earpiece can be chosen from the device sheet).
    await setRoute(AudioOutputRoute.speaker);
  }

  static Future<void> setSpeaker(bool on) async {
    await setRoute(on ? AudioOutputRoute.speaker : AudioOutputRoute.earpiece);
  }

  static Future<void> setRoute(AudioOutputRoute route) async {
    currentRoute = route;
    final speaker = route == AudioOutputRoute.speaker ||
        route == AudioOutputRoute.bluetooth ||
        route == AudioOutputRoute.headphones;
    try {
      await Helper.setSpeakerphoneOn(speaker);
    } catch (_) {}
  }

  static Future<void> applyRemoteStream(MediaStream stream) async {
    for (final track in stream.getAudioTracks()) {
      track.enabled = true;
      try {
        track.enableSpeakerphone(currentRoute != AudioOutputRoute.earpiece);
      } catch (_) {}
    }
    await setRoute(currentRoute);
    Future<void>.delayed(const Duration(milliseconds: 800), () async {
      await setRoute(currentRoute);
    });
  }

  static Future<void> reset() async {
    if (!_configured) return;
    try {
      await Helper.setSpeakerphoneOn(false);
    } catch (_) {}
    currentRoute = AudioOutputRoute.earpiece;
  }
}
