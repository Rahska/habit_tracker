import 'package:flutter/material.dart';
import 'package:habit_tracker/background/notification_service.dart';
import 'package:habit_tracker/data/remote/quotes_api.dart';
import 'package:habit_tracker/data/repositories/habit_repository.dart';
import 'package:habit_tracker/data/repositories/quotes_repository.dart';
import 'package:habit_tracker/data/repositories/settings_repository.dart';
import 'package:habit_tracker/domain/habit.dart';
import 'package:habit_tracker/domain/quote.dart';
import 'package:mocktail/mocktail.dart';

// Моки (mocktail) и фейки вместо настоящего API и базы данных.

class MockHabitRepository extends Mock implements HabitRepository {}

class MockQuotesApi extends Mock implements QuotesApi {}

class MockNotificationService extends Mock implements NotificationService {}

/// Простое хранилище цитат в памяти вместо базы.
class FakeQuotesLocalSource implements QuotesLocalSource {
  final List<Quote> stored = [];

  @override
  Stream<List<Quote>> watchAll() => Stream.value(List.of(stored));

  @override
  Future<void> upsertAll(List<Quote> quotes) async {
    for (final quote in quotes) {
      stored.removeWhere((q) => q.id == quote.id);
      stored.add(quote);
    }
  }
}

/// Настройки в памяти вместо shared_preferences.
class FakeSettingsRepository implements SettingsRepository {
  @override
  ThemeMode themeMode = ThemeMode.system;

  @override
  bool remindersEnabled = false;

  @override
  Future<void> setThemeMode(ThemeMode mode) async => themeMode = mode;

  @override
  Future<void> setRemindersEnabled(bool enabled) async =>
      remindersEnabled = enabled;

  @override
  bool lockScreenListEnabled = true;

  @override
  Future<void> setLockScreenListEnabled(bool enabled) async =>
      lockScreenListEnabled = enabled;

  @override
  String? flowerName = 'chamomile';

  @override
  Future<void> setFlowerName(String name) async => flowerName = name;

  @override
  final Map<int, int> habitReminders = {};

  @override
  Future<void> setHabitReminder(int habitId, int? minutes) async {
    if (minutes == null) {
      habitReminders.remove(habitId);
    } else {
      habitReminders[habitId] = minutes;
    }
  }
}

Habit testHabit({
  int id = 1,
  String name = 'Читать 20 минут',
  int targetPerWeek = 5,
  Set<DateTime>? completedDays,
}) =>
    Habit(
      id: id,
      name: name,
      description: '',
      colorValue: 0xFF2E7D6B,
      targetPerWeek: targetPerWeek,
      createdAt: DateTime(2026, 12, 1),
      completedDays: completedDays ?? <DateTime>{},
    );

const fallbackDraft = HabitDraft(name: 'x', colorValue: 0);
