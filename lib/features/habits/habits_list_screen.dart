import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/async_value_view.dart';
import '../../domain/awards.dart';
import '../../domain/flower.dart';
import '../../domain/habit.dart';
import '../settings/settings_notifiers.dart';
import 'habits_notifiers.dart';
import 'widgets/blooming_flower.dart';
import 'widgets/habit_widgets.dart';

/// Экран 1: список привычек на сегодня.
class HabitsListScreen extends ConsumerStatefulWidget {
  const HabitsListScreen({super.key});

  @override
  ConsumerState<HabitsListScreen> createState() => _HabitsListScreenState();
}

class _HabitsListScreenState extends ConsumerState<HabitsListScreen> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Когда приложение возвращается из фона, пересчитываем список:
    // мог наступить новый день, и отметки «сегодня» должны обнулиться.
    _lifecycleListener = AppLifecycleListener(
      onResume: () => ref.invalidate(habitsListProvider),
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  /// Добавить утренний набор SAVERS из книги «Магия утра».
  Future<void> _addMorningSet() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.wb_sunny_outlined),
        title: const Text('Утренний набор SAVERS'),
        content: const Text(
          'Шесть утренних привычек из книги Хэла Элрода «Магия утра»: '
          'Тишина, Аффирмации, Визуализация, Зарядка, Чтение, Дневник.\n\n'
          'Добавить их в список?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final added = await ref.read(habitsListProvider.notifier).addMorningSet();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added == 0
              ? 'Эти привычки уже есть в списке'
              : 'Добавлено привычек: $added',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(habitsListProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои привычки'),
        actions: [
          IconButton(
            tooltip: 'Утренний набор SAVERS',
            icon: const Icon(Icons.wb_sunny_outlined),
            onPressed: _addMorningSet,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/habits/new'),
        icon: const Icon(Icons.add),
        label: const Text('Привычка'),
      ),
      body: AsyncValueView<List<Habit>>(
        value: habits,
        onRetry: () => ref.invalidate(habitsListProvider),
        isEmpty: (list) => list.isEmpty,
        empty: EmptyView(
          icon: Icons.self_improvement,
          message: 'Пока нет привычек.\nНажми «Привычка», чтобы добавить первую.',
          actionLabel: 'Добавить утренний набор',
          onAction: _addMorningSet,
        ),
        data: (list) => _HabitsList(habits: list),
      ),
    );
  }
}

class _HabitsList extends ConsumerWidget {
  const _HabitsList({required this.habits});

  final List<Habit> habits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doneCount = habits.where((h) => h.isDoneToday).length;
    final today = DateTime.now();
    final reminders = ref.watch(habitRemindersProvider);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      itemCount: habits.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _TodaySummary(done: doneCount, total: habits.length);
        }
        final habit = habits[index - 1];
        final streak = habit.streakAt(today);
        final reminder = reminders[habit.id];
        return Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            onTap: () => context.push('/habits/${habit.id}'),
            leading: HabitAvatar(habit: habit),
            title: Text(habit.name),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Серия: ${streak.current} дн. · '
                  'Неделя: ${habit.doneInWeekOf(today)}/${habit.targetPerWeek}'
                  '${reminder == null ? '' : ' · 🔔 ${formatMinutes(reminder)}'}',
                ),
                if (habit.anchor.isNotEmpty)
                  Text(
                    '↪ ${habit.anchor}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (habit.needsAttentionOn(today)) const _NeverMissTwiceHint(),
              ],
            ),
            trailing: CheckButton(
              done: habit.isDoneToday,
              colorValue: habit.colorValue,
              habitName: habit.name,
              onPressed: () async {
                final wasDone = habit.isDoneToday;
                final messenger = ScaffoldMessenger.of(context);
                await ref
                    .read(habitsListProvider.notifier)
                    .toggleToday(habit.id);
                if (wasDone) return;
                // Новая серия = серия до вчера + сегодня.
                final award = Award.reachedAt(streak.current + 1);
                if (award != null) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        '${award.emoji} Новая награда «${habit.name}»: '
                        '${award.title}!',
                      ),
                    ),
                  );
                }
              },
            ),
          ),
        );
      },
    );
  }
}

/// Подсказка «не пропускай дважды» под названием привычки.
class _NeverMissTwiceHint extends StatelessWidget {
  const _NeverMissTwiceHint();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 16, color: scheme.error),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              'Вчера пропущено — не пропускай дважды!',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: scheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodaySummary extends ConsumerWidget {
  const _TodaySummary({required this.done, required this.total});

  final int done;
  final int total;

  /// Выбор цветка: нижняя панель с вариантами.
  void _chooseFlower(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final current = ref.watch(flowerProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Выбери свой цветок',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final kind in FlowerKind.values)
                        ChoiceChip(
                          avatar: BloomingFlower(
                            kind: kind,
                            progress: 1,
                            size: 28,
                          ),
                          label: Text(kind.label),
                          selected: kind == current,
                          onSelected: (_) {
                            ref.read(flowerProvider.notifier).choose(kind);
                            Navigator.of(sheetContext).pop();
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final flower = ref.watch(flowerProvider);
    final allDone = total > 0 && done == total;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: allDone ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Tooltip(
            message: 'Выбрать цветок',
            child: InkWell(
              borderRadius: BorderRadius.circular(48),
              onTap: () => _chooseFlower(context, ref),
              child: Ink(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: BloomingFlower(
                    kind: flower,
                    progress: bloomProgress(done, total),
                    size: 104,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  allDone
                      ? 'Все привычки на сегодня выполнены!'
                      : 'Сегодня выполнено $done из $total',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(bloomMessage(done, total), style: textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  '${flower.label} · нажми на цветок, чтобы выбрать другой',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
