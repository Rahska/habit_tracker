import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'di/providers.dart';
import 'domain/habit.dart';
import 'domain/today_summary.dart';
import 'features/habits/habits_notifiers.dart';
import 'features/settings/settings_notifiers.dart';

class HabitApp extends ConsumerWidget {
  const HabitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    // «Всегда на виду»: при любом изменении привычек или настройки
    // обновляем виджет на главном экране и уведомление на экране блокировки.
    ref.listen(habitsListProvider, (_, next) {
      if (next.hasValue) _publish(ref, next.requireValue);
    });
    ref.listen(lockScreenListProvider, (_, _) {
      final habits = ref.read(habitsListProvider);
      if (habits.hasValue) _publish(ref, habits.requireValue);
    });

    return MaterialApp.router(
      title: 'Трекер привычек',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }

  void _publish(WidgetRef ref, List<Habit> habits) {
    unawaited(
      ref.read(todayPublisherProvider).publish(
            TodaySummary.of(habits, DateTime.now()),
            showOnLockScreen: ref.read(lockScreenListProvider),
          ),
    );
  }
}
