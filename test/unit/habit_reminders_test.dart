import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/di/providers.dart';
import 'package:habit_tracker/features/habits/habits_notifiers.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeSettingsRepository settings;
  late MockNotificationService notifications;
  late ProviderContainer container;

  setUp(() {
    settings = FakeSettingsRepository();
    notifications = MockNotificationService();
    when(() => notifications.scheduleDailyReminder(
          habitId: any(named: 'habitId'),
          habitName: any(named: 'habitName'),
          minutes: any(named: 'minutes'),
        )).thenAnswer((_) async {});
    when(() => notifications.cancelReminder(any())).thenAnswer((_) async {});
    container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settings),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
    );
    addTearDown(container.dispose);
  });

  test('Напоминание по времени: ставится и выключается', () async {
    when(() => notifications.requestPermission()).thenAnswer((_) async => true);
    final reminders = container.read(habitRemindersProvider.notifier);

    final ok = await reminders.set(testHabit(id: 3, name: 'Чтение'), 21 * 60);

    expect(ok, isTrue);
    expect(container.read(habitRemindersProvider), {3: 1260});
    expect(settings.habitReminders, {3: 1260});
    verify(() => notifications.scheduleDailyReminder(
          habitId: 3,
          habitName: 'Чтение',
          minutes: 1260,
        )).called(1);

    await reminders.clear(3);

    expect(container.read(habitRemindersProvider), isEmpty);
    verify(() => notifications.cancelReminder(3)).called(1);
  });

  test('Без разрешения на уведомления напоминание не ставится', () async {
    when(() => notifications.requestPermission())
        .thenAnswer((_) async => false);

    final ok = await container
        .read(habitRemindersProvider.notifier)
        .set(testHabit(id: 3), 9 * 60);

    expect(ok, isFalse);
    expect(settings.habitReminders, isEmpty);
  });

  test('formatMinutes: 545 → 09:05', () {
    expect(formatMinutes(545), '09:05');
    expect(formatMinutes(1260), '21:00');
  });
}
