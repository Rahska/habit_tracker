import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/di/providers.dart';
import 'package:habit_tracker/features/settings/settings_notifiers.dart';

import '../helpers/fakes.dart';

void main() {
  test('ThemeModeNotifier читает и сохраняет выбранную тему', () async {
    final settings = FakeSettingsRepository()..themeMode = ThemeMode.light;
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.light);

    await container.read(themeModeProvider.notifier).setMode(ThemeMode.dark);

    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(settings.themeMode, ThemeMode.dark);
  });

  test('LockScreenListNotifier: выключение сохраняется в настройках', () async {
    final settings = FakeSettingsRepository();
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);

    expect(container.read(lockScreenListProvider), isTrue);

    final ok =
        await container.read(lockScreenListProvider.notifier).setEnabled(false);

    expect(ok, isTrue);
    expect(container.read(lockScreenListProvider), isFalse);
    expect(settings.lockScreenListEnabled, isFalse);
  });
}
