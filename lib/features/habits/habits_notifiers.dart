import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_utils.dart';
import '../../di/providers.dart';
import '../../domain/habit.dart';
import '../../domain/habit_templates.dart';
import '../../domain/save_result.dart';

/// Состояние списка привычек (Riverpod StreamNotifier).
/// Подписывается на поток из базы: изменения появляются на экране сами.
class HabitsListNotifier extends StreamNotifier<List<Habit>> {
  @override
  Stream<List<Habit>> build() =>
      ref.watch(habitRepositoryProvider).watchHabits();

  Future<void> toggleToday(int habitId) => ref
      .read(habitRepositoryProvider)
      .toggleCompletion(habitId, DateTime.now().dateOnly);

  Future<void> delete(int habitId) =>
      ref.read(habitRepositoryProvider).deleteHabit(habitId);

  /// Добавляет утренний набор SAVERS («Магия утра»).
  /// Привычки, которые уже есть (по названию), не дублируются.
  /// Возвращает, сколько привычек добавлено.
  Future<int> addMorningSet() async {
    final repository = ref.read(habitRepositoryProvider);
    final current = state.hasValue ? state.requireValue : const <Habit>[];
    final existingNames = {for (final h in current) h.name.toLowerCase()};

    var added = 0;
    for (final draft in HabitTemplates.miracleMorning) {
      if (existingNames.contains(draft.name.toLowerCase())) continue;
      await repository.createHabit(draft);
      added++;
    }
    return added;
  }
}

final habitsListProvider =
    StreamNotifierProvider<HabitsListNotifier, List<Habit>>(
  HabitsListNotifier.new,
);

/// Одна привычка по id — для экрана деталей (маршрут /habits/:id).
final habitDetailProvider =
    StreamProvider.autoDispose.family<Habit?, int>((ref, id) {
  return ref.watch(habitRepositoryProvider).watchHabit(id);
});

/// Состояние формы создания / редактирования.
class HabitFormState {
  const HabitFormState({this.isSaving = false});
  final bool isSaving;
}

class HabitFormNotifier extends Notifier<HabitFormState> {
  @override
  HabitFormState build() => const HabitFormState();

  /// Проверяет данные и сохраняет: создаёт новую привычку, если
  /// [habitId] == null, иначе обновляет существующую.
  Future<SaveResult> save({required HabitDraft draft, int? habitId}) async {
    final name = draft.name.trim();
    if (name.isEmpty) return const SaveFailure('Введите название');
    if (name.length > 60) return const SaveFailure('Название слишком длинное');

    final clean = HabitDraft(
      name: name,
      description: draft.description.trim(),
      colorValue: draft.colorValue,
      targetPerWeek: draft.targetPerWeek.clamp(1, 7).toInt(),
      anchor: draft.anchor.trim(),
      minimalVersion: draft.minimalVersion.trim(),
    );

    state = const HabitFormState(isSaving: true);
    try {
      final repository = ref.read(habitRepositoryProvider);
      if (habitId == null) {
        return SaveSuccess(await repository.createHabit(clean));
      }
      await repository.updateHabit(habitId, clean);
      return SaveSuccess(habitId);
    } catch (e) {
      return SaveFailure('Не удалось сохранить: $e');
    } finally {
      state = const HabitFormState();
    }
  }
}

final habitFormProvider = NotifierProvider<HabitFormNotifier, HabitFormState>(
  HabitFormNotifier.new,
);
