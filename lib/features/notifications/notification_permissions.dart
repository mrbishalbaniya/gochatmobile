import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationPermissionResult {
  const NotificationPermissionResult({required this.granted, this.message});
  final bool granted;
  final String? message;
}

/// Requests notification / battery-related permissions gracefully.
class NotificationPermissionManager {
  const NotificationPermissionManager();

  Future<NotificationPermissionResult> ensure() async {
    if (kIsWeb) return const NotificationPermissionResult(granted: true);

    final status = await Permission.notification.request();
    if (!status.isGranted) {
      return const NotificationPermissionResult(
        granted: false,
        message: 'Enable notifications in system settings to get message and call alerts.',
      );
    }

    // Best-effort: ignore if unavailable on this OS version.
    try {
      await Permission.ignoreBatteryOptimizations.request();
    } catch (_) {}

    return const NotificationPermissionResult(granted: true);
  }

  Future<bool> openSystemSettings() => openAppSettings();
}
