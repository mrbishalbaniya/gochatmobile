import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local notification preferences — synced to backend settings when possible.
class NotificationSettings extends ChangeNotifier {
  NotificationSettings();

  static const _key = 'pulse_notif_settings_v1';

  bool enabled = true;
  bool sound = true;
  bool vibration = true;
  bool showPreview = true;
  bool messageNotifs = true;
  bool groupNotifs = true;
  bool callNotifs = true;
  bool reactionNotifs = true;
  bool mentionNotifs = true;
  bool badgeEnabled = true;
  bool popupEnabled = true;
  final Set<String> mutedConversationIds = {};

  bool loaded = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        enabled = j['enabled'] as bool? ?? true;
        sound = j['sound'] as bool? ?? true;
        vibration = j['vibration'] as bool? ?? true;
        showPreview = j['showPreview'] as bool? ?? true;
        messageNotifs = j['messageNotifs'] as bool? ?? true;
        groupNotifs = j['groupNotifs'] as bool? ?? true;
        callNotifs = j['callNotifs'] as bool? ?? true;
        reactionNotifs = j['reactionNotifs'] as bool? ?? true;
        mentionNotifs = j['mentionNotifs'] as bool? ?? true;
        badgeEnabled = j['badgeEnabled'] as bool? ?? true;
        popupEnabled = j['popupEnabled'] as bool? ?? true;
        mutedConversationIds
          ..clear()
          ..addAll(((j['muted'] as List?) ?? const []).map((e) => '$e'));
      } catch (_) {}
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'enabled': enabled,
        'sound': sound,
        'vibration': vibration,
        'showPreview': showPreview,
        'messageNotifs': messageNotifs,
        'groupNotifs': groupNotifs,
        'callNotifs': callNotifs,
        'reactionNotifs': reactionNotifs,
        'mentionNotifs': mentionNotifs,
        'badgeEnabled': badgeEnabled,
        'popupEnabled': popupEnabled,
        'muted': mutedConversationIds.toList(),
      }),
    );
    notifyListeners();
  }

  Future<void> setEnabled(bool v) async {
    enabled = v;
    await save();
  }

  Future<void> setShowPreview(bool v) async {
    showPreview = v;
    await save();
  }

  Future<void> setSound(bool v) async {
    sound = v;
    await save();
  }

  Future<void> setVibration(bool v) async {
    vibration = v;
    await save();
  }

  Future<void> setCallNotifs(bool v) async {
    callNotifs = v;
    await save();
  }

  Future<void> setMessageNotifs(bool v) async {
    messageNotifs = v;
    await save();
  }

  Future<void> setGroupNotifs(bool v) async {
    groupNotifs = v;
    await save();
  }

  Future<void> setBadgeEnabled(bool v) async {
    badgeEnabled = v;
    await save();
  }

  Future<void> muteConversation(String id, bool mute) async {
    if (mute) {
      mutedConversationIds.add(id);
    } else {
      mutedConversationIds.remove(id);
    }
    await save();
  }

  bool isConversationMuted(String id) => mutedConversationIds.contains(id);

  bool shouldNotifyMessage({required String conversationId, required bool isGroup}) {
    if (!enabled || !messageNotifs) return false;
    if (isGroup && !groupNotifs) return false;
    if (isConversationMuted(conversationId)) return false;
    return true;
  }

  bool shouldNotifyCall() => enabled && callNotifs;

  bool shouldNotifyReaction() => enabled && reactionNotifs;
}
