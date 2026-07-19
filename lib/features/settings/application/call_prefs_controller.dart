import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CallPrefsController extends ChangeNotifier {
  static const _prefix = 'pulse_call_prefs_v1_';

  String defaultCallType = 'audio';
  bool preferSpeaker = false;
  bool preferFrontCamera = true;
  bool noiseSuppression = true;
  bool echoCancellation = true;
  bool callVibration = true;
  String videoQuality = 'auto';
  String audioQuality = 'auto';
  bool loaded = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    defaultCallType = p.getString('${_prefix}defaultType') ?? 'audio';
    preferSpeaker = p.getBool('${_prefix}speaker') ?? false;
    preferFrontCamera = p.getBool('${_prefix}frontCam') ?? true;
    noiseSuppression = p.getBool('${_prefix}noise') ?? true;
    echoCancellation = p.getBool('${_prefix}echo') ?? true;
    callVibration = p.getBool('${_prefix}vibrate') ?? true;
    videoQuality = p.getString('${_prefix}videoQ') ?? 'auto';
    audioQuality = p.getString('${_prefix}audioQ') ?? 'auto';
    loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('${_prefix}defaultType', defaultCallType);
    await p.setBool('${_prefix}speaker', preferSpeaker);
    await p.setBool('${_prefix}frontCam', preferFrontCamera);
    await p.setBool('${_prefix}noise', noiseSuppression);
    await p.setBool('${_prefix}echo', echoCancellation);
    await p.setBool('${_prefix}vibrate', callVibration);
    await p.setString('${_prefix}videoQ', videoQuality);
    await p.setString('${_prefix}audioQ', audioQuality);
    notifyListeners();
  }

  Future<void> setDefaultCallType(String v) async {
    defaultCallType = v;
    await _save();
  }

  Future<void> setPreferSpeaker(bool v) async {
    preferSpeaker = v;
    await _save();
  }

  Future<void> setNoiseSuppression(bool v) async {
    noiseSuppression = v;
    await _save();
  }

  Future<void> setEchoCancellation(bool v) async {
    echoCancellation = v;
    await _save();
  }

  Future<void> setCallVibration(bool v) async {
    callVibration = v;
    await _save();
  }

  Future<void> setVideoQuality(String v) async {
    videoQuality = v;
    await _save();
  }
}
