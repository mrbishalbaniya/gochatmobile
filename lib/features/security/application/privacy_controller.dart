import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../services/api_client.dart';
import '../data/secure_vault.dart';
import '../domain/privacy_preferences.dart';
import '../domain/security_event.dart';

/// Loads/saves privacy prefs locally and syncs supported fields to `/settings`.
class PrivacyController extends ChangeNotifier {
  PrivacyController({
    required ApiClient api,
    required SecureVault vault,
    SecurityAuditLog? audit,
  })  : _api = api,
        _vault = vault,
        _audit = audit;

  final ApiClient _api;
  final SecureVault _vault;
  final SecurityAuditLog? _audit;
  static const _key = 'pulse_privacy_v1';

  PrivacyPreferences prefs = PrivacyPreferences();
  bool loaded = false;

  Future<void> load() async {
    final raw = await _vault.read(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        prefs = PrivacyPreferences.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    try {
      final remote = await _api.getChatSettings();
      prefs = prefs.copyWith(
        readReceiptsEnabled: remote['readReceiptsEnabled'] as bool? ?? prefs.readReceiptsEnabled,
        lastSeenVisible: remote['lastSeenVisible'] as bool? ?? prefs.lastSeenVisible,
      );
      await _persistLocal();
    } catch (_) {}
    loaded = true;
    notifyListeners();
  }

  Future<void> _persistLocal() async {
    await _vault.write(_key, jsonEncode(prefs.toJson()));
  }

  Future<void> setReadReceipts(bool v) async {
    prefs = prefs.copyWith(readReceiptsEnabled: v);
    notifyListeners();
    await _persistLocal();
    try {
      await _api.updateChatSettings(readReceiptsEnabled: v);
    } catch (_) {}
    await _audit?.record(SecurityEventType.privacyChanged, detail: 'readReceipts=$v');
  }

  Future<void> setLastSeenVisible(bool v) async {
    prefs = prefs.copyWith(lastSeenVisible: v);
    notifyListeners();
    await _persistLocal();
    try {
      await _api.updateChatSettings(lastSeenVisible: v);
    } catch (_) {}
    await _audit?.record(SecurityEventType.privacyChanged, detail: 'lastSeen=$v');
  }

  Future<void> setTypingIndicators(bool v) async {
    prefs = prefs.copyWith(typingIndicatorsEnabled: v);
    notifyListeners();
    await _persistLocal();
    await _audit?.record(SecurityEventType.privacyChanged, detail: 'typing=$v');
  }

  Future<void> setOnlineStatusVisible(bool v) async {
    prefs = prefs.copyWith(onlineStatusVisible: v);
    notifyListeners();
    await _persistLocal();
  }

  Future<void> setProfilePhotoVisible(bool v) async {
    prefs = prefs.copyWith(profilePhotoVisible: v);
    notifyListeners();
    await _persistLocal();
  }

  Future<void> setAboutVisible(bool v) async {
    prefs = prefs.copyWith(aboutVisible: v);
    notifyListeners();
    await _persistLocal();
  }

  Future<void> setDisappearingDefault(bool v) async {
    prefs = prefs.copyWith(disappearingMessagesDefault: v);
    notifyListeners();
    await _persistLocal();
  }

  bool get sendReadReceipts => prefs.readReceiptsEnabled;
  bool get sendTyping => prefs.typingIndicatorsEnabled;
  bool get hideLastSeen => !prefs.lastSeenVisible;
}
