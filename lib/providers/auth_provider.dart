import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/call_socket.dart';
import '../services/chat_socket.dart';
import '../services/token_store.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this.api, this.tokens, this.socket, this.callSocket);

  final ApiClient api;
  final TokenStore tokens;
  final ChatSocket socket;
  final CallSocket callSocket;

  User? user;
  bool loading = true;
  String? error;

  Future<void> bootstrap() async {
    loading = true;
    notifyListeners();
    try {
      final access = await tokens.getAccess();
      if (access == null || access.isEmpty) {
        user = null;
      } else {
        user = await api.me();
        await Future.wait([socket.connect(), callSocket.connect()]);
        unawaitedPresence();
      }
    } catch (_) {
      await tokens.clear();
      user = null;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void unawaitedPresence() {
    api.presence('online').then((_) {}, onError: (_) {});
  }

  Future<void> login(String email, String password) async {
    error = null;
    notifyListeners();
    try {
      final auth = await api.login(email.trim(), password);
      user = auth.user;
      await Future.wait([socket.connect(), callSocket.connect()]);
      unawaitedPresence();
      notifyListeners();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> register({
    required String email,
    required String username,
    required String displayName,
    required String password,
  }) async {
    error = null;
    notifyListeners();
    try {
      final auth = await api.register(
        email: email.trim(),
        username: username.trim(),
        displayName: displayName.trim(),
        password: password,
      );
      user = auth.user;
      await Future.wait([socket.connect(), callSocket.connect()]);
      unawaitedPresence();
      notifyListeners();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> logout() async {
    await Future.wait([
      socket.disconnect(reconnect: false),
      callSocket.disconnect(reconnect: false),
    ]);
    await api.logout();
    user = null;
    notifyListeners();
  }
}
