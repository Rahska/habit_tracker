import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/today_summary.dart';
import 'notification_service.dart';

/// Держит привычки «на виду» вне приложения:
/// 1) виджет на главном экране Android;
/// 2) постоянное уведомление, которое видно на экране блокировки.
class TodayPublisher {
  const TodayPublisher(this._notifications);

  final NotificationService _notifications;

  /// Platform channel к Kotlin-коду:
  /// android/app/src/main/kotlin/.../MainActivity.kt и HabitsWidgetProvider.kt.
  static const _channel = MethodChannel('habit_tracker/home_widget');

  Future<void> publish(
    TodaySummary summary, {
    required bool showOnLockScreen,
    DateTime? now,
  }) async {
    final today = now ?? DateTime.now();
    try {
      await _channel.invokeMethod<void>('update', summary.toWidgetData(today));
    } catch (e) {
      debugPrint('HabitTracker: widget update failed: $e');
    }
    try {
      if (showOnLockScreen && summary.total > 0) {
        await _notifications.showTodayList(summary);
      } else {
        await _notifications.hideTodayList();
      }
    } catch (e) {
      debugPrint('HabitTracker: lock screen list failed: $e');
    }
  }

  /// Забирает отметки, сделанные прямо в виджете (id привычки → выполнено).
  Future<Map<int, bool>> takeWidgetMarks() async {
    try {
      final raw = await _channel.invokeMapMethod<String, bool>('takeMarks');
      return {
        for (final MapEntry(:key, :value) in (raw ?? const {}).entries)
          int.parse(key): value,
      };
    } catch (e) {
      debugPrint('HabitTracker: take widget marks failed: $e');
      return const {};
    }
  }

  /// Просит лаунчер добавить виджет на главный экран (Android 8+).
  /// Возвращает false, если лаунчер так не умеет.
  Future<bool> pinWidget() async {
    try {
      return await _channel.invokeMethod<bool>('pin') ?? false;
    } catch (e) {
      debugPrint('HabitTracker: pin widget failed: $e');
      return false;
    }
  }
}
