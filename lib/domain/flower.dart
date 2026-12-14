/// Цветок дня: раскрывается по мере выполнения привычек.
/// Пользователь выбирает свой цветок (enhanced enum с параметрами рисования).
enum FlowerKind {
  chamomile('Ромашка', petals: 12, petalColor: 0xFFFFFFFF, centerColor: 0xFFFFC83D),
  tulip('Тюльпан', petals: 6, petalColor: 0xFFE5484D, centerColor: 0xFF8B1E2D),
  sakura('Сакура', petals: 5, petalColor: 0xFFF7A8C4, centerColor: 0xFFD9467A),
  lotus('Лотос', petals: 8, petalColor: 0xFFF3C1DC, centerColor: 0xFFF5D76E),
  sunflower('Подсолнух', petals: 16, petalColor: 0xFFFFC107, centerColor: 0xFF6D4C2F);

  const FlowerKind(
    this.label, {
    required this.petals,
    required this.petalColor,
    required this.centerColor,
  });

  final String label;
  final int petals;
  final int petalColor;
  final int centerColor;

  /// Цветок по сохранённому имени (по умолчанию — ромашка).
  static FlowerKind byName(String? name) => values.firstWhere(
        (kind) => kind.name == name,
        orElse: () => chamomile,
      );
}

/// Насколько раскрыт цветок: 0 — бутон, 1 — полностью раскрыт.
double bloomProgress(int done, int total) =>
    total == 0 ? 0 : (done / total).clamp(0, 1).toDouble();

/// Подпись под цветком.
String bloomMessage(int done, int total) {
  if (total == 0) return 'Добавь привычку — и бутон начнёт расти';
  if (done == 0) return 'Бутон ждёт первую привычку';
  if (done == total) return 'Цветок раскрылся! 🌸';
  return 'Ещё ${total - done} — и цветок раскроется';
}
