import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../features/calls/domain/call_history.dart';
import '../models/call_models.dart';
import '../models/models.dart';
import 'token_store.dart';

class CallApi {
  CallApi(this._tokens);

  final TokenStore _tokens;
  final http.Client _http = http.Client();

  Uri _uri(String path) {
    final base = Env.callApiUrl.replaceAll(RegExp(r'/$'), '');
    return Uri.parse('$base$path');
  }

  Future<String?> _refresh() async {
    final refresh = await _tokens.getRefresh();
    if (refresh == null) return null;
    final chatBase = Env.apiBaseUrl.replaceAll(RegExp(r'/$'), '');
    final res = await _http.post(
      Uri.parse('$chatBase/auth/refresh'),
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

  Future<ApiEnvelope<T>> _request<T>(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    T Function(dynamic)? parse,
    bool retry = true,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    final token = await _tokens.getAccess();
    if (token != null) headers['Authorization'] = 'Bearer $token';

    final uri = _uri(path);
    late http.Response res;
    switch (method) {
      case 'POST':
        res = await _http.post(uri, headers: headers, body: body == null ? null : jsonEncode(body));
        break;
      case 'PATCH':
        res = await _http.patch(uri, headers: headers, body: body == null ? null : jsonEncode(body));
        break;
      default:
        res = await _http.get(uri, headers: headers);
    }

    if (res.statusCode == 401 && retry) {
      final next = await _refresh();
      if (next != null) {
        return _request(path, method: method, body: body, parse: parse, retry: false);
      }
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final env = ApiEnvelope.fromJson(json, parse);
    if (res.statusCode >= 400) {
      throw Exception(env.error?.message ?? 'Call API failed (${res.statusCode})');
    }
    return env;
  }

  Future<List<IceServer>> iceServers() async {
    final env = await _request<List<IceServer>>(
      '/ice-servers',
      parse: (d) {
        final map = d as Map<String, dynamic>;
        final list = map['iceServers'] as List? ?? const [];
        return list.map((e) => IceServer.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
    return env.data ?? [];
  }

  Future<CallView> start({
    required String callType,
    required List<String> participantIds,
    String? conversationId,
    bool isGroup = false,
  }) async {
    final env = await _request<CallView>(
      '/calls',
      method: 'POST',
      body: {
        'callType': callType,
        'participantIds': participantIds,
        'isGroup': isGroup,
        'conversationId': ?conversationId,
      },
      parse: (d) => CallView.fromJson(d as Map<String, dynamic>),
    );
    return env.data!;
  }

  Future<CallView> accept(String id) async {
    final env = await _request<CallView>(
      '/calls/$id/accept',
      method: 'POST',
      parse: (d) => CallView.fromJson(d as Map<String, dynamic>),
    );
    return env.data!;
  }

  Future<void> reject(String id) =>
      _request('/calls/$id/reject', method: 'POST', parse: (_) => null);

  Future<CallView> end(String id) async {
    final env = await _request<CallView>(
      '/calls/$id/end',
      method: 'POST',
      parse: (d) => CallView.fromJson(d as Map<String, dynamic>),
    );
    return env.data!;
  }

  Future<void> media(
    String id, {
    bool? muted,
    bool? cameraOn,
    bool? screenShare,
    bool? raisedHand,
  }) =>
      _request(
        '/calls/$id/media',
        method: 'PATCH',
        body: {
          'muted': ?muted,
          'cameraOn': ?cameraOn,
          'screenShare': ?screenShare,
          'raisedHand': ?raisedHand,
        },
        parse: (_) => null,
      );

  Future<void> reportQuality(String id, Map<String, dynamic> report) =>
      _request('/calls/$id/quality', method: 'POST', body: report, parse: (_) => null);

  Future<void> invite(String id, List<String> userIds) =>
      _request('/calls/$id/invite', method: 'POST', body: {'userIds': userIds}, parse: (_) => null);

  Future<List<CallRecord>> history() async {
    final env = await _request<List<CallRecord>>(
      '/calls',
      parse: (d) => (d as List).map((e) => CallRecord.fromJson(e as Map<String, dynamic>)).toList(),
    );
    return env.data ?? const [];
  }

  Future<List<MissedCallRecord>> missed() async {
    final env = await _request<List<MissedCallRecord>>(
      '/calls/missed',
      parse: (d) => (d as List).map((e) => MissedCallRecord.fromJson(e as Map<String, dynamic>)).toList(),
    );
    return env.data ?? const [];
  }
}
