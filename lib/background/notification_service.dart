import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../domain/today_summary.dart';

/// Обёртка над flutter_local_notifications.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_notification'),
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  /// Android 13+ требует спросить разрешение на уведомления.
  /// На старых версиях Android разрешение не нужно — возвращаем true.
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> showReminder(int pendingCount) {
    return _plugin.show(
      1,
      'Пора отметить привычки',
      'Сегодня осталось выполнить: $pendingCount',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'habit_reminders',
          'Напоминания о привычках',
          channelDescription: 'Напоминания о невыполненных привычках',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  static const _todayListId = 2;

  /// Постоянное уведомление «Привычки на сегодня». Его видно в шторке и на
  /// экране блокировки. Обычная важность (а не «тихая»), чтобы Android не
  /// прятал его с экрана блокировки, но без звука и вибрации.
  Future<void> showTodayList(TodaySummary summary) async {
    await init();
    final pending = summary.pending;
    await _plugin.show(
      _todayListId,
      summary.title,
      pending.isEmpty ? 'Отличная работа!' : 'Осталось: ${pending.join(', ')}',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'habit_today',
          'Привычки на сегодня',
          channelDescription: 'Список привычек на экране блокировки',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          playSound: false,
          enableVibration: false,
          ongoing: true,
          autoCancel: false,
          onlyAlertOnce: true,
          showWhen: false,
          visibility: NotificationVisibility.public,
          styleInformation: InboxStyleInformation(
            summary.lines,
            contentTitle: summary.title,
            summaryText: 'Нажми, чтобы открыть',
          ),
        ),
      ),
    );
  }

  Future<void> hideTodayList() async {
    await init();
    await _plugin.cancel(_todayListId);
  }
}
