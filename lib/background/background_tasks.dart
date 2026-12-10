import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../data/local/app_database.dart';
import '../data/remote/quotes_api.dart';
import '../data/repositories/habit_repository.dart';
import '../data/repositories/quotes_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/today_summary.dart';
import 'notification_service.dart';

const habitCheckTask = 'habit_check';
const periodicUniqueName = 'habit-periodic-check';

/// Точка входа фоновой задачи. Запускается WorkManager в отдельном
/// изоляте, даже когда приложение закрыто.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();

    final db = AppDatabase();
    try {
      // 1. Обновляем кэш цитат в базе (offline-first синхронизация).
      final quotes = QuotesRepositoryImpl(
        QuotesApi(createDio()),
        DriftQuotesLocalSource(db),
      );
      try {
        await quotes.refresh();
      } catch (_) {
        // Нет сети — не страшно, напоминание всё равно покажем.
      }

      // 2. Напоминаем о невыполненных привычках.
      final habitRepository = DriftHabitRepository(db);
      final notifications = NotificationService.instance;
      final pending = await habitRepository.countPendingToday();
      if (pending > 0) {
        await notifications.init();
        await notifications.showReminder(pending);
      }

      // 3. Обновляем список на экране блокировки (мог наступить новый день).
      final settings =
          SharedPrefsSettingsRepository(await SharedPreferences.getInstance());
      final summary = TodaySummary.of(
        await habitRepository.watchHabits().first,
        DateTime.now(),
      );
      if (settings.lockScreenListEnabled && summary.total > 0) {
        await notifications.showTodayList(summary);
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      await db.close();
    }
  });
}

/// Планировщик фоновых задач (интерфейс — для DI и тестов).
abstract interface class BackgroundScheduler {
  Future<void> schedulePeriodic();
  Future<void> cancelPeriodic();
  Future<void> runOnce();
}

class WorkmanagerScheduler implements BackgroundScheduler {
  const WorkmanagerScheduler();

  @override
  Future<void> schedulePeriodic() {
    return Workmanager().registerPeriodicTask(
      periodicUniqueName,
      habitCheckTask,
      frequency: const Duration(hours: 4),
      // Ограничения: только при наличии сети и не на разряженной батарее.
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
    );
  }

  @override
  Future<void> cancelPeriodic() =>
      Workmanager().cancelByUniqueName(periodicUniqueName);

  /// Разовый запуск «прямо сейчас» — удобно показать на демо.
  @override
  Future<void> runOnce() => Workmanager().registerOneOffTask(
        'habit-check-${DateTime.now().millisecondsSinceEpoch}',
        habitCheckTask,
      );
}
