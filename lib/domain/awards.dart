/// Награды за серию дней подряд (Dart enhanced enum).
///
/// 66 дней — в среднем столько нужно, чтобы действие стало автоматическим
/// (исследование Филиппы Лалли, его упоминает «Атомные привычки»).
enum Award {
  bronze(3, '🥉', '3 дня подряд'),
  silver(7, '🥈', 'Неделя подряд'),
  gold(21, '🥇', '21 день подряд'),
  trophy(66, '🏆', '66 дней — привычка сформирована');

  const Award(this.days, this.emoji, this.title);

  final int days;
  final String emoji;
  final String title;

  /// Какие награды получены при лучшей серии [bestStreak].
  static List<Award> earned(int bestStreak) =>
      [for (final award in values) if (bestStreak >= award.days) award];

  /// Следующая награда, или null, если собраны все.
  static Award? next(int bestStreak) {
    for (final award in values) {
      if (bestStreak < award.days) return award;
    }
    return null;
  }

  /// Награда, которая получена именно сегодня (серия стала ровно [days]).
  static Award? reachedAt(int currentStreak) {
    for (final award in values) {
      if (award.days == currentStreak) return award;
    }
    return null;
  }
}
