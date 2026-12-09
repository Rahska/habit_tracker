import 'habit.dart';

/// Готовые наборы привычек.
abstract final class HabitTemplates {
  /// Утренний набор SAVERS из книги Хэла Элрода «Магия утра»:
  /// Silence, Affirmations, Visualization, Exercise, Reading, Scribing.
  static const List<HabitDraft> miracleMorning = [
    HabitDraft(
      name: 'Тишина',
      description: 'S — Silence: 5 минут медитации или спокойного дыхания',
      colorValue: 0xFF0277BD,
    ),
    HabitDraft(
      name: 'Аффирмации',
      description: 'A — Affirmations: проговорить свои цели и установки',
      colorValue: 0xFF6A1B9A,
    ),
    HabitDraft(
      name: 'Визуализация',
      description: 'V — Visualization: представить свой идеальный день',
      colorValue: 0xFF3F51B5,
    ),
    HabitDraft(
      name: 'Зарядка',
      description: 'E — Exercise: 10 минут физических упражнений',
      colorValue: 0xFFE65100,
    ),
    HabitDraft(
      name: 'Чтение',
      description: 'R — Reading: 10 страниц полезной книги',
      colorValue: 0xFF558B2F,
    ),
    HabitDraft(
      name: 'Дневник',
      description: 'S — Scribing: записать мысли и планы на день',
      colorValue: 0xFF8D6E63,
    ),
  ];
}
