import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'notifications/notification_service.dart';
import 'providers/auth_provider.dart';
import 'providers/call_provider.dart';
import 'providers/chat_provider.dart';
import 'services/api_client.dart';
import 'services/call_api.dart';
import 'services/call_socket.dart';
import 'services/chat_socket.dart';
import 'services/token_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokens = TokenStore();
  final api = ApiClient(tokens);
  final socket = ChatSocket(tokens);
  final callSocket = CallSocket(tokens);
  final callApi = CallApi(tokens);
  final notifications = NotificationService();
  await notifications.init();

  final auth = AuthProvider(api, tokens, socket, callSocket);
  late final ChatProvider chat;
  late final CallProvider calls;

  chat = ChatProvider(
    api,
    socket,
    notifications: notifications,
    meIdGetter: () => auth.user?.id,
  );

  calls = CallProvider(
    callApi: callApi,
    callSocket: callSocket,
    notifications: notifications,
    meIdGetter: () => auth.user?.id,
  );

  notifications.onReply = ({required conversationId, required text}) async {
    await chat.replyFromNotification(conversationId, text);
  };
  notifications.onTap = ({conversationId, callId, action}) {
    if (action == NotificationService.actionAcceptCall ||
        action == NotificationService.actionDeclineCall) {
      calls.handleNotificationAction(action, callId);
    }
  };

  await auth.bootstrap();
  await calls.initRenderers();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: chat),
        ChangeNotifierProvider.value(value: calls),
        Provider.value(value: api),
        Provider.value(value: socket),
        Provider.value(value: notifications),
      ],
      child: const PulseApp(),
    ),
  );
}
