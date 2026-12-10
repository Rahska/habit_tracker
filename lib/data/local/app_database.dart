import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Таблица привычек.
@DataClassName('HabitRow')
class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get colorValue => integer()();

  /// Добавлена в версии схемы 2 (см. миграцию ниже).
  IntColumn get targetPerWeek => integer().withDefault(const Constant(7))();

  /// Добавлены в версии схемы 3: связка привычек и правило двух минут.
  TextColumn get anchor => text().withDefault(const Constant(''))();
  TextColumn get minimalVersion => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Таблица отметок: «привычка X выполнена в день Y».
@DataClassName('CompletionRow')
class HabitCompletions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId =>
      integer().references(Habits, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get day => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {habitId, day},
      ];
}

/// Кэш цитат из REST API — чтобы экран работал без интернета.
@DataClassName('QuoteRow')
class CachedQuotes extends Table {
  IntColumn get id => integer()();
  TextColumn get quote => text()();
  TextColumn get author => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Habits, HabitCompletions, CachedQuotes])
class AppDatabase extends _$AppDatabase {
  /// [executor] можно передать в тестах (например, базу в памяти).
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'habit_tracker'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // v1 -> v2: цель на неделю у привычки + таблица кэша цитат.
          if (from < 2) {
            await m.addColumn(habits, habits.targetPerWeek);
            await m.createTable(cachedQuotes);
          }
          // v2 -> v3: «после чего» (связка привычек) и минимальная версия.
          if (from < 3) {
            await m.addColumn(habits, habits.anchor);
            await m.addColumn(habits, habits.minimalVersion);
          }
        },
        beforeOpen: (details) async {
          // Включаем внешние ключи, чтобы работал onDelete: cascade.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
