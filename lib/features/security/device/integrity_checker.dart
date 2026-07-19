import 'dart:io';

import 'package:flutter/foundation.dart';

enum IntegrityStatus {
  ok,
  debugger,
  emulator,
  rootedOrJailbroken,
  unknown,
}

/// Lightweight integrity signals — expand with Play Integrity / DeviceCheck later.
class IntegrityChecker {
  const IntegrityChecker();

  Future<IntegrityReport> check() async {
    final flags = <IntegrityStatus>[];

    if (kDebugMode) {
      flags.add(IntegrityStatus.debugger);
    }

    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      // Heuristic only — not a substitute for Play Integrity / DeviceCheck.
      final model = Platform.localHostname.toLowerCase();
      if (model.contains('emulator') || model.contains('sdk_gphone') || model.contains('generic')) {
        flags.add(IntegrityStatus.emulator);
      }
    }

    if (flags.isEmpty) {
      return const IntegrityReport(status: IntegrityStatus.ok, signals: []);
    }
    return IntegrityReport(
      status: flags.contains(IntegrityStatus.emulator)
          ? IntegrityStatus.emulator
          : flags.first,
      signals: flags,
    );
  }
}

class IntegrityReport {
  const IntegrityReport({required this.status, required this.signals});

  final IntegrityStatus status;
  final List<IntegrityStatus> signals;

  bool get isCompromised =>
      signals.contains(IntegrityStatus.rootedOrJailbroken);

  bool get isElevatedRisk =>
      isCompromised || signals.contains(IntegrityStatus.emulator);
}
