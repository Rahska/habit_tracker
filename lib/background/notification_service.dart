import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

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

  /// id уведомлений-напоминаний: 1000 + id привычки.
  static int _reminderId(int habitId) => 1000 + habitId;

  /// Каждый день в [minutes] от полуночи напоминает о привычке.
  /// Время задаётся в UTC: в Кыргызстане нет перехода на летнее время,
  /// поэтому каждый день это одно и то же местное время.
  Future<void> scheduleDailyReminder({
    required int habitId,
    required String habitName,
    required int minutes,
  }) async {
    await init();
    final now = DateTime.now();
    var next = DateTime(now.year, now.month, now.day, minutes ~/ 60, minutes % 60);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      _reminderId(habitId),
      'Время для привычки',
      habitName,
      tz.TZDateTime.from(next, tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'habit_time',
          'Напоминания по времени',
          channelDescription: 'Напоминание в выбранное время для привычки',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      // Без точных будильников: разрешение не нужно, Android может
      // сдвинуть напоминание на пару минут, чтобы беречь батарею.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelReminder(int habitId) async {
    await init();
    await _plugin.cancel(_reminderId(habitId));
  }
}
