import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../../domain/flower.dart';

/// Выбранная тема (сохраняется в shared_preferences).
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(settingsRepositoryProvider).themeMode;

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await ref.read(settingsRepositoryProvider).setThemeMode(mode);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Включены ли фоновые напоминания (WorkManager).
class RemindersNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).remindersEnabled;

  /// Возвращает false, если пользователь не дал разрешение на уведомления.
  Future<bool> setEnabled(bool enabled) async {
    final scheduler = ref.read(backgroundSchedulerProvider);
    if (enabled) {
      final granted =
          await ref.read(notificationServiceProvider).requestPermission();
      if (!granted) return false;
      await scheduler.schedulePeriodic();
    } else {
      await scheduler.cancelPeriodic();
    }
    await ref.read(settingsRepositoryProvider).setRemindersEnabled(enabled);
    state = enabled;
    return true;
  }

  /// Запустить фоновую проверку прямо сейчас (для демонстрации).
  Future<bool> runNow() async {
    final granted =
        await ref.read(notificationServiceProvider).requestPermission();
    if (!granted) return false;
    await ref.read(backgroundSchedulerProvider).runOnce();
    return true;
  }
}

final remindersProvider = NotifierProvider<RemindersNotifier, bool>(
  RemindersNotifier.new,
);

/// Показывать ли список привычек на экране блокировки
/// (постоянное уведомление). Хранится в shared_preferences.
class LockScreenListNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).lockScreenListEnabled;

  /// Возвращает false, если пользователь не дал разрешение на уведомления.
  Future<bool> setEnabled(bool enabled) async {
    if (enabled) {
      final granted =
          await ref.read(notificationServiceProvider).requestPermission();
      if (!granted) return false;
    }
    await ref.read(settingsRepositoryProvider).setLockScreenListEnabled(enabled);
    state = enabled;
    return true;
  }
}

final lockScreenListProvider = NotifierProvider<LockScreenListNotifier, bool>(
  LockScreenListNotifier.new,
);

/// Выбранный «цветок дня» (сохраняется в shared_preferences).
class FlowerNotifier extends Notifier<FlowerKind> {
  @override
  FlowerKind build() =>
      FlowerKind.byName(ref.watch(settingsRepositoryProvider).flowerName);

  Future<void> choose(FlowerKind kind) async {
    state = kind;
    await ref.read(settingsRepositoryProvider).setFlowerName(kind.name);
  }
}

final flowerProvider = NotifierProvider<FlowerNotifier, FlowerKind>(
  FlowerNotifier.new,
);
