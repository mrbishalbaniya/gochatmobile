import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../features/notifications/deep_link_router.dart';
import '../features/notifications/notification_permissions.dart';
import '../features/notifications/notification_settings.dart';
import '../features/security/data/secure_vault.dart';

typedef NotificationReplyHandler = Future<void> Function({
  required String conversationId,
  required String text,
});

typedef NotificationTapHandler = void Function({
  String? conversationId,
  String? callId,
  String? messageId,
  String? action,
  Map<String, dynamic>? payload,
});

/// Production local notification manager with grouping, actions, and cold-start.
class NotificationService {
  NotificationService({
    NotificationSettings? settings,
    DeepLinkRouter? router,
  })  : settings = settings ?? NotificationSettings(),
        router = router ?? DeepLinkRouter();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final NotificationSettings settings;
  final DeepLinkRouter router;
  final _storage = SecureVault.defaultStorage;
  final _permissions = const NotificationPermissionManager();

  NotificationReplyHandler? onReply;
  NotificationTapHandler? onTap;
  bool _ready = false;

  static const _msgChannel = 'pulse_messages';
  static const _callChannel = 'pulse_calls';
  static const _systemChannel = 'pulse_system';
  static const _groupKey = 'pulse_chat_group';
  static const pendingReplyKey = 'pulse_pending_notif_reply';
  static const _pendingReplyKey = pendingReplyKey;

  static const actionReply = 'reply';
  static const actionAcceptCall = 'accept_call';
  static const actionDeclineCall = 'decline_call';
  static const actionMarkRead = 'mark_read';
  static const actionMute = 'mute_chat';

