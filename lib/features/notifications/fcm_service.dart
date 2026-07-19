import 'package:flutter/foundation.dart';

/// FCM / APNs push facade — ready for Firebase wiring without requiring it yet.
///
/// Backend currently accepts device tokens via POST /devices. When Firebase is
/// added, implement [obtainToken] / [onMessage] using firebase_messaging and
/// keep [DeviceTokenService] as the registration path.
abstract class PushMessagingService {
  Future<String?> obtainToken();
  Future<void> deleteToken();
  Stream<Map<String, dynamic>> get onForegroundMessage;
  Stream<Map<String, dynamic>> get onMessageOpenedApp;
  Future<Map<String, dynamic>?> getInitialMessage();
}

/// Local stand-in until Firebase Cloud Messaging is configured.
class LocalPushMessagingService implements PushMessagingService {
  @override
  Future<String?> obtainToken() async => null;

  @override
  Future<void> deleteToken() async {}

  @override
  Stream<Map<String, dynamic>> get onForegroundMessage => const Stream.empty();

  @override
  Stream<Map<String, dynamic>> get onMessageOpenedApp => const Stream.empty();

  @override
  Future<Map<String, dynamic>?> getInitialMessage() async => null;
}

/// Maps a remote push data payload into local notification display kinds.
enum PushNotificationKind {
  message,
  groupMessage,
  voiceCall,
  videoCall,
  missedCall,
  reaction,
  reply,
  mention,
  friendRequest,
  friendAccepted,
  mediaUploadComplete,
  mediaDownloadComplete,
  typing,
  story,
  system,
  silent,
}

PushNotificationKind classifyPushPayload(Map<String, dynamic> data) {
  final type = (data['type'] as String?)?.toLowerCase() ?? '';
  switch (type) {
    case 'message':
    case 'chat_message':
      return data['isGroup'] == true ? PushNotificationKind.groupMessage : PushNotificationKind.message;
    case 'incoming_call':
    case 'call':
      return data['video'] == true ? PushNotificationKind.videoCall : PushNotificationKind.voiceCall;
    case 'missed_call':
      return PushNotificationKind.missedCall;
    case 'reaction':
      return PushNotificationKind.reaction;
    case 'reply':
      return PushNotificationKind.reply;
    case 'mention':
      return PushNotificationKind.mention;
    case 'friend_request':
      return PushNotificationKind.friendRequest;
    case 'friend_accepted':
      return PushNotificationKind.friendAccepted;
    case 'media_upload_complete':
      return PushNotificationKind.mediaUploadComplete;
    case 'media_download_complete':
      return PushNotificationKind.mediaDownloadComplete;
    case 'typing':
      return PushNotificationKind.typing;
    case 'story':
      return PushNotificationKind.story;
    case 'silent':
    case 'data':
      return PushNotificationKind.silent;
    default:
      if (kDebugMode && type.isNotEmpty) {
        debugPrint('Unknown push type: $type');
      }
      return PushNotificationKind.system;
  }
}
