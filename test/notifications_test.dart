import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_chat/features/notifications/deep_link_router.dart';
import 'package:pulse_chat/features/notifications/fcm_service.dart';

void main() {
  group('DeepLink.fromPayload', () {
    test('maps message payload to chat/message', () {
      final link = DeepLink.fromPayload({
        'type': 'message',
        'conversationId': 'c1',
        'messageId': 'm1',
      });
      expect(link.type, DeepLinkType.message);
      expect(link.conversationId, 'c1');
      expect(link.messageId, 'm1');
    });

    test('maps video call payload', () {
      final link = DeepLink.fromPayload({
        'type': 'incoming_call',
        'callId': 'call1',
        'video': true,
      });
      expect(link.type, DeepLinkType.videoCall);
      expect(link.callId, 'call1');
    });

    test('falls back to chat when only conversationId is present', () {
      final link = DeepLink.fromPayload({'conversationId': 'c9'});
      expect(link.type, DeepLinkType.chat);
    });
  });

  group('classifyPushPayload', () {
    test('classifies core notification kinds', () {
      expect(classifyPushPayload({'type': 'message'}), PushNotificationKind.message);
      expect(
        classifyPushPayload({'type': 'message', 'isGroup': true}),
        PushNotificationKind.groupMessage,
      );
      expect(classifyPushPayload({'type': 'reaction'}), PushNotificationKind.reaction);
      expect(classifyPushPayload({'type': 'missed_call'}), PushNotificationKind.missedCall);
      expect(classifyPushPayload({'type': 'silent'}), PushNotificationKind.silent);
      expect(
        classifyPushPayload({'type': 'incoming_call', 'video': true}),
        PushNotificationKind.videoCall,
      );
    });
  });
}
