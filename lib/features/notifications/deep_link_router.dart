import 'package:flutter/material.dart';

import '../../screens/chat_screen.dart';
import '../../screens/settings_screen.dart';

/// Global navigator for notification / deep-link routing.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

enum DeepLinkType {
  chat,
  message,
  voiceCall,
  videoCall,
  profile,
  settings,
  media,
  unknown,
}

class DeepLink {
  DeepLink({
    required this.type,
    this.conversationId,
    this.messageId,
    this.callId,
    this.userId,
    this.extra = const {},
  });

  final DeepLinkType type;
  final String? conversationId;
  final String? messageId;
  final String? callId;
  final String? userId;
  final Map<String, dynamic> extra;

  factory DeepLink.fromPayload(Map<String, dynamic> payload) {
    final typeStr = (payload['type'] as String?) ?? '';
    final conversationId = payload['conversationId'] as String?;
    final messageId = payload['messageId'] as String?;
    final callId = payload['callId'] as String?;
    final userId = payload['userId'] as String?;
    final video = payload['video'] == true;

    DeepLinkType type;
    switch (typeStr) {
      case 'message':
      case 'reply':
      case 'mention':
      case 'reaction':
        type = messageId != null ? DeepLinkType.message : DeepLinkType.chat;
      case 'incoming_call':
      case 'ongoing_call':
      case 'missed_call':
        type = video ? DeepLinkType.videoCall : DeepLinkType.voiceCall;
      case 'settings':
        type = DeepLinkType.settings;
      case 'profile':
        type = DeepLinkType.profile;
      case 'media':
        type = DeepLinkType.media;
      default:
        if (conversationId != null) {
          type = DeepLinkType.chat;
        } else if (callId != null) {
          type = video ? DeepLinkType.videoCall : DeepLinkType.voiceCall;
        } else {
          type = DeepLinkType.unknown;
        }
    }

    return DeepLink(
      type: type,
      conversationId: conversationId,
      messageId: messageId,
      callId: callId,
      userId: userId,
      extra: payload,
    );
  }
}

typedef CallActionHandler = Future<void> Function(String? action, String? callId);

/// Routes deep links / notification taps into the right screen.
class DeepLinkRouter {
  DeepLinkRouter({this.onCallAction});

  CallActionHandler? onCallAction;
  DeepLink? pending;

  Future<void> handle(DeepLink link) async {
    final nav = appNavigatorKey.currentState;
    if (nav == null) {
      pending = link;
      return;
    }
    await _navigate(nav, link);
  }

  Future<void> flushPending() async {
    final link = pending;
    if (link == null) return;
    pending = null;
    await handle(link);
  }

  Future<void> _navigate(NavigatorState nav, DeepLink link) async {
    switch (link.type) {
      case DeepLinkType.chat:
      case DeepLinkType.message:
      case DeepLinkType.media:
        final id = link.conversationId;
        if (id == null) return;
        nav.push(MaterialPageRoute(builder: (_) => ChatScreen(conversationId: id)));
      case DeepLinkType.settings:
      case DeepLinkType.profile:
        nav.push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
      case DeepLinkType.voiceCall:
      case DeepLinkType.videoCall:
        final action = link.extra['action'] as String?;
        if (action != null && onCallAction != null) {
          await onCallAction!(action, link.callId);
        }
      case DeepLinkType.unknown:
        break;
    }
  }
}
