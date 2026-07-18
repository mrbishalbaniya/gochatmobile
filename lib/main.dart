import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/auth_provider.dart';
import 'providers/chat_provider.dart';
import 'services/api_client.dart';
import 'services/chat_socket.dart';
import 'services/token_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokens = TokenStore();
  final api = ApiClient(tokens);
  final socket = ChatSocket(tokens);
  final auth = AuthProvider(api, tokens, socket);
  final chat = ChatProvider(api, socket);

  await auth.bootstrap();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: chat),
        Provider.value(value: api),
        Provider.value(value: socket),
      ],
      child: const PulseApp(),
    ),
  );
}
