import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/domain/habit.dart';

import '../helpers/fakes.dart';

void main() {
  final today = DateTime(2026, 12, 10); // четверг

  group('HabitStats.streakAt', () {
    test('считает текущую и лучшую серию', () {
      final habit = testHabit(completedDays: {
        // лучшая серия: 4 дня подряд
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 2),
        DateTime(2026, 12, 3),
        DateTime(2026, 12, 4),
        // текущая серия: 3 дня, включая сегодня
        DateTime(2026, 12, 8),
        DateTime(2026, 12, 9),
        DateTime(2026, 12, 10),
      });

      final streak = habit.streakAt(today);

      expect(streak.current, 3);
      expect(streak.best, 4);
    });

    test('серия не обрывается, если сегодня ещё не отмечено', () {
      final habit = testHabit(completedDays: {
        DateTime(2026, 12, 8),
        DateTime(2026, 12, 9),
      });

      expect(habit.streakAt(today).current, 2);
    });
  });

  test('doneInWeekOf считает только текущую неделю (с понедельника)', () {
    final habit = testHabit(completedDays: {
      DateTime(2026, 12, 6), // воскресенье прошлой недели
      DateTime(2026, 12, 7), // понедельник
      DateTime(2026, 12, 9),
    });

    expect(habit.doneInWeekOf(today), 2);
    expect(habit.weeklyProgress(today), closeTo(2 / 5, 0.001));
  });

  group('Правило «не пропускай дважды»', () {
    test('вчера пропущено и сегодня не отмечено — нужно внимание', () {
      final habit = testHabit(targetPerWeek: 7, completedDays: {
        DateTime(2026, 12, 8),
      });

      expect(habit.needsAttentionOn(today), isTrue);
    });

    test('если вчера выполнено или сегодня уже отмечено — всё в порядке', () {
      final doneYesterday = testHabit(targetPerWeek: 7, completedDays: {
        DateTime(2026, 12, 9),
      });
      final doneToday = testHabit(targetPerWeek: 7, completedDays: {
        DateTime(2026, 12, 10),
      });
      final notDaily = testHabit(targetPerWeek: 3);

      expect(doneYesterday.needsAttentionOn(today), isFalse);
      expect(doneToday.needsAttentionOn(today), isFalse);
      expect(notDaily.needsAttentionOn(today), isFalse);
    });
  });
}
