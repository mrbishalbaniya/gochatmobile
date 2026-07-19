import 'package:flutter/foundation.dart';

/// Canonical call lifecycle phases — maps to UI + provider state machine.
enum CallPhase {
  idle,
  outgoing,
  incoming,
  connecting,
  active,
  reconnecting,
  onHold,
  ended,
}

enum CallEndReason {
  none,
  completed,
  cancelled,
  declined,
  missed,
  busy,
  unavailable,
  failed,
  timeout,
  network,
}

enum CallNetworkQuality { excellent, good, fair, poor, unknown }

@immutable
class CallQualitySnapshot {
  const CallQualitySnapshot({
    this.latencyMs = 0,
    this.jitterMs = 0,
    this.packetLoss = 0,
    this.bandwidthKbps = 0,
    this.connectionType = 'unknown',
    this.signalStrength = 0,
    this.quality = CallNetworkQuality.unknown,
  });

  final int latencyMs;
  final int jitterMs;
  final double packetLoss;
  final int bandwidthKbps;
  final String connectionType;
  final int signalStrength;
  final CallNetworkQuality quality;

  Map<String, dynamic> toReportJson() => {
        'latencyMs': latencyMs,
        'jitterMs': jitterMs,
        'packetLoss': packetLoss,
        'bandwidthKbps': bandwidthKbps,
        'connectionType': connectionType,
        'signalStrength': signalStrength,
      };

  static CallNetworkQuality classify({
    required int latencyMs,
    required double packetLoss,
  }) {
    if (packetLoss > 0.12 || latencyMs > 800) return CallNetworkQuality.poor;
    if (packetLoss > 0.05 || latencyMs > 400) return CallNetworkQuality.fair;
    if (packetLoss > 0.02 || latencyMs > 200) return CallNetworkQuality.good;
    if (latencyMs > 0) return CallNetworkQuality.excellent;
    return CallNetworkQuality.unknown;
  }
}

extension CallPhaseX on CallPhase {
  bool get isLive =>
      this == CallPhase.outgoing ||
      this == CallPhase.incoming ||
      this == CallPhase.connecting ||
      this == CallPhase.active ||
      this == CallPhase.reconnecting ||
      this == CallPhase.onHold;

  String get statusLabel {
    switch (this) {
      case CallPhase.idle:
        return '';
      case CallPhase.outgoing:
        return 'Calling…';
      case CallPhase.incoming:
        return 'Incoming call';
      case CallPhase.connecting:
        return 'Connecting…';
      case CallPhase.active:
        return 'Connected';
      case CallPhase.reconnecting:
        return 'Reconnecting…';
      case CallPhase.onHold:
        return 'On hold';
      case CallPhase.ended:
        return 'Call ended';
    }
  }
}

extension CallEndReasonX on CallEndReason {
  String get label {
    switch (this) {
      case CallEndReason.none:
        return '';
      case CallEndReason.completed:
        return 'Call ended';
      case CallEndReason.cancelled:
        return 'Call cancelled';
      case CallEndReason.declined:
        return 'Call declined';
      case CallEndReason.missed:
        return 'Missed call';
      case CallEndReason.busy:
        return 'Busy';
      case CallEndReason.unavailable:
        return 'Unavailable';
      case CallEndReason.failed:
        return 'Call failed';
      case CallEndReason.timeout:
        return 'No answer';
      case CallEndReason.network:
        return 'Connection lost';
    }
  }
}
