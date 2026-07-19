import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../models/models.dart';
import 'token_store.dart';

class ApiClient {
  ApiClient(this._tokens, {http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final TokenStore _tokens;
  final http.Client _http;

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

  Future<User> updateProfile({
    String? displayName,
    String? bio,
    String? avatarUrl,
  }) async {
    final env = await request<User>(
      '/me',
      method: 'PATCH',
      body: {
        'displayName': ?displayName,
        'bio': ?bio,
        'avatarUrl': ?avatarUrl,
      },
      parse: (d) => User.fromJson(d as Map<String, dynamic>),
    );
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
    String? description,
    List<String>? memberIds,
    bool isTemporary = false,
  }) async {
    final env = await request<ConversationView>(
      '/conversations',
      method: 'POST',
      body: {
        'type': type,
        'title': ?title,
        'description': ?description,
        'memberIds': ?memberIds,
        'isTemporary': isTemporary,
      },
      parse: (d) => ConversationView.fromJson(d as Map<String, dynamic>),
    );
    return env.data!;
  }

  Future<void> addMembers(String conversationId, List<String> memberIds) => request(
        '/conversations/$conversationId/members',
        method: 'POST',
        body: {'memberIds': memberIds},
        parse: (_) => null,
      );

  Future<void> pinConversation(String id, bool value) =>
      request('/conversations/$id/pin', method: 'POST', query: {'value': '$value'}, parse: (_) => null);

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

  Future<void> registerDevice({required String token, required String platform}) => request(
        '/devices',
        method: 'POST',
        body: {'token': token, 'platform': platform},
        parse: (_) => null,
      );

  Future<Map<String, dynamic>> getChatSettings() async {
    final env = await request<Map<String, dynamic>>(
      '/settings',
      parse: (d) => d as Map<String, dynamic>,
    );
    return env.data ?? const {};
  }

  Future<void> updateChatSettings({
    bool? notificationEnabled,
    bool? soundEnabled,
    bool? readReceiptsEnabled,
    bool? lastSeenVisible,
  }) =>
      request(
        '/settings',
        method: 'PATCH',
        body: {
          'notificationEnabled': ?notificationEnabled,
          'soundEnabled': ?soundEnabled,
          'readReceiptsEnabled': ?readReceiptsEnabled,
          'lastSeenVisible': ?lastSeenVisible,
        },
        parse: (_) => null,
      );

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

  Future<void> typing(String conversationId, bool isTyping, {bool isRecording = false}) => request(
        '/conversations/$conversationId/typing',
        method: 'POST',
        body: {'isTyping': isTyping, 'isRecording': isRecording},
        parse: (_) => null,
      );

  Future<void> pinMessage(String conversationId, String messageId, bool value) => request(
        '/conversations/$conversationId/messages/$messageId/pin',
        method: 'POST',
        query: {'value': '$value'},
        parse: (_) => null,
      );

  Future<List<String>> listPinnedIds(String conversationId) async {
    final env = await request<List<dynamic>>(
      '/conversations/$conversationId/pins',
      parse: (d) => d as List<dynamic>,
    );
    final raw = env.data ?? const [];
    return raw.map((e) {
      if (e is Map<String, dynamic>) {
        return (e['messageId'] as String?) ?? (e['id'] as String?) ?? '';
      }
      return '';
    }).where((id) => id.isNotEmpty).toList();
  }

  Future<void> starMessage(String messageId, bool value) => request(
        '/messages/$messageId/star',
        method: 'POST',
        query: {'value': '$value'},
        parse: (_) => null,
      );

  Future<List<MessageView>> forwardMessages({
    required String targetConversationId,
    required List<String> messageIds,
  }) async {
    final env = await request<List<MessageView>>(
      '/messages/forward',
      method: 'POST',
      body: {
        'targetConversationId': targetConversationId,
        'messageIds': messageIds,
      },
      parse: (d) => (d as List).map((e) => MessageView.fromJson(e as Map<String, dynamic>)).toList(),
    );
    return env.data ?? [];
  }

  Future<void> markDelivered(String conversationId, List<String> messageIds) => request(
        '/conversations/$conversationId/receipts',
        method: 'POST',
        body: {'messageIds': messageIds, 'status': 'delivered'},
        parse: (_) => null,
      );

  Future<String?> getDraft(String conversationId) async {
    final env = await request<Map<String, dynamic>>(
      '/conversations/$conversationId/draft',
      parse: (d) => d as Map<String, dynamic>,
    );
    return env.data?['body'] as String?;
  }

  Future<void> saveDraft(String conversationId, String body) => request(
        '/conversations/$conversationId/draft',
        method: 'PUT',
        body: {'body': body},
        parse: (_) => null,
      );

  Future<void> reactMessage(String messageId, String emoji, {bool remove = false}) => request(
        '/messages/$messageId/react',
        method: 'POST',
        query: {'remove': '$remove'},
        body: {'emoji': emoji},
        parse: (_) => null,
      );

  Future<MessageView> editMessage(String messageId, String body) async {
    final env = await request<MessageView>(
      '/messages/$messageId',
      method: 'PATCH',
      body: {'body': body},
      parse: (d) => MessageView.fromJson(d as Map<String, dynamic>),
    );
    return env.data!;
  }

  Future<void> deleteMessage(String messageId, {bool forEveryone = false}) => request(
        '/messages/$messageId',
        method: 'DELETE',
        query: {'forEveryone': '$forEveryone'},
        parse: (_) => null,
      );

  Future<void> blockUser(String userId, {String? reason}) => request(
        '/block',
        method: 'POST',
        body: {'userId': userId, 'reason': ?reason},
        parse: (_) => null,
      );

  /// Multipart upload for images / docs / voice notes.
  Future<MessageView> uploadAttachment(
    String conversationId, {
    required File file,
    required String fileName,
    String? mimeType,
    String? body,
    String? type,
    int? durationMs,
    String? waveform,
  }) async {
    Future<MessageView> once(bool retry) async {
      final headers = <String, String>{};
      final token = await _tokens.getAccess();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final uri = _uri('/conversations/$conversationId/upload');
      final req = http.MultipartRequest('POST', uri);
      req.headers.addAll(headers);
      req.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: fileName,
        ),
      );
      if (body != null && body.isNotEmpty) req.fields['body'] = body;
      if (type != null && type.isNotEmpty) req.fields['type'] = type;
      if (durationMs != null) req.fields['durationMs'] = '$durationMs';
      if (waveform != null && waveform.isNotEmpty) req.fields['waveform'] = waveform;
      if (mimeType != null && mimeType.isNotEmpty) req.fields['mimeType'] = mimeType;

      final streamed = await _http.send(req);
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode == 401 && retry) {
        final next = await _refreshAccess();
        if (next != null) return once(false);
      }
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final env = ApiEnvelope.fromJson(json, (d) => MessageView.fromJson(d as Map<String, dynamic>));
      if (res.statusCode >= 400) {
        throw Exception(env.error?.message ?? 'Upload failed (${res.statusCode})');
      }
      return env.data!;
    }

    return once(true);
  }
}
