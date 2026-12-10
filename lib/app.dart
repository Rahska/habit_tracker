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

class HabitApp extends ConsumerStatefulWidget {
  const HabitApp({super.key});

  @override
  ConsumerState<HabitApp> createState() => _HabitAppState();
}

class _HabitAppState extends ConsumerState<HabitApp> {
  late final AppLifecycleListener _lifecycleListener;
  bool _remindersSynced = false;

  @override
  void initState() {
    super.initState();
    // При запуске и при каждом возвращении в приложение забираем
    // отметки, которые сделали прямо в виджете на главном экране.
    _lifecycleListener = AppLifecycleListener(onResume: _syncWidgetMarks);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncWidgetMarks());
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  Future<void> _syncWidgetMarks() async {
    final marks = await ref.read(todayPublisherProvider).takeWidgetMarks();
    if (marks.isEmpty || !mounted) return;
    final habits = await ref.read(habitsListProvider.future);
    for (final id in habitsToToggle(habits, marks, DateTime.now())) {
      await ref.read(habitsListProvider.notifier).toggleToday(id);
    }
  }

  /// «Всегда на виду»: виджет на главном экране и список на экране блокировки.
  void _publish(List<Habit> habits) {
    unawaited(
      ref.read(todayPublisherProvider).publish(
            TodaySummary.of(habits, DateTime.now()),
            showOnLockScreen: ref.read(lockScreenListProvider),
          ),
    );
    // Один раз после запуска переставляем напоминания по времени.
    if (!_remindersSynced) {
      _remindersSynced = true;
      unawaited(
        ref
            .read(habitRemindersProvider.notifier)
            .resync(habits)
            .catchError((Object e) => debugPrint('HabitTracker: resync failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    // При любом изменении привычек или настройки обновляем то, что на виду.
    ref.listen(habitsListProvider, (_, next) {
      if (next.hasValue) _publish(next.requireValue);
    });
    ref.listen(lockScreenListProvider, (_, _) {
      final habits = ref.read(habitsListProvider);
      if (habits.hasValue) _publish(habits.requireValue);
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
}
