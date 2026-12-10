import '../core/utils/date_utils.dart';
import 'habit.dart';

/// Статистика одного дня: сколько привычек выполнено из скольких.
typedef DayStat = ({DateTime day, int done, int total});

/// Статистика по всем привычкам за последние [days] дней (от старых к новым).
/// В «total» учитываются только привычки, созданные к этому дню.
List<DayStat> lastDaysStats(
  List<Habit> habits,
  DateTime today, {
  int days = 7,
}) {
  final end = today.dateOnly;
  return [
    for (var i = days - 1; i >= 0; i--)
      () {
        final day = end.addDays(-i);
        final existing =
            habits.where((h) => !h.createdAt.dateOnly.isAfter(day)).toList();
        return (
          day: day,
          done: existing.where((h) => h.isDoneOn(day)).length,
          total: existing.length,
        );
      }(),
  ];
}

/// Процент выполнения за период (0–100).
int completionPercent(List<DayStat> stats) {
  final total = stats.fold(0, (sum, s) => sum + s.total);
  if (total == 0) return 0;
  final done = stats.fold(0, (sum, s) => sum + s.done);
  return (done * 100 / total).round();
}
