import '../core/utils/date_utils.dart';

/// Привычка — модель предметной области (не зависит от базы данных и UI).
class Habit {
  const Habit({
    required this.id,
    required this.name,
    required this.description,
    required this.colorValue,
    required this.targetPerWeek,
    required this.createdAt,
    required this.completedDays,
    this.anchor = '',
    this.minimalVersion = '',
  });

  final int id;
  final String name;
  final String description;
  final int colorValue;

  /// Сколько раз в неделю пользователь хочет выполнять привычку (1–7).
  final int targetPerWeek;
  final DateTime createdAt;

  /// Дни (без времени), в которые привычка была выполнена.
  final Set<DateTime> completedDays;

  /// Связка привычек («Атомные привычки»): после какого действия
  /// выполнять эту привычку, например «после утреннего кофе».
  final String anchor;

  /// Правило двух минут: самая маленькая версия привычки,
  /// которую можно сделать даже в плохой день.
  final String minimalVersion;

  /// Картинка-обложка из сети (загружается через cached_network_image).
  String get coverImageUrl => 'https://picsum.photos/seed/habit-$id/800/400';
}

/// Данные из формы создания / редактирования привычки.
class HabitDraft {
  const HabitDraft({
    required this.name,
    this.description = '',
    required this.colorValue,
    this.targetPerWeek = 7,
    this.anchor = '',
    this.minimalVersion = '',
  });

  final String name;
  final String description;
  final int colorValue;
  final int targetPerWeek;
  final String anchor;
  final String minimalVersion;
}

/// Серия выполнений — Dart record с именованными полями.
typedef Streak = ({int current, int best});

/// Статистика привычки — Dart extension.
extension HabitStats on Habit {
  bool isDoneOn(DateTime day) => completedDays.contains(day.dateOnly);

  bool get isDoneToday => isDoneOn(DateTime.now());

  /// Сколько раз выполнено на неделе, в которую входит [day].
  int doneInWeekOf(DateTime day) {
    final start = day.startOfWeek;
    final end = start.addDays(7);
    return completedDays
        .where((d) => !d.isBefore(start) && d.isBefore(end))
        .length;
  }

  /// Правило «не пропускай дважды» из книги «Атомные привычки»:
  /// один пропуск — случайность, два подряд — начало новой (плохой) привычки.
  /// true, если ежедневная привычка вчера пропущена и сегодня ещё не отмечена.
  bool needsAttentionOn(DateTime today) {
    if (targetPerWeek < 7) return false; // правило для ежедневных привычек
    final day = today.dateOnly;
    final yesterday = day.addDays(-1);
    final existedYesterday = !createdAt.dateOnly.isAfter(yesterday);
    return existedYesterday && !isDoneOn(yesterday) && !isDoneOn(day);
  }

  /// Прогресс недели от 0.0 до 1.0.
  double weeklyProgress(DateTime today) =>
      (doneInWeekOf(today) / targetPerWeek).clamp(0.0, 1.0).toDouble();

  /// Текущая и лучшая серия дней подряд.
  Streak streakAt(DateTime today) {
    final days = completedDays.map((d) => d.dateOnly).toSet();

    // Текущая серия: если сегодня ещё не отмечено, считаем со вчера.
    var cursor = today.dateOnly;
    if (!days.contains(cursor)) cursor = cursor.addDays(-1);
    var current = 0;
    while (days.contains(cursor)) {
      current++;
      cursor = cursor.addDays(-1);
    }

    // Лучшая серия: самый длинный отрезок подряд идущих дней.
    final sorted = days.toList()..sort();
    var best = 0;
    var run = 0;
    DateTime? previous;
    for (final day in sorted) {
      run = (previous != null && previous.addDays(1) == day) ? run + 1 : 1;
      if (run > best) best = run;
      previous = day;
    }
    return (current: current, best: best);
  }
}
