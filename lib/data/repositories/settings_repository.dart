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

  /// Время напоминания для каждой привычки: id привычки → минуты от
  /// полуночи (21:00 → 1260). Привычек без напоминания в карте нет.
  Map<int, int> get habitReminders;
  Future<void> setHabitReminder(int habitId, int? minutes);

  /// Выбранный «цветок дня» (имя из FlowerKind).
  String? get flowerName;
  Future<void> setFlowerName(String name);
}

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'theme_mode';
  static const _remindersKey = 'reminders_enabled';
  static const _lockScreenKey = 'lock_screen_list';
  static const _reminderPrefix = 'habit_reminder_';
  static const _flowerKey = 'flower_kind';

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

  @override
  Map<int, int> get habitReminders => {
        for (final key in _prefs.getKeys())
          if (key.startsWith(_reminderPrefix) && _prefs.getInt(key) != null)
            int.parse(key.substring(_reminderPrefix.length)):
                _prefs.getInt(key)!,
      };

  @override
  Future<void> setHabitReminder(int habitId, int? minutes) async {
    final key = '$_reminderPrefix$habitId';
    if (minutes == null) {
      await _prefs.remove(key);
    } else {
      await _prefs.setInt(key, minutes);
    }
  }

  @override
  String? get flowerName => _prefs.getString(_flowerKey);

  @override
  Future<void> setFlowerName(String name) => _prefs.setString(_flowerKey, name);
}
