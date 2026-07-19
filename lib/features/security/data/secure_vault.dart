import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Hardened secure storage shared by tokens, vault, and security prefs.
class SecureVault {
  SecureVault({FlutterSecureStorage? storage}) : _storage = storage ?? defaultStorage;

  final FlutterSecureStorage _storage;

  static const FlutterSecureStorage defaultStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  Future<String?> read(String key) => _storage.read(key: key);

  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  Future<void> delete(String key) => _storage.delete(key: key);

  Future<void> deleteAll(Iterable<String> keys) async {
    for (final k in keys) {
      await _storage.delete(key: k);
    }
  }

  /// Best-effort wipe of known Pulse secure keys (does not wipe unrelated apps).
  Future<void> wipePulseKeys() async {
    const keys = [
      'pulse_access',
      'pulse_refresh',
      'pulse_device_token_v1',
      'pulse_offline_sync_v1',
      'pulse_pending_notif_reply',
      'pulse_vault_master_v1',
      'pulse_app_lock_pin_hash',
      'pulse_app_lock_enabled',
      'pulse_privacy_v1',
      'pulse_security_audit_v1',
      'pulse_identity_key_v1',
      'pulse_signed_prekey_v1',
    ];
    await deleteAll(keys);
    if (kDebugMode) {
      debugPrint('SecureVault: wiped Pulse secure keys');
    }
  }
}
