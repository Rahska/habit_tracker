import 'habit.dart';

/// Готовые наборы привычек.
abstract final class HabitTemplates {
  /// Утренний набор SAVERS из книги Хэла Элрода «Магия утра»:
  /// Silence, Affirmations, Visualization, Exercise, Reading, Scribing.
  /// Привычки связаны в цепочку (habit stacking из «Атомных привычек»):
  /// каждая выполняется после предыдущей.
  static const List<HabitDraft> miracleMorning = [
    HabitDraft(
      name: 'Тишина',
      description: 'S — Silence: 5 минут медитации или спокойного дыхания',
      colorValue: 0xFF0277BD,
      anchor: 'После пробуждения',
      minimalVersion: '1 глубокий вдох',
    ),
    HabitDraft(
      name: 'Аффирмации',
      description: 'A — Affirmations: проговорить свои цели и установки',
      colorValue: 0xFF6A1B9A,
      anchor: 'После тишины',
      minimalVersion: 'Сказать 1 фразу',
    ),
    HabitDraft(
      name: 'Визуализация',
      description: 'V — Visualization: представить свой идеальный день',
      colorValue: 0xFF3F51B5,
      anchor: 'После аффирмаций',
      minimalVersion: 'Представить 1 минуту',
    ),
    HabitDraft(
      name: 'Зарядка',
      description: 'E — Exercise: 10 минут физических упражнений',
      colorValue: 0xFFE65100,
      anchor: 'После визуализации',
      minimalVersion: '10 приседаний',
    ),
    HabitDraft(
      name: 'Чтение',
      description: 'R — Reading: 10 страниц полезной книги',
      colorValue: 0xFF558B2F,
      anchor: 'После зарядки',
      minimalVersion: 'Прочитать 1 страницу',
    ),
    HabitDraft(
      name: 'Дневник',
      description: 'S — Scribing: записать мысли и планы на день',
      colorValue: 0xFF8D6E63,
      anchor: 'После чтения',
      minimalVersion: 'Написать 1 предложение',
    ),
  ];
}
