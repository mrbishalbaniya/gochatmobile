import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/secure_vault.dart';

enum SecurityEventType {
  login,
  logout,
  lock,
  unlock,
  unlockFailed,
  tokenRefresh,
  privacyChanged,
  integrityWarning,
  wipe,
  suspicious,
}

class SecurityEvent {
  SecurityEvent({
    required this.type,
    required this.at,
    this.detail = '',
  });

  final SecurityEventType type;
  final DateTime at;
  final String detail;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'at': at.toUtc().toIso8601String(),
        'detail': detail,
      };

  factory SecurityEvent.fromJson(Map<String, dynamic> j) => SecurityEvent(
        type: SecurityEventType.values.firstWhere(
          (e) => e.name == j['type'],
          orElse: () => SecurityEventType.suspicious,
        ),
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now().toUtc(),
        detail: j['detail'] as String? ?? '',
      );
}

/// Ring buffer of security events in secure storage (no message contents).
class SecurityAuditLog {
  SecurityAuditLog(this._vault);

  final SecureVault _vault;
  static const _key = 'pulse_security_audit_v1';
  static const _max = 100;

  Future<List<SecurityEvent>> load() async {
    final raw = await _vault.read(_key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => SecurityEvent.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> record(SecurityEventType type, {String detail = ''}) async {
    final all = await load();
    all.add(SecurityEvent(type: type, at: DateTime.now().toUtc(), detail: detail));
    while (all.length > _max) {
      all.removeAt(0);
    }
    await _vault.write(_key, jsonEncode(all.map((e) => e.toJson()).toList()));
    if (kDebugMode) {
      debugPrint('SecurityAudit: ${type.name} $detail');
    }
  }
}
