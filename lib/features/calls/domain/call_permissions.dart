import 'package:permission_handler/permission_handler.dart';

/// Centralized call permission requests with graceful denial messaging.
class CallPermissions {
  const CallPermissions();

  Future<CallPermissionResult> ensure({required bool video, bool bluetooth = false}) async {
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      return CallPermissionResult.denied('Microphone permission is required for calls');
    }
    if (video) {
      final cam = await Permission.camera.request();
      if (!cam.isGranted) {
        return CallPermissionResult.denied('Camera permission is required for video calls');
      }
    }
    if (bluetooth) {
      await Permission.bluetoothConnect.request();
    }
    await Permission.notification.request();
    return const CallPermissionResult.ok();
  }
}

class CallPermissionResult {
  const CallPermissionResult._({required this.granted, this.message});
  const CallPermissionResult.ok() : this._(granted: true);
  const CallPermissionResult.denied(String message) : this._(granted: false, message: message);

  final bool granted;
  final String? message;
}
