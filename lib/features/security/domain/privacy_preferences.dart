/// User-controlled privacy flags (server-synced where API supports it).
class PrivacyPreferences {
  PrivacyPreferences({
    this.readReceiptsEnabled = true,
    this.lastSeenVisible = true,
    this.typingIndicatorsEnabled = true,
    this.onlineStatusVisible = true,
    this.profilePhotoVisible = true,
    this.aboutVisible = true,
    this.disappearingMessagesDefault = false,
  });

  bool readReceiptsEnabled;
  bool lastSeenVisible;
  bool typingIndicatorsEnabled;
  bool onlineStatusVisible;
  bool profilePhotoVisible;
  bool aboutVisible;
  bool disappearingMessagesDefault;

  PrivacyPreferences copyWith({
    bool? readReceiptsEnabled,
    bool? lastSeenVisible,
    bool? typingIndicatorsEnabled,
    bool? onlineStatusVisible,
    bool? profilePhotoVisible,
    bool? aboutVisible,
    bool? disappearingMessagesDefault,
  }) =>
      PrivacyPreferences(
        readReceiptsEnabled: readReceiptsEnabled ?? this.readReceiptsEnabled,
        lastSeenVisible: lastSeenVisible ?? this.lastSeenVisible,
        typingIndicatorsEnabled: typingIndicatorsEnabled ?? this.typingIndicatorsEnabled,
        onlineStatusVisible: onlineStatusVisible ?? this.onlineStatusVisible,
        profilePhotoVisible: profilePhotoVisible ?? this.profilePhotoVisible,
        aboutVisible: aboutVisible ?? this.aboutVisible,
        disappearingMessagesDefault: disappearingMessagesDefault ?? this.disappearingMessagesDefault,
      );

  Map<String, dynamic> toJson() => {
        'readReceiptsEnabled': readReceiptsEnabled,
        'lastSeenVisible': lastSeenVisible,
        'typingIndicatorsEnabled': typingIndicatorsEnabled,
        'onlineStatusVisible': onlineStatusVisible,
        'profilePhotoVisible': profilePhotoVisible,
        'aboutVisible': aboutVisible,
        'disappearingMessagesDefault': disappearingMessagesDefault,
      };

  factory PrivacyPreferences.fromJson(Map<String, dynamic>? j) {
    if (j == null) return PrivacyPreferences();
    return PrivacyPreferences(
      readReceiptsEnabled: j['readReceiptsEnabled'] as bool? ?? true,
      lastSeenVisible: j['lastSeenVisible'] as bool? ?? true,
      typingIndicatorsEnabled: j['typingIndicatorsEnabled'] as bool? ?? true,
      onlineStatusVisible: j['onlineStatusVisible'] as bool? ?? true,
      profilePhotoVisible: j['profilePhotoVisible'] as bool? ?? true,
      aboutVisible: j['aboutVisible'] as bool? ?? true,
      disappearingMessagesDefault: j['disappearingMessagesDefault'] as bool? ?? false,
    );
  }
}
