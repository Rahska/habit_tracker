import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Настройки «ключ–значение», которые переживают перезапуск приложения.
abstract interface class SettingsRepository {
  ThemeMode get themeMode;
  Future<void> setThemeMode(ThemeMode mode);
  bool get remindersEnabled;
  Future<void> setRemindersEnabled(bool enabled);
}

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'theme_mode';
  static const _remindersKey = 'reminders_enabled';

  @override
  ThemeMode get themeMode {
    final name = _prefs.getString(_themeKey);
    return ThemeMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => ThemeMode.system,
    );
  }

  @override
  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);

  @override
  bool get remindersEnabled => _prefs.getBool(_remindersKey) ?? false;

  @override
  Future<void> setRemindersEnabled(bool enabled) =>
      _prefs.setBool(_remindersKey, enabled);
}
