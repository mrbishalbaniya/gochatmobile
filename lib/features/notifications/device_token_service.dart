import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

import '../../services/api_client.dart';
import '../security/data/secure_vault.dart';

/// Registers a stable device token with POST /devices (FCM-ready).
///
/// Until Firebase is configured, uses a persistent local device id so the
/// backend device table is populated and token-refresh architecture is live.
class DeviceTokenService {
  DeviceTokenService(this.api, {FlutterSecureStorage? storage})
      : _storage = storage ?? SecureVault.defaultStorage;

  final ApiClient api;
  final FlutterSecureStorage _storage;
  static const _key = 'pulse_device_token_v1';
  final _uuid = const Uuid();

  Future<String> getOrCreateToken() async {
    final existing = await _storage.read(key: _key);
    if (existing != null && existing.isNotEmpty) return existing;
    final token = 'pulse-local-${_uuid.v4()}';
    await _storage.write(key: _key, value: token);
    return token;
  }

  /// Swap in a real FCM/APNs token when Firebase is added.
  Future<void> setPushToken(String token) async {
    await _storage.write(key: _key, value: token);
    await register();
  }

  Future<void> register() async {
    if (kIsWeb) return;
    try {
      final token = await getOrCreateToken();
      final platform = Platform.isIOS ? 'ios' : 'android';
      await api.registerDevice(token: token, platform: platform);
    } catch (_) {
      // Network / auth may be unavailable at cold start — retry on next login.
    }
  }
}

/// Opaque interface for a future Firebase Messaging adapter.
abstract class PushTokenProvider {
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
}

/// Placeholder until `firebase_messaging` + google-services.json are added.
class NoopPushTokenProvider implements PushTokenProvider {
  @override
  Future<String?> getToken() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}
