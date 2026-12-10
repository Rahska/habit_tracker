import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/async_value_view.dart';
import '../../domain/habit.dart';
import '../../domain/habit_stats_summary.dart';
import '../habits/habits_notifiers.dart';

/// Экран статистики: выполнение всех привычек за последние 7 дней.
/// Идея «становиться на 1% лучше каждый день» из книги «Атомные привычки».
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Статистика')),
      body: AsyncValueView<List<Habit>>(
        value: habits,
        onRetry: () => ref.invalidate(habitsListProvider),
        isEmpty: (list) => list.isEmpty,
        empty: const EmptyView(
          icon: Icons.bar_chart,
          message: 'Добавь привычки — здесь появится статистика',
        ),
        data: (list) => _StatsBody(habits: list),
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({required this.habits});

  final List<Habit> habits;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final week = lastDaysStats(habits, today);
    final percent = completionPercent(week);
    final textTheme = Theme.of(context).textTheme;

    // Привычка с самой длинной серией за всё время.
    Habit? bestHabit;
    var bestStreak = 0;
    for (final habit in habits) {
      final best = habit.streakAt(today).best;
      if (best > bestStreak) {
        bestStreak = best;
        bestHabit = habit;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Последние 7 дней', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        _WeekChart(stats: week),
        const SizedBox(height: 16),
        Row(
          children: [
            _SummaryCard(
              icon: Icons.percent,
              value: '$percent%',
              label: 'выполнено за неделю',
            ),
            _SummaryCard(
              icon: Icons.local_fire_department_outlined,
              value: '$bestStreak дн.',
              label: bestHabit == null
                  ? 'лучшая серия'
                  : 'лучшая серия: ${bestHabit.name}',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.trending_up,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Маленькие ежедневные улучшения складываются в большой '
                    'результат. Главное — не результат одного дня, а система.',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Столбчатая диаграмма: доля выполненных привычек по дням.
class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.stats});

  final List<DayStat> stats;

  static const _weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
  static const double _maxBarHeight = 140;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final stat in stats)
              Expanded(
                child: Semantics(
                  label: '${_weekdays[stat.day.weekday - 1]}: '
                      'выполнено ${stat.done} из ${stat.total}',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text('${stat.done}/${stat.total}',
                          style: textTheme.labelSmall),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutCubic,
                        width: 22,
                        height: stat.total == 0
                            ? 4
                            : 4 + (_maxBarHeight - 4) * stat.done / stat.total,
                        decoration: BoxDecoration(
                          color: stat.done == stat.total && stat.total > 0
                              ? scheme.primary
                              : scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(_weekdays[stat.day.weekday - 1],
                          style: textTheme.labelMedium),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 4),
              Text(value, style: textTheme.titleLarge),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
