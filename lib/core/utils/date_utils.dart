/// Расширения для работы с датами без времени (Dart extensions).
extension DateOnly on DateTime {
  /// Дата без часов и минут: 2026-12-07 18:30 -> 2026-12-07 00:00.
  DateTime get dateOnly => DateTime(year, month, day);

  /// Понедельник текущей недели.
  DateTime get startOfWeek =>
      DateTime(year, month, day - (weekday - DateTime.monday));

  /// Сдвиг на [days] дней (без проблем с переходом на летнее время).
  DateTime addDays(int days) => DateTime(year, month, day + days);

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;
}