  Future<void> init() async {
    if (_ready) return;
    await settings.load();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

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
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _systemChannel,
        'System',
        description: 'Uploads, sync, and announcements',
        importance: Importance.defaultImportance,
      ),
    );

    await _permissions.ensure();
    _ready = true;

    // Cold start from notification tap.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true && launch?.notificationResponse != null) {
      _handleResponse(launch!.notificationResponse!, deferNavigation: true);
    }
  }

  Future<void> processPendingReplies(NotificationReplyHandler handler) async {
    final raw = await _storage.read(key: _pendingReplyKey);
    if (raw == null || raw.isEmpty) return;
    await _storage.delete(key: _pendingReplyKey);
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final cid = j['conversationId'] as String?;
      final text = j['text'] as String?;
      if (cid != null && text != null && text.isNotEmpty) {
        await handler(conversationId: cid, text: text);
      }
    } catch (_) {}
  }

  void _onResponse(NotificationResponse response) {
    _handleResponse(response);
  }

  void _handleResponse(NotificationResponse response, {bool deferNavigation = false}) {
    Map<String, dynamic> payload = {};
    try {
      if (response.payload != null && response.payload!.isNotEmpty) {
        payload = jsonDecode(response.payload!) as Map<String, dynamic>;
      }
    } catch (_) {}

    final action = response.actionId;
    final conversationId = payload['conversationId'] as String?;
    final callId = payload['callId'] as String?;
    final messageId = payload['messageId'] as String?;

    if (action == actionReply && conversationId != null) {
      final text = response.input?.trim() ?? '';
      if (text.isNotEmpty) {
        if (onReply != null) {
          onReply!(conversationId: conversationId, text: text);
        } else {
          _storage.write(
            key: _pendingReplyKey,
            value: jsonEncode({'conversationId': conversationId, 'text': text}),
          );
        }
      }
      return;
    }

    if (action == actionMute && conversationId != null) {
      // Prefer app-level handler (API mute + local settings); fall back locally.
      if (onTap != null) {
        onTap!(
          conversationId: conversationId,
          callId: callId,
          messageId: messageId,
          action: action,
          payload: payload,
        );
      } else {
        settings.muteConversation(conversationId, true);
      }
      return;
    }

    onTap?.call(
      conversationId: conversationId,
      callId: callId,
      messageId: messageId,
      action: action,
      payload: payload,
    );

    if (action == actionAcceptCall || action == actionDeclineCall) {
      payload['action'] = action;
    }

    final link = DeepLink.fromPayload({...payload, 'action': ?action});
    if (deferNavigation) {
      router.pending = link;
    } else {
      router.handle(link);
    }
  }

  int conversationNotifId(String conversationId) => conversationId.hashCode & 0x7fffffff;

  Future<void> showMessage({
    required String conversationId,
    required String title,
    required String body,
    required int id,
    String? messageId,
    String? senderName,
    bool isGroup = false,
    int unreadCount = 1,
  }) async {
    if (!_ready) await init();
    if (!settings.shouldNotifyMessage(conversationId: conversationId, isGroup: isGroup)) {
      return;
    }

    final preview = settings.showPreview ? body : 'New message';
    final displayTitle = unreadCount > 1 ? '$title ($unreadCount)' : title;
    final payload = jsonEncode({
      'conversationId': conversationId,
      'messageId': ?messageId,
      'type': 'message',
    });

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _msgChannel,
        'Messages',
        channelDescription: 'Chat message notifications',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.message,
        groupKey: _groupKey,
        setAsGroupSummary: false,
        number: settings.badgeEnabled ? unreadCount : null,
        playSound: settings.sound,
        enableVibration: settings.vibration,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            actionReply,
            'Reply',
            inputs: [const AndroidNotificationActionInput(label: 'Reply…')],
            cancelNotification: true,
          ),
          const AndroidNotificationAction(actionMarkRead, 'Mark read'),
          const AndroidNotificationAction(actionMute, 'Mute'),
        ],
        styleInformation: BigTextStyleInformation(preview, contentTitle: displayTitle),
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: settings.popupEnabled,
        presentBadge: settings.badgeEnabled,
        presentSound: settings.sound,
        threadIdentifier: conversationId,
      ),
    );

    await _plugin.show(
      id: id,
      title: displayTitle,
      body: preview,
      notificationDetails: details,
      payload: payload,
    );

    // Summary notification for the group.
    await _plugin.show(
      id: 880001,
      title: 'Pulse',
      body: 'New messages',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _msgChannel,
          'Messages',
          channelDescription: 'Chat message notifications',
          importance: Importance.low,
          priority: Priority.low,
          groupKey: _groupKey,
          setAsGroupSummary: true,
          styleInformation: InboxStyleInformation(
            const ['Open Pulse to catch up'],
            contentTitle: 'Pulse',
            summaryText: 'Conversations',
          ),
        ),
      ),
      payload: jsonEncode({'type': 'message'}),
    );
  }

  Future<void> showReaction({
    required String conversationId,
    required String title,
    required String body,
  }) async {
    if (!settings.shouldNotifyReaction()) return;
    await showSystem(title: title, body: body, payload: {
      'type': 'reaction',
      'conversationId': conversationId,
    });
  }

  Future<void> showSystem({
    required String title,
    required String body,
    Map<String, dynamic>? payload,
  }) async {
    if (!_ready) await init();
    if (!settings.enabled) return;
    await _plugin.show(
      id: DateTime.now().millisecondsSinceEpoch & 0x7fffffff,
      title: title,
      body: settings.showPreview ? body : 'Pulse update',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _systemChannel,
          'System',
          channelDescription: 'Uploads, sync, and announcements',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          playSound: settings.sound,
        ),
      ),
      payload: jsonEncode(payload ?? {'type': 'system'}),
    );
  }

  Future<void> showUploadProgress({
    required String title,
    required String body,
    required int progress,
    required int max,
    required int id,
  }) async {
    if (!_ready) await init();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _systemChannel,
          'System',
          channelDescription: 'Uploads, sync, and announcements',
          importance: Importance.low,
          priority: Priority.low,
          onlyAlertOnce: true,
          showProgress: true,
          maxProgress: max,
          progress: progress,
          ongoing: progress < max,
        ),
      ),
    );
  }

  Future<void> showIncomingCall({
    required String callId,
    required String title,
    required String body,
    required bool video,
  }) async {
    if (!_ready) await init();
    if (!settings.shouldNotifyCall()) return;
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
        playSound: settings.sound,
        enableVibration: settings.vibration,
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(actionAcceptCall, 'Accept', showsUserInterface: true),
          AndroidNotificationAction(actionDeclineCall, 'Decline', cancelNotification: true),
        ],
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );
    await _plugin.show(id: 900001, title: title, body: body, notificationDetails: details, payload: payload);
  }

  Future<void> cancelCall() => _plugin.cancel(id: 900001);

  Future<void> showOngoingCall({
    required String callId,
    required String title,
    required String body,
    required bool video,
  }) async {
    if (!_ready) await init();
    final payload = jsonEncode({'callId': callId, 'type': 'ongoing_call', 'video': video});
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _callChannel,
        'Calls',
        channelDescription: 'Incoming voice and video calls',
        importance: Importance.low,
        priority: Priority.low,
        category: AndroidNotificationCategory.call,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(actionDeclineCall, 'End', cancelNotification: true, showsUserInterface: true),
        ],
      ),
    );
    await _plugin.show(id: 900003, title: title, body: body, notificationDetails: details, payload: payload);
  }

  Future<void> cancelOngoingCall() => _plugin.cancel(id: 900003);

  Future<void> showMissedCall({required String title, required String body}) async {
    if (!_ready) await init();
    if (!settings.shouldNotifyCall()) return;
    await _plugin.show(
      id: 900002,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _callChannel,
          'Calls',
          channelDescription: 'Incoming voice and video calls',
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.missedCall,
        ),
      ),
      payload: jsonEncode({'type': 'missed_call'}),
    );
  }

  Future<void> showCallEnded({required String title, required String body}) async {
    if (!_ready) await init();
    await _plugin.show(
      id: 900004,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _callChannel,
          'Calls',
          channelDescription: 'Incoming voice and video calls',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  Future<void> cancel(int id) => _plugin.cancel(id: id);
  Future<void> cancelConversation(String conversationId) =>
      _plugin.cancel(id: conversationNotifId(conversationId));
}

@pragma('vm:entry-point')
void notificationBackgroundHandler(NotificationResponse response) {
  // Persist reply for processing when isolate reconnects.
  try {
    if (response.actionId == NotificationService.actionReply) {
      final payload = response.payload == null ? <String, dynamic>{} : jsonDecode(response.payload!) as Map<String, dynamic>;
      final cid = payload['conversationId'] as String?;
      final text = response.input?.trim() ?? '';
      if (cid != null && text.isNotEmpty) {
        // Secure storage from background isolate — best effort.
        SecureVault.defaultStorage.write(
          key: 'pulse_pending_notif_reply',
          value: jsonEncode({'conversationId': cid, 'text': text}),
        );
      }
    }
  } catch (_) {}
}
