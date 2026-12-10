import 'package:drift/drift.dart';

import '../../core/utils/date_utils.dart';
import '../../domain/habit.dart';
import '../local/app_database.dart';

/// Репозиторий привычек. UI знает только этот интерфейс,
/// а не базу данных — поэтому в тестах его легко подменить.
abstract interface class HabitRepository {
  /// Реактивный поток: любое изменение в базе сразу приходит в UI.
  Stream<List<Habit>> watchHabits();
  Stream<Habit?> watchHabit(int id);
  Future<int> createHabit(HabitDraft draft);
  Future<void> updateHabit(int id, HabitDraft draft);
  Future<void> deleteHabit(int id);

  /// Отметить / снять отметку выполнения за день.
  Future<void> toggleCompletion(int habitId, DateTime day);

  /// Сколько привычек сегодня ещё не выполнено (для уведомления).
  Future<int> countPendingToday();
}

class DriftHabitRepository implements HabitRepository {
  DriftHabitRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Habit>> watchHabits() {
    // LEFT JOIN: привычки вместе с их отметками. Drift следит за обеими
    // таблицами и пересылает новый список при любом изменении.
    final query = _db.select(_db.habits).join([
      leftOuterJoin(
        _db.habitCompletions,
        _db.habitCompletions.habitId.equalsExp(_db.habits.id),
      ),
    ])
      ..orderBy([
        OrderingTerm.asc(_db.habits.createdAt),
        OrderingTerm.asc(_db.habits.id),
      ]);
    return query.watch().map(_groupRows);
  }

  List<Habit> _groupRows(List<TypedResult> rows) {
    final habits = <int, HabitRow>{};
    final days = <int, Set<DateTime>>{};
    for (final row in rows) {
      final habit = row.readTable(_db.habits);
      habits[habit.id] = habit;
      final habitDays = days.putIfAbsent(habit.id, () => <DateTime>{});
      final completion = row.readTableOrNull(_db.habitCompletions);
      if (completion != null) habitDays.add(completion.day.dateOnly);
    }
    return [
      for (final h in habits.values)
        Habit(
          id: h.id,
          name: h.name,
          description: h.description,
          colorValue: h.colorValue,
          targetPerWeek: h.targetPerWeek,
          anchor: h.anchor,
          minimalVersion: h.minimalVersion,
          createdAt: h.createdAt,
          completedDays: days[h.id] ?? <DateTime>{},
        ),
    ];
  }

  @override
  Stream<Habit?> watchHabit(int id) => watchHabits().map((list) {
        for (final habit in list) {
          if (habit.id == id) return habit;
        }
        return null;
      });

  @override
  Future<int> createHabit(HabitDraft draft) {
    return _db.into(_db.habits).insert(
          HabitsCompanion.insert(
            name: draft.name,
            description: Value(draft.description),
            colorValue: draft.colorValue,
            targetPerWeek: Value(draft.targetPerWeek),
            anchor: Value(draft.anchor),
            minimalVersion: Value(draft.minimalVersion),
          ),
        );
  }

  @override
  Future<void> updateHabit(int id, HabitDraft draft) async {
    await (_db.update(_db.habits)..where((t) => t.id.equals(id))).write(
      HabitsCompanion(
        name: Value(draft.name),
        description: Value(draft.description),
        colorValue: Value(draft.colorValue),
        targetPerWeek: Value(draft.targetPerWeek),
        anchor: Value(draft.anchor),
        minimalVersion: Value(draft.minimalVersion),
      ),
    );
  }

  @override
  Future<void> deleteHabit(int id) {
    return _db.transaction(() async {
      await (_db.delete(_db.habitCompletions)
            ..where((c) => c.habitId.equals(id)))
          .go();
      await (_db.delete(_db.habits)..where((t) => t.id.equals(id))).go();
    });
  }

  @override
  Future<void> toggleCompletion(int habitId, DateTime day) async {
    final date = day.dateOnly;
    final existing = await (_db.select(_db.habitCompletions)
          ..where((c) => c.habitId.equals(habitId) & c.day.equals(date)))
        .getSingleOrNull();
    if (existing != null) {
      await (_db.delete(_db.habitCompletions)
            ..where((c) => c.id.equals(existing.id)))
          .go();
    } else {
      await _db.into(_db.habitCompletions).insert(
            HabitCompletionsCompanion.insert(habitId: habitId, day: date),
          );
    }
  }

  @override
  Future<int> countPendingToday() async {
    final habits = await watchHabits().first;
    return habits.where((h) => !h.isDoneToday).length;
  }
}
