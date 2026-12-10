import 'habit.dart';

/// Привычки на сегодня в коротком виде — для виджета на главном экране
/// и уведомления на экране блокировки.
///
/// Идея из книги «Атомные привычки»: «сделай это очевидным» — то, что
/// постоянно на виду, легче не забыть.
class TodaySummary {
  const TodaySummary(this.items);

  factory TodaySummary.of(List<Habit> habits, DateTime today) => TodaySummary([
        for (final habit in habits)
          (id: habit.id, name: habit.name, done: habit.isDoneOn(today)),
      ]);

  final List<({int id, String name, bool done})> items;

  int get total => items.length;
  int get done => items.where((item) => item.done).length;
  bool get allDone => total > 0 && done == total;

  /// Названия невыполненных привычек.
  List<String> get pending => [
        for (final item in items)
          if (!item.done) item.name,
      ];

  String get title {
    if (total == 0) return 'Добавь первую привычку';
    if (allDone) return 'Все привычки выполнены 🎉';
    return 'Сегодня: $done из $total';
  }

  /// Строки списка: сначала то, что ещё надо сделать, потом выполненное.
  List<String> get lines => [
        for (final item in items)
          if (!item.done) '○ ${item.name}',
        for (final item in items)
          if (item.done) '✓ ${item.name}',
      ];

  /// Данные для виджета (передаются в Kotlin через MethodChannel).
  /// Дата нужна, чтобы виджет сам сбросил отметки, когда наступит новый день.
  Map<String, Object> toWidgetData(DateTime today) => {
        'date': dateKey(today),
        'ids': [for (final item in items) item.id],
        'names': [for (final item in items) item.name],
        'done': [for (final item in items) item.done],
      };
}

/// Какие привычки переключить, чтобы база совпала с отметками, сделанными
/// прямо в виджете ([marks]: id привычки → выполнено).
List<int> habitsToToggle(
  List<Habit> habits,
  Map<int, bool> marks,
  DateTime today,
) =>
    [
      for (final habit in habits)
        if (marks.containsKey(habit.id) && marks[habit.id] != habit.isDoneOn(today))
          habit.id,
    ];

/// Дата в виде «2026-12-10» — так же её считает Kotlin-код виджета.
String dateKey(DateTime day) => '${day.year}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
