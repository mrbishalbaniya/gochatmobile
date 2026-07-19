import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageController extends ChangeNotifier {
  static const _key = 'pulse_locale_v1';

  Locale? locale; // null = system
  bool loaded = false;

  String get label {
    if (locale == null) return 'System default';
    switch (locale!.languageCode) {
      case 'es':
        return 'Español';
      case 'fr':
        return 'Français';
      case 'de':
        return 'Deutsch';
      case 'hi':
        return 'हिन्दी';
      case 'ar':
        return 'العربية';
      case 'ne':
        return 'नेपाली';
      default:
        return 'English';
    }
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final code = p.getString(_key);
    if (code == null || code == 'system') {
      locale = null;
    } else {
      locale = Locale(code);
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> setLocale(Locale? value) async {
    locale = value;
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, value?.languageCode ?? 'system');
    notifyListeners();
  }
}
