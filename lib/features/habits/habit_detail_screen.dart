import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/async_value_view.dart';
import '../../domain/awards.dart';
import '../../domain/habit.dart';
import 'habits_notifiers.dart';
import 'widgets/habit_widgets.dart';

/// Экран 2: детали привычки. Маршрут с аргументом: /habits/:id
class HabitDetailScreen extends ConsumerWidget {
  const HabitDetailScreen({super.key, required this.habitId});

  final int habitId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить привычку?'),
        content: const Text('Вся история отметок тоже будет удалена.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(habitsListProvider.notifier).delete(habitId);
    if (context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habit = ref.watch(habitDetailProvider(habitId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Привычка'),
        actions: [
          IconButton(
            tooltip: 'Редактировать',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/habits/$habitId/edit'),
          ),
          IconButton(
            tooltip: 'Удалить',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      body: AsyncValueView<Habit?>(
        value: habit,
        onRetry: () => ref.invalidate(habitDetailProvider(habitId)),
        isEmpty: (h) => h == null,
        empty: const EmptyView(message: 'Привычка не найдена'),
        data: (h) => _DetailBody(habit: h!),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final today = DateTime.now();
    final streak = habit.streakAt(today);
    final done = habit.isDoneToday;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        // Картинка из сети с кэшем, заглушкой при загрузке и при ошибке.
        CachedNetworkImage(
          imageUrl: habit.coverImageUrl,
          height: 180,
          width: double.infinity,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            height: 180,
            color: scheme.surfaceContainerHighest,
            alignment: Alignment.center,
            child: const CircularProgressIndicator(),
          ),
          errorWidget: (context, url, error) => Container(
            height: 180,
            color: scheme.surfaceContainerHighest,
            alignment: Alignment.center,
            child: Icon(Icons.image_not_supported_outlined,
                size: 48, color: scheme.onSurfaceVariant),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              HabitAvatar(habit: habit, radius: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(habit.name, style: textTheme.headlineSmall),
                    if (habit.description.isNotEmpty)
                      Text(habit.description, style: textTheme.bodyMedium),
                    if (habit.anchor.isNotEmpty)
                      _InfoLine(
                        icon: Icons.link,
                        text: '${habit.anchor} → ${habit.name}',
                      ),
                    if (habit.minimalVersion.isNotEmpty)
                      _InfoLine(
                        icon: Icons.timer_outlined,
                        text: 'Минимум: ${habit.minimalVersion}',
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (habit.needsAttentionOn(today))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Card(
              color: scheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: scheme.onErrorContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Вчера привычка пропущена. Один пропуск — случайность, '
                        'два подряд — начало новой привычки. Отметь её сегодня!',
                        style: textTheme.bodyMedium
                            ?.copyWith(color: scheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Center(
          child: WeeklyProgressRing(
            progress: habit.weeklyProgress(today),
            caption: '${habit.doneInWeekOf(today)} из ${habit.targetPerWeek}',
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _StatCard(label: 'Текущая серия', value: '${streak.current} дн.'),
              _StatCard(label: 'Лучшая серия', value: '${streak.best} дн.'),
              _StatCard(label: 'Всего', value: '${habit.completedDays.length}'),
            ],
          ),
        ),
        _ReminderTile(habit: habit),
        _AwardsRow(bestStreak: streak.best),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text('Последние 28 дней', style: textTheme.titleMedium),
        ),
        _HistoryGrid(habit: habit, today: today),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: () =>
                ref.read(habitsListProvider.notifier).toggleToday(habit.id),
            icon: Icon(done ? Icons.undo : Icons.check),
            label: Text(done ? 'Снять отметку за сегодня' : 'Выполнено сегодня'),
          ),
        ),
      ],
    );
  }
}

/// Напоминание в своё время: нажми — выбери время, крестик — выключить.
class _ReminderTile extends ConsumerWidget {
  const _ReminderTile({required this.habit});

  final Habit habit;

  Future<void> _pickTime(BuildContext context, WidgetRef ref, int? current) async {
    final picked = await showTimePicker(
      context: context,
      helpText: 'Во сколько напомнить?',
      initialTime: current == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    final ok = await ref
        .read(habitRemindersProvider.notifier)
        .set(habit, picked.hour * 60 + picked.minute);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Буду напоминать каждый день в ${formatMinutes(picked.hour * 60 + picked.minute)}'
              : 'Нет разрешения на уведомления',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minutes = ref.watch(habitRemindersProvider)[habit.id];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        child: ListTile(
          leading: Icon(
            minutes == null
                ? Icons.notifications_none
                : Icons.notifications_active,
          ),
          title: const Text('Напоминание'),
          subtitle: Text(
            minutes == null
                ? 'Выключено. Нажми, чтобы выбрать время'
                : 'Каждый день в ${formatMinutes(minutes)}',
          ),
          onTap: () => _pickTime(context, ref, minutes),
          trailing: minutes == null
              ? null
              : IconButton(
                  tooltip: 'Выключить напоминание',
                  icon: const Icon(Icons.close),
                  onPressed: () =>
                      ref.read(habitRemindersProvider.notifier).clear(habit.id),
                ),
        ),
      ),
    );
  }
}

/// Награды за серии: полученные — яркие, остальные — бледные.
class _AwardsRow extends StatelessWidget {
  const _AwardsRow({required this.bestStreak});

  final int bestStreak;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final earned = Award.earned(bestStreak);
    final next = Award.next(bestStreak);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Награды', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final award in Award.values)
                Expanded(
                  child: Semantics(
                    label: '${award.title}: '
                        '${earned.contains(award) ? 'получена' : 'ещё нет'}',
                    excludeSemantics: true,
                    child: Tooltip(
                      message: award.title,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 400),
                        opacity: earned.contains(award) ? 1 : 0.25,
                        child: Column(
                          children: [
                            Text(award.emoji,
                                style: const TextStyle(fontSize: 32)),
                            Text('${award.days} дн.',
                                style: textTheme.labelSmall),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            next == null
                ? 'Все награды собраны — привычка сформирована!'
                : 'До награды ${next.emoji}: ещё ${next.days - bestStreak} дн. подряд',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Строка с иконкой: связка привычек или минимальная версия.
class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Text(value, style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(label, style: textTheme.bodySmall, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

/// Сетка за последние 4 недели (GridView.builder).
class _HistoryGrid extends StatelessWidget {
  const _HistoryGrid({required this.habit, required this.today});

  final Habit habit;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final scheme =
        HabitPalette.schemeFor(habit.colorValue, Theme.of(context).brightness);
    final first = today.dateOnly.addDays(-27);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
      ),
      itemCount: 28,
      itemBuilder: (context, index) {
        final day = first.addDays(index);
        final done = habit.isDoneOn(day);
        return Semantics(
          label: '${day.day}.${day.month}: ${done ? 'выполнено' : 'не выполнено'}',
          excludeSemantics: true,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done ? scheme.primary : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
              border: day.isSameDay(today)
                  ? Border.all(color: scheme.tertiary, width: 2)
                  : null,
            ),
            child: Text(
              '${day.day}',
              style: TextStyle(
                color: done ? scheme.onPrimary : scheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      },
    );
  }
}
