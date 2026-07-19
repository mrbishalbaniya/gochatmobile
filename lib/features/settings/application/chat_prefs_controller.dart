import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Chat personalization preferences (local until dedicated API fields exist).
class ChatPrefsController extends ChangeNotifier {
  static const _prefix = 'pulse_chat_prefs_v1_';

  double fontScale = 1.0;
  bool enterToSend = true;
  bool swipeToReply = true;
  bool autoDownloadWifi = true;
  bool autoDownloadMobile = false;
  int bubbleRadius = 18;
  String dateFormat = 'relative';
  String timeFormat = '12h';
  String wallpaperId = 'default';
  bool wallpaperBlur = false;
  int emojiSkinTone = 0;
  bool loaded = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    fontScale = p.getDouble('${_prefix}fontScale') ?? 1.0;
    enterToSend = p.getBool('${_prefix}enterToSend') ?? true;
    swipeToReply = p.getBool('${_prefix}swipeToReply') ?? true;
    autoDownloadWifi = p.getBool('${_prefix}autoDlWifi') ?? true;
    autoDownloadMobile = p.getBool('${_prefix}autoDlMobile') ?? false;
    bubbleRadius = p.getInt('${_prefix}bubbleRadius') ?? 18;
    dateFormat = p.getString('${_prefix}dateFormat') ?? 'relative';
    timeFormat = p.getString('${_prefix}timeFormat') ?? '12h';
    wallpaperId = p.getString('${_prefix}wallpaper') ?? 'default';
    wallpaperBlur = p.getBool('${_prefix}wallpaperBlur') ?? false;
    emojiSkinTone = p.getInt('${_prefix}emojiSkin') ?? 0;
    loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('${_prefix}fontScale', fontScale);
    await p.setBool('${_prefix}enterToSend', enterToSend);
    await p.setBool('${_prefix}swipeToReply', swipeToReply);
    await p.setBool('${_prefix}autoDlWifi', autoDownloadWifi);
    await p.setBool('${_prefix}autoDlMobile', autoDownloadMobile);
    await p.setInt('${_prefix}bubbleRadius', bubbleRadius);
    await p.setString('${_prefix}dateFormat', dateFormat);
    await p.setString('${_prefix}timeFormat', timeFormat);
    await p.setString('${_prefix}wallpaper', wallpaperId);
    await p.setBool('${_prefix}wallpaperBlur', wallpaperBlur);
    await p.setInt('${_prefix}emojiSkin', emojiSkinTone);
    notifyListeners();
  }

  Future<void> setFontScale(double v) async {
    fontScale = v.clamp(0.85, 1.4);
    await _save();
  }

  Future<void> setEnterToSend(bool v) async {
    enterToSend = v;
    await _save();
  }

  Future<void> setSwipeToReply(bool v) async {
    swipeToReply = v;
    await _save();
  }

  Future<void> setAutoDownloadWifi(bool v) async {
    autoDownloadWifi = v;
    await _save();
  }

  Future<void> setAutoDownloadMobile(bool v) async {
    autoDownloadMobile = v;
    await _save();
  }

  Future<void> setBubbleRadius(int v) async {
    bubbleRadius = v.clamp(8, 28);
    await _save();
  }

  Future<void> setWallpaper(String id, {bool? blur}) async {
    wallpaperId = id;
    if (blur != null) wallpaperBlur = blur;
    await _save();
  }

  Future<void> setTimeFormat(String v) async {
    timeFormat = v;
    await _save();
  }
}
