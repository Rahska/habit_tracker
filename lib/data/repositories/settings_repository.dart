import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Настройки «ключ–значение», которые переживают перезапуск приложения.
abstract interface class SettingsRepository {
  ThemeMode get themeMode;
  Future<void> setThemeMode(ThemeMode mode);
  bool get remindersEnabled;
  Future<void> setRemindersEnabled(bool enabled);
  bool get lockScreenListEnabled;
  Future<void> setLockScreenListEnabled(bool enabled);
}

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'theme_mode';
  static const _remindersKey = 'reminders_enabled';
  static const _lockScreenKey = 'lock_screen_list';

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

  /// По умолчанию включено: список привычек сразу на виду.
  @override
  bool get lockScreenListEnabled => _prefs.getBool(_lockScreenKey) ?? true;

  @override
  Future<void> setLockScreenListEnabled(bool enabled) =>
      _prefs.setBool(_lockScreenKey, enabled);
}
