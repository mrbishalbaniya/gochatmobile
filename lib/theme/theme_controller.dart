import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide theme mode + appearance extras (AMOLED, accent).
class ThemeController extends ChangeNotifier {
  static const _keyMode = 'pulse_theme_mode_v1';
  static const _keyAmoled = 'pulse_theme_amoled_v1';
  static const _keyAccent = 'pulse_theme_accent_v1';

  ThemeMode _mode = ThemeMode.system;
  bool amoled = false;
  int accentIndex = 0;
  bool loaded = false;

  ThemeMode get mode => _mode;

  static const accentChoices = <Color>[
    Color(0xFFE84A7A),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFFEF4444),
  ];

  Color get accent => accentChoices[accentIndex.clamp(0, accentChoices.length - 1)];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_keyMode);
    _mode = switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    amoled = p.getBool(_keyAmoled) ?? false;
    accentIndex = p.getInt(_keyAccent) ?? 0;
    loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _keyMode,
      switch (_mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );
    await p.setBool(_keyAmoled, amoled);
    await p.setInt(_keyAccent, accentIndex);
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    await _persist();
    notifyListeners();
  }

  Future<void> setAmoled(bool v) async {
    amoled = v;
    await _persist();
    notifyListeners();
  }

  Future<void> setAccentIndex(int i) async {
    accentIndex = i.clamp(0, accentChoices.length - 1);
    await _persist();
    notifyListeners();
  }

  void toggleLightDark() {
    setMode(_mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light);
  }
}
