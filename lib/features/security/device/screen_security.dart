import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android FLAG_SECURE + future iOS snapshot protection.
class ScreenSecurity {
  static const _channel = MethodChannel('pulse.security/screen');

  Future<void> setSecure(bool enable) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('setSecure', {'enable': enable});
    } catch (_) {
      // Platform may not implement yet (iOS / desktop).
    }
  }
}
