import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/domain/today_summary.dart';

import '../helpers/fakes.dart';

void main() {
  final today = DateTime(2026, 12, 10);

  test('TodaySummary: считает выполненные, невыполненные идут первыми', () {
    final summary = TodaySummary.of([
      testHabit(id: 1, name: 'Тишина', completedDays: {today}),
      testHabit(id: 2, name: 'Зарядка'),
    ], today);

    expect(summary.done, 1);
    expect(summary.total, 2);
    expect(summary.title, 'Сегодня: 1 из 2');
    expect(summary.pending, ['Зарядка']);
    expect(summary.lines, ['○ Зарядка', '✓ Тишина']);
  });

  test('TodaySummary: заголовки «всё выполнено» и «нет привычек»', () {
    final allDone = TodaySummary.of([
      testHabit(completedDays: {today}),
    ], today);

    expect(allDone.allDone, isTrue);
    expect(allDone.title, contains('Все привычки выполнены'));
    expect(const TodaySummary([]).title, 'Добавь первую привычку');
  });

  test('toWidgetData: дата и отметки для виджета на главном экране', () {
    final data = TodaySummary.of([
      testHabit(name: 'Чтение', completedDays: {today}),
    ], today).toWidgetData(today);

    expect(data['date'], '2026-12-10');
    expect(data['ids'], [1]);
    expect(data['names'], ['Чтение']);
    expect(data['done'], [true]);
  });

  test('habitsToToggle: отметки из виджета переносятся в базу', () {
    final habits = [
      testHabit(id: 1, completedDays: {today}),
      testHabit(id: 2),
      testHabit(id: 3),
    ];

    // 1: сняли отметку, 2: отметили, 3: в виджете не трогали.
    expect(habitsToToggle(habits, {1: false, 2: true}, today), [1, 2]);
    // Уже совпадает с базой — ничего не переключаем.
    expect(habitsToToggle(habits, {1: true, 2: false}, today), isEmpty);
  });
}
