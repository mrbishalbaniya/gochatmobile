import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'call_lifecycle.dart';

/// Monitors network for mid-call reconnect UX.
class CallNetworkMonitor {
  CallNetworkMonitor();

  StreamSubscription<List<ConnectivityResult>>? _sub;
  final _controller = StreamController<CallNetworkQuality>.broadcast();
  CallNetworkQuality quality = CallNetworkQuality.unknown;
  String connectionType = 'unknown';

  Stream<CallNetworkQuality> get onQuality => _controller.stream;

  void start() {
    _sub?.cancel();
    _sub = Connectivity().onConnectivityChanged.listen(_updateFrom);
    Connectivity().checkConnectivity().then(_updateFrom);
  }

  void _updateFrom(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.none) || results.isEmpty) {
      connectionType = 'none';
      quality = CallNetworkQuality.poor;
    } else if (results.contains(ConnectivityResult.wifi)) {
      connectionType = 'wifi';
      quality = CallNetworkQuality.excellent;
    } else if (results.contains(ConnectivityResult.mobile)) {
      connectionType = 'cellular';
      quality = CallNetworkQuality.good;
    } else if (results.contains(ConnectivityResult.ethernet)) {
      connectionType = 'ethernet';
      quality = CallNetworkQuality.excellent;
    } else {
      connectionType = 'other';
      quality = CallNetworkQuality.fair;
    }
    if (!_controller.isClosed) _controller.add(quality);
  }

  void applyStats({required int latencyMs, required double packetLoss}) {
    quality = CallQualitySnapshot.classify(latencyMs: latencyMs, packetLoss: packetLoss);
    if (!_controller.isClosed) _controller.add(quality);
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  void dispose() {
    stop();
    _controller.close();
  }
}
