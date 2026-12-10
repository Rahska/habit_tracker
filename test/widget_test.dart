import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/widgets/async_value_view.dart';
import 'package:habit_tracker/di/providers.dart';
import 'package:habit_tracker/features/habits/habit_form_screen.dart';
import 'package:habit_tracker/features/habits/habits_list_screen.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/fakes.dart';

// UI-тесты (widget tests). Настоящая база и сеть не используются:
// репозиторий подменяется через ProviderScope(overrides: ...).

Widget _app(Widget home, MockHabitRepository repository) => ProviderScope(
      overrides: [habitRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(home: home),
    );

void main() {
  late MockHabitRepository repository;

  setUpAll(() => registerFallbackValue(fallbackDraft));

  setUp(() => repository = MockHabitRepository());

  testWidgets('AsyncValueView: ошибка показывает кнопку «Повторить»',
      (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AsyncValueView<int>(
            value: AsyncValue.error(Exception('offline'), StackTrace.empty),
            data: (value) => Text('$value'),
            onRetry: () => retries++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Повторить'));

    expect(retries, 1);
  });

  testWidgets('Список привычек: пустое состояние', (tester) async {
    when(() => repository.watchHabits()).thenAnswer((_) => Stream.value([]));

    await tester.pumpWidget(_app(const HabitsListScreen(), repository));
    await tester.pump();

    expect(find.textContaining('Пока нет привычек'), findsOneWidget);
  });

  testWidgets('Список привычек: показывает привычки из базы', (tester) async {
    when(() => repository.watchHabits()).thenAnswer(
      (_) => Stream.value([
        testHabit(id: 1, name: 'Бег'),
        testHabit(id: 2, name: 'Чтение'),
      ]),
    );

    await tester.pumpWidget(_app(const HabitsListScreen(), repository));
    await tester.pump();

    expect(find.text('Бег'), findsOneWidget);
    expect(find.text('Чтение'), findsOneWidget);
    expect(find.text('Сегодня выполнено 0 из 2'), findsOneWidget);
  });

  testWidgets('Форма: без названия показывает ошибку и не сохраняет',
      (tester) async {
    // Высокий экран, чтобы вся форма (и кнопка «Сохранить») поместилась.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const HabitFormScreen(), repository));

    await tester.tap(find.byKey(const Key('save_habit_button')));
    await tester.pump();

    expect(find.text('Введите название'), findsOneWidget);
    verifyNever(() => repository.createHabit(any()));
  });
}
