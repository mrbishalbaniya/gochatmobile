import 'package:flutter/material.dart';

class AudioCallTheme {
  static const bg = Color(0xFF08060B);
  static const surface = Color(0xFF15111A);
  static const glass = Color(0x99120E16);
  static const accent = Color(0xFFE84A7A);
  static const accentSoft = Color(0xFFD4A574);
  static const success = Color(0xFF34D399);
  static const warn = Color(0xFFFBBF24);
  static const danger = Color(0xFFE11D48);
  static const encrypt = Color(0xFF67E8F9);

  static List<BoxShadow> get glow => <BoxShadow>[
        BoxShadow(
          color: accent.withValues(alpha: 0.35),
          blurRadius: 40,
          offset: const Offset(0, 12),
          spreadRadius: 2,
        ),
      ];
}

enum AudioOutputRoute { earpiece, speaker, bluetooth, headphones }

extension AudioOutputRouteX on AudioOutputRoute {
  String get label {
    switch (this) {
      case AudioOutputRoute.earpiece:
        return 'Earpiece';
      case AudioOutputRoute.speaker:
        return 'Speaker';
      case AudioOutputRoute.bluetooth:
        return 'Bluetooth';
      case AudioOutputRoute.headphones:
        return 'Headphones';
    }
  }

  IconData get icon {
    switch (this) {
      case AudioOutputRoute.earpiece:
        return Icons.phone_in_talk_rounded;
      case AudioOutputRoute.speaker:
        return Icons.volume_up_rounded;
      case AudioOutputRoute.bluetooth:
        return Icons.bluetooth_audio_rounded;
      case AudioOutputRoute.headphones:
        return Icons.headphones_rounded;
    }
  }
}
