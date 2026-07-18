import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/env.dart';
import 'token_store.dart';

typedef CallWsHandler = void Function(Map<String, dynamic> event);

class CallSocket {
  CallSocket(this._tokens);

  final TokenStore _tokens;
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _ping;
  Timer? _reconnect;
  int _attempt = 0;
  bool _manualClose = false;
  final _handlers = <CallWsHandler>[];

  void addHandler(CallWsHandler h) => _handlers.add(h);
  void removeHandler(CallWsHandler h) => _handlers.remove(h);

  Future<void> connect() async {
    _manualClose = false;
    await disconnect(reconnect: false);
    final token = await _tokens.getAccess();
    if (token == null || token.isEmpty) return;

    final base = Env.callWsUrl.replaceAll(RegExp(r'/$'), '');
    final uri = Uri.parse('$base?token=${Uri.encodeQueryComponent(token)}');
    try {
      _channel = WebSocketChannel.connect(uri);
      _attempt = 0;
      _sub = _channel!.stream.listen(
        (raw) {
          try {
            final map = jsonDecode(raw as String) as Map<String, dynamic>;
            for (final h in List.of(_handlers)) {
              h(map);
            }
          } catch (_) {}
        },
        onDone: _scheduleReconnect,
        onError: (_) => _scheduleReconnect(),
      );
      _ping?.cancel();
      _ping = Timer.periodic(const Duration(seconds: 25), (_) {
        send({'type': 'ping'});
      });
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_manualClose) return;
    _ping?.cancel();
    _reconnect?.cancel();
    final delay = Duration(seconds: (1 << _attempt).clamp(1, 15));
    _attempt = (_attempt + 1).clamp(0, 4);
    _reconnect = Timer(delay, connect);
  }

  void send(Map<String, dynamic> msg) {
    try {
      _channel?.sink.add(jsonEncode(msg));
    } catch (_) {}
  }

  Future<void> disconnect({bool reconnect = true}) async {
    if (!reconnect) _manualClose = true;
    _ping?.cancel();
    _reconnect?.cancel();
    await _sub?.cancel();
    _sub = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }
}
