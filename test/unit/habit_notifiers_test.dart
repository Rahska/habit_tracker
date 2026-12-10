import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/utils/date_utils.dart';
import 'package:habit_tracker/di/providers.dart';
import 'package:habit_tracker/domain/habit.dart';
import 'package:habit_tracker/domain/save_result.dart';
import 'package:habit_tracker/features/habits/habits_notifiers.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';

void main() {
  late MockHabitRepository repository;
  late ProviderContainer container;

  setUpAll(() {
    registerFallbackValue(DateTime(2000));
    registerFallbackValue(fallbackDraft);
  });

  setUp(() {
    repository = MockHabitRepository();
    container = ProviderContainer(
      overrides: [habitRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  group('HabitsListNotifier', () {
    test('отдаёт привычки из репозитория', () async {
      when(() => repository.watchHabits())
          .thenAnswer((_) => Stream.value([testHabit(name: 'Бег')]));
      // Подписка держит провайдер активным, пока ждём первое значение.
      container.listen(habitsListProvider, (_, _) {});

      final habits = await container.read(habitsListProvider.future);

      expect(habits.single.name, 'Бег');
    });

    test('toggleToday отмечает привычку на сегодняшнюю дату', () async {
      when(() => repository.watchHabits())
          .thenAnswer((_) => Stream.value([testHabit()]));
      when(() => repository.toggleCompletion(any(), any()))
          .thenAnswer((_) async {});

      await container.read(habitsListProvider.notifier).toggleToday(1);

      verify(() => repository.toggleCompletion(1, DateTime.now().dateOnly))
          .called(1);
    });
  });

  group('Утренний набор SAVERS', () {
    test('добавляет 6 привычек, если список пуст', () async {
      when(() => repository.watchHabits())
          .thenAnswer((_) => Stream.value(const []));
      when(() => repository.createHabit(any())).thenAnswer((_) async => 1);
      container.listen(habitsListProvider, (_, _) {});
      await container.read(habitsListProvider.future);

      final added =
          await container.read(habitsListProvider.notifier).addMorningSet();

      expect(added, 6);
      verify(() => repository.createHabit(any())).called(6);
    });

    test('не дублирует привычки, которые уже есть', () async {
      when(() => repository.watchHabits())
          .thenAnswer((_) => Stream.value([testHabit(name: 'Чтение')]));
      when(() => repository.createHabit(any())).thenAnswer((_) async => 1);
      container.listen(habitsListProvider, (_, _) {});
      await container.read(habitsListProvider.future);

      final added =
          await container.read(habitsListProvider.notifier).addMorningSet();

      expect(added, 5);
    });
  });

  group('HabitFormNotifier', () {
    test('пустое название — ошибка, репозиторий не вызывается', () async {
      final result = await container
          .read(habitFormProvider.notifier)
          .save(draft: const HabitDraft(name: '   ', colorValue: 1));

      expect(result, isA<SaveFailure>());
      verifyNever(() => repository.createHabit(any()));
    });

    test('новая привычка создаётся с обрезанными пробелами', () async {
      when(() => repository.createHabit(any())).thenAnswer((_) async => 42);

      final result = await container.read(habitFormProvider.notifier).save(
            draft: const HabitDraft(
              name: '  Вода  ',
              colorValue: 1,
              anchor: '  после кофе ',
              minimalVersion: ' 1 стакан ',
            ),
          );

      expect(result, isA<SaveSuccess>());
      expect((result as SaveSuccess).habitId, 42);
      final saved =
          verify(() => repository.createHabit(captureAny())).captured.single
              as HabitDraft;
      expect(saved.name, 'Вода');
      expect(saved.anchor, 'после кофе');
      expect(saved.minimalVersion, '1 стакан');
    });

    test('при редактировании вызывается updateHabit', () async {
      when(() => repository.updateHabit(any(), any()))
          .thenAnswer((_) async {});

      final result = await container.read(habitFormProvider.notifier).save(
            draft: const HabitDraft(name: 'Йога', colorValue: 1),
            habitId: 5,
          );

      expect(result, isA<SaveSuccess>());
      verify(() => repository.updateHabit(5, any())).called(1);
      verifyNever(() => repository.createHabit(any()));
    });
  });
}
