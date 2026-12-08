import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../data/local/app_database.dart';
import '../data/remote/quotes_api.dart';
import '../data/repositories/habit_repository.dart';
import '../data/repositories/quotes_repository.dart';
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
      final pending = await DriftHabitRepository(db).countPendingToday();
      if (pending > 0) {
        final notifications = NotificationService.instance;
        await notifications.init();
        await notifications.showReminder(pending);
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
