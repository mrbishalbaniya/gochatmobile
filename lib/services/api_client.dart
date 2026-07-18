import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../models/models.dart';
import 'token_store.dart';

class ApiClient {
  ApiClient(this._tokens);

  final TokenStore _tokens;
  final http.Client _http = http.Client();

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Env.apiBaseUrl.replaceAll(RegExp(r'/$'), '');
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  Future<String?> _refreshAccess() async {
    final refresh = await _tokens.getRefresh();
    if (refresh == null || refresh.isEmpty) return null;
    final res = await _http.post(
      _uri('/auth/refresh'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'refreshToken': refresh}),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      await _tokens.clear();
      return null;
    }
    final env = ApiEnvelope.fromJson(body, (d) => AuthResponse.fromJson(d as Map<String, dynamic>));
    if (env.data == null) {
      await _tokens.clear();
      return null;
    }
    await _tokens.setTokens(env.data!.accessToken, env.data!.refreshToken);
    return env.data!.accessToken;
  }

  Future<ApiEnvelope<T>> request<T>(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, String>? query,
    T Function(dynamic)? parse,
    bool retry = true,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    final token = await _tokens.getAccess();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final uri = _uri(path, query);
    late http.Response res;
    switch (method) {
      case 'POST':
        res = await _http.post(uri, headers: headers, body: body == null ? null : jsonEncode(body));
        break;
      case 'PATCH':
        res = await _http.patch(uri, headers: headers, body: body == null ? null : jsonEncode(body));
        break;
      case 'DELETE':
        res = await _http.delete(uri, headers: headers);
        break;
      default:
        res = await _http.get(uri, headers: headers);
    }

    if (res.statusCode == 401 && retry) {
      final next = await _refreshAccess();
      if (next != null) {
        return request(path, method: method, body: body, query: query, parse: parse, retry: false);
      }
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final env = ApiEnvelope.fromJson(json, parse);
    if (res.statusCode >= 400) {
      throw Exception(env.error?.message ?? 'Request failed (${res.statusCode})');
    }
    return env;
  }

  Future<AuthResponse> login(String email, String password) async {
    final env = await request<AuthResponse>(
      '/auth/login',
      method: 'POST',
      body: {'email': email, 'password': password},
      parse: (d) => AuthResponse.fromJson(d as Map<String, dynamic>),
    );
    final data = env.data!;
    await _tokens.setTokens(data.accessToken, data.refreshToken);
    return data;
  }

  Future<AuthResponse> register({
    required String email,
    required String username,
    required String displayName,
    required String password,
  }) async {
    final env = await request<AuthResponse>(
      '/auth/register',
      method: 'POST',
      body: {
        'email': email,
        'username': username,
        'displayName': displayName,
        'password': password,
      },
      parse: (d) => AuthResponse.fromJson(d as Map<String, dynamic>),
    );
    final data = env.data!;
    await _tokens.setTokens(data.accessToken, data.refreshToken);
    return data;
  }

  Future<void> logout() async {
    final refresh = await _tokens.getRefresh();
    try {
      if (refresh != null) {
        await request('/auth/logout', method: 'POST', body: {'refreshToken': refresh}, parse: (_) => null);
      }
    } catch (_) {}
    await _tokens.clear();
  }

  Future<User> me() async {
    final env = await request<User>('/me', parse: (d) => User.fromJson(d as Map<String, dynamic>));
    return env.data!;
  }

  Future<List<User>> searchUsers(String q) async {
    final env = await request<List<User>>(
      '/users/search',
      query: {'q': q},
      parse: (d) => (d as List).map((e) => User.fromJson(e as Map<String, dynamic>)).toList(),
    );
    return env.data ?? [];
  }

  Future<List<ConversationView>> listConversations({bool archived = false}) async {
    final env = await request<List<ConversationView>>(
      '/conversations',
      query: {'archived': '$archived'},
      parse: (d) => (d as List).map((e) => ConversationView.fromJson(e as Map<String, dynamic>)).toList(),
    );
    return env.data ?? [];
  }

  Future<ConversationView> createConversation({
    required String type,
    String? title,
    List<String>? memberIds,
  }) async {
    final env = await request<ConversationView>(
      '/conversations',
      method: 'POST',
      body: {
        'type': type,
        'title': ?title,
        'memberIds': ?memberIds,
      },
      parse: (d) => ConversationView.fromJson(d as Map<String, dynamic>),
    );
    return env.data!;
  }

  Future<ConversationView> getConversation(String id) async {
    final env = await request<ConversationView>(
      '/conversations/$id',
      parse: (d) => ConversationView.fromJson(d as Map<String, dynamic>),
    );
    return env.data!;
  }

  Future<List<MessageView>> listMessages(String id, {String? before, int limit = 40}) async {
    final query = <String, String>{'limit': '$limit'};
    if (before != null) query['before'] = before;
    final env = await request<List<MessageView>>(
      '/conversations/$id/messages',
      query: query,
      parse: (d) => (d as List).map((e) => MessageView.fromJson(e as Map<String, dynamic>)).toList(),
    );
    return env.data ?? [];
  }

  Future<MessageView> sendMessage(
    String id, {
    required String body,
    String type = 'text',
    String? clientMessageId,
    String? replyToId,
  }) async {
    final env = await request<MessageView>(
      '/conversations/$id/messages',
      method: 'POST',
      body: {
        'type': type,
        'body': body,
        'clientMessageId': ?clientMessageId,
        'replyToId': ?replyToId,
      },
      parse: (d) => MessageView.fromJson(d as Map<String, dynamic>),
    );
    return env.data!;
  }

  Future<void> archive(String id, bool value) =>
      request('/conversations/$id/archive', method: 'POST', query: {'value': '$value'}, parse: (_) => null);

  Future<void> mute(String id, bool value) =>
      request('/conversations/$id/mute', method: 'POST', query: {'value': '$value'}, parse: (_) => null);

  Future<void> clearHistory(String id) =>
      request('/conversations/$id/clear', method: 'POST', parse: (_) => null);

  Future<void> markRead(String conversationId, List<String> messageIds) => request(
        '/conversations/$conversationId/receipts',
        method: 'POST',
        body: {'messageIds': messageIds, 'status': 'read'},
        parse: (_) => null,
      );

  Future<void> presence(String status) =>
      request('/presence', method: 'POST', body: {'status': status}, parse: (_) => null);

  Future<void> typing(String conversationId, bool isTyping) => request(
        '/conversations/$conversationId/typing',
        method: 'POST',
        body: {'isTyping': isTyping, 'isRecording': false},
        parse: (_) => null,
      );
}
