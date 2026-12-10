import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/domain/habit_stats_summary.dart';

import '../helpers/fakes.dart';

void main() {
  final today = DateTime(2026, 12, 10);

  test('lastDaysStats считает выполненные привычки по дням', () {
    final habits = [
      testHabit(id: 1, completedDays: {
        DateTime(2026, 12, 9),
        DateTime(2026, 12, 10),
      }),
      testHabit(id: 2, completedDays: {DateTime(2026, 12, 10)}),
    ];

    final stats = lastDaysStats(habits, today);

    expect(stats, hasLength(7));
    expect(stats.last.day, DateTime(2026, 12, 10));
    expect(stats.last.done, 2);
    expect(stats.last.total, 2);
    expect(stats[5].done, 1); // 9 декабря
  });

  test('completionPercent: доля выполненных за период', () {
    final stats = [
      (day: DateTime(2026, 12, 9), done: 1, total: 2),
      (day: DateTime(2026, 12, 10), done: 2, total: 2),
    ];

    expect(completionPercent(stats), 75);
    expect(completionPercent(const []), 0);
  });
}
