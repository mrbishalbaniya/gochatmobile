import '../../../models/models.dart';
import '../../../services/api_client.dart';

class SettingsRepository {
  SettingsRepository(this._api);

  final ApiClient _api;

  Future<User> updateProfile({
    String? displayName,
    String? bio,
    String? avatarUrl,
  }) =>
      _api.updateProfile(
        displayName: displayName,
        bio: bio,
        avatarUrl: avatarUrl,
      );

  Future<Map<String, dynamic>> getChatSettings() => _api.getChatSettings();

  Future<void> updateChatSettings({
    bool? notificationEnabled,
    bool? soundEnabled,
    bool? readReceiptsEnabled,
    bool? lastSeenVisible,
  }) =>
      _api.updateChatSettings(
        notificationEnabled: notificationEnabled,
        soundEnabled: soundEnabled,
        readReceiptsEnabled: readReceiptsEnabled,
        lastSeenVisible: lastSeenVisible,
      );
}
