import 'package:flutter_local_notifications/flutter_local_notifications.dart';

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
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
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
}
