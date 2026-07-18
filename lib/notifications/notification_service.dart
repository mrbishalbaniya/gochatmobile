import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

typedef NotificationReplyHandler = Future<void> Function({
  required String conversationId,
  required String text,
});

typedef NotificationTapHandler = void Function({
  String? conversationId,
  String? callId,
  String? action,
});

class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  NotificationReplyHandler? onReply;
  NotificationTapHandler? onTap;
  bool _ready = false;

  static const _msgChannel = 'pulse_messages';
  static const _callChannel = 'pulse_calls';
  static const actionReply = 'reply';
  static const actionAcceptCall = 'accept_call';
  static const actionDeclineCall = 'decline_call';

  Future<void> init() async {
    if (_ready) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onResponse,
      onDidReceiveBackgroundNotificationResponse: notificationBackgroundHandler,
    );

    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _msgChannel,
        'Messages',
        description: 'Chat message notifications',
        importance: Importance.high,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _callChannel,
        'Calls',
        description: 'Incoming voice and video calls',
        importance: Importance.max,
        playSound: true,
      ),
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      await Permission.notification.request();
    }

    _ready = true;
  }

  void _onResponse(NotificationResponse response) {
    _handleResponse(response, onReply: onReply, onTap: onTap);
  }

  static void _handleResponse(
    NotificationResponse response, {
    NotificationReplyHandler? onReply,
    NotificationTapHandler? onTap,
  }) {
    Map<String, dynamic> payload = {};
    try {
      if (response.payload != null && response.payload!.isNotEmpty) {
        payload = jsonDecode(response.payload!) as Map<String, dynamic>;
      }
    } catch (_) {}

    final action = response.actionId;
    final conversationId = payload['conversationId'] as String?;
    final callId = payload['callId'] as String?;

    if (action == actionReply && conversationId != null) {
      final text = response.input?.trim() ?? '';
      if (text.isNotEmpty && onReply != null) {
        onReply(conversationId: conversationId, text: text);
      }
      return;
    }

    onTap?.call(conversationId: conversationId, callId: callId, action: action);
  }

  Future<void> showMessage({
    required String conversationId,
    required String title,
    required String body,
    required int id,
  }) async {
    if (!_ready) await init();
    final payload = jsonEncode({'conversationId': conversationId, 'type': 'message'});

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _msgChannel,
        'Messages',
        channelDescription: 'Chat message notifications',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.message,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            actionReply,
            'Reply',
            inputs: [
              AndroidNotificationActionInput(label: 'Reply…'),
            ],
            cancelNotification: true,
          ),
        ],
        styleInformation: BigTextStyleInformation(body, contentTitle: title),
      ),
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  Future<void> showIncomingCall({
    required String callId,
    required String title,
    required String body,
    required bool video,
  }) async {
    if (!_ready) await init();
    final payload = jsonEncode({'callId': callId, 'type': 'incoming_call', 'video': video});
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _callChannel,
        'Calls',
        channelDescription: 'Incoming voice and video calls',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.call,
        fullScreenIntent: true,
        ongoing: true,
        autoCancel: false,
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(actionAcceptCall, 'Accept', showsUserInterface: true),
          AndroidNotificationAction(actionDeclineCall, 'Decline', cancelNotification: true),
        ],
      ),
    );
    await _plugin.show(
      id: 900001,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  Future<void> cancelCall() => _plugin.cancel(id: 900001);

  Future<void> cancel(int id) => _plugin.cancel(id: id);
}

@pragma('vm:entry-point')
void notificationBackgroundHandler(NotificationResponse response) {
  // Reply when app is backgrounded is delivered here; cold start handled on resume.
}
