import 'package:flutter/material.dart';

/// Visual tokens for the premium video call surface.
class VideoCallTheme {
  static const bg = Color(0xFF07060A);
  static const surface = Color(0xFF16121A);
  static const glass = Color(0x66120E14);
  static const control = Color(0xCC1E1824);
  static const controlActive = Color(0xFFE84A7A);
  static const danger = Color(0xFFE11D48);
  static const success = Color(0xFF22C55E);
  static const warn = Color(0xFFFBBF24);
  static const encrypt = Color(0xFF67E8F9);

  static const controlSize = 54.0;
  static const controlRadius = 18.0;
  static const pipRadius = 18.0;
  static const chromeHideAfter = Duration(seconds: 4);

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.45),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];
}
