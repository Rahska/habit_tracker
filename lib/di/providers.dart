import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../background/background_tasks.dart';
import '../background/notification_service.dart';
import '../background/today_publisher.dart';
import '../data/local/app_database.dart';
import '../data/remote/quotes_api.dart';
import '../data/repositories/habit_repository.dart';
import '../data/repositories/quotes_repository.dart';
import '../data/repositories/settings_repository.dart';

// Граф зависимостей (DI). Ни один экран не создаёт базу, Dio или
// репозиторий сам — всё берётся отсюда через ref.watch / ref.read.
// В тестах любой провайдер подменяется через ProviderScope(overrides: ...).

/// Создаётся в main() до запуска приложения и подставляется через override.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Переопредели в main()'),
);

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final dioProvider = Provider<Dio>((ref) => createDio());

final quotesApiProvider =
    Provider<QuotesApi>((ref) => QuotesApi(ref.watch(dioProvider)));

final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => DriftHabitRepository(ref.watch(appDatabaseProvider)),
);

final quotesRepositoryProvider = Provider<QuotesRepository>(
  (ref) => QuotesRepositoryImpl(
    ref.watch(quotesApiProvider),
    DriftQuotesLocalSource(ref.watch(appDatabaseProvider)),
  ),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SharedPrefsSettingsRepository(ref.watch(sharedPreferencesProvider)),
);

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService.instance);

final backgroundSchedulerProvider =
    Provider<BackgroundScheduler>((ref) => const WorkmanagerScheduler());

/// Виджет на главном экране + уведомление на экране блокировки.
final todayPublisherProvider = Provider<TodayPublisher>(
  (ref) => TodayPublisher(ref.watch(notificationServiceProvider)),
);
