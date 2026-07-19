import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccessibilityController extends ChangeNotifier {
  static const _prefix = 'pulse_a11y_v1_';

  bool largeText = false;
  bool boldText = false;
  bool highContrast = false;
  bool reduceMotion = false;
  bool loaded = false;

  double get textScale => largeText ? 1.25 : 1.0;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    largeText = p.getBool('${_prefix}largeText') ?? false;
    boldText = p.getBool('${_prefix}boldText') ?? false;
    highContrast = p.getBool('${_prefix}highContrast') ?? false;
    reduceMotion = p.getBool('${_prefix}reduceMotion') ?? false;
    loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('${_prefix}largeText', largeText);
    await p.setBool('${_prefix}boldText', boldText);
    await p.setBool('${_prefix}highContrast', highContrast);
    await p.setBool('${_prefix}reduceMotion', reduceMotion);
    notifyListeners();
  }

  Future<void> setLargeText(bool v) async {
    largeText = v;
    await _save();
  }

  Future<void> setBoldText(bool v) async {
    boldText = v;
    await _save();
  }

  Future<void> setHighContrast(bool v) async {
    highContrast = v;
    await _save();
  }

  Future<void> setReduceMotion(bool v) async {
    reduceMotion = v;
    await _save();
  }
}
