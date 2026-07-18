import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_background/flutter_background.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// Android 14+ requires MediaProjection consent *before* a mediaProjection
/// foreground service, then getDisplayMedia. Skipping this order crashes the app.
class AndroidScreenShare {
  static Future<void> prepare() async {
    if (kIsWeb || !Platform.isAndroid) return;

    final granted = await Helper.requestCapturePermission();
    if (!granted) {
      throw Exception('Screen capture permission denied');
    }

    await _enableBackground();
    // Let the FGS settle before MediaProjection starts.
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  static Future<void> _enableBackground([bool isRetry = false]) async {
    try {
      var hasPermissions = await FlutterBackground.hasPermissions;
      if (!isRetry) {
        const androidConfig = FlutterBackgroundAndroidConfig(
          notificationTitle: 'Pulse screen sharing',
          notificationText: 'Your screen is being shared',
          notificationImportance: AndroidNotificationImportance.normal,
          notificationIcon: AndroidResource(name: 'ic_launcher', defType: 'mipmap'),
        );
        hasPermissions = await FlutterBackground.initialize(androidConfig: androidConfig);
      }
      if (hasPermissions && !FlutterBackground.isBackgroundExecutionEnabled) {
        await FlutterBackground.enableBackgroundExecution();
      }
    } catch (_) {
      if (!isRetry) {
        await Future<void>.delayed(const Duration(seconds: 1));
        return _enableBackground(true);
      }
      rethrow;
    }
  }

  static Future<void> stop() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      if (FlutterBackground.isBackgroundExecutionEnabled) {
        await FlutterBackground.disableBackgroundExecution();
      }
    } catch (_) {}
  }
}
