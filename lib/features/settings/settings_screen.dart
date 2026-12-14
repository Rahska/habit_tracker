import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../habits/widgets/blooming_flower.dart';
import '../habits/widgets/flower_picker.dart';
import 'settings_notifiers.dart';

/// Экран настроек: тема, «на виду» (виджет и экран блокировки),
/// фоновые напоминания.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final remindersOn = ref.watch(remindersProvider);
    final lockScreenOn = ref.watch(lockScreenListProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Тема', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto),
                label: Text('Система'),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode),
                label: Text('Светлая'),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode),
                label: Text('Тёмная'),
              ),
            ],
            selected: {themeMode},
            onSelectionChanged: (selection) =>
                ref.read(themeModeProvider.notifier).setMode(selection.first),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: BloomingFlower(
              kind: ref.watch(flowerProvider),
              progress: 1,
              size: 40,
            ),
            title: const Text('Мой цветок'),
            subtitle: Text(
              '${ref.watch(flowerProvider).label} — нажми, чтобы выбрать другой',
            ),
            onTap: () => showFlowerPicker(context),
          ),
          const SizedBox(height: 8),
          Text('Всегда на виду', style: textTheme.titleMedium),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.lock_outline),
            title: const Text('Список на экране блокировки'),
            subtitle: const Text(
              'Постоянное уведомление с привычками на сегодня. '
              'Видно, даже когда телефон заблокирован',
            ),
            value: lockScreenOn,
            onChanged: (value) async {
              final ok = await ref
                  .read(lockScreenListProvider.notifier)
                  .setEnabled(value);
              if (!ok && context.mounted) {
                _snack(context, 'Нет разрешения на уведомления');
              }
            },
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.widgets_outlined),
            label: const Text('Добавить виджет на главный экран'),
            onPressed: () async {
              final ok = await ref.read(todayPublisherProvider).pinWidget();
              if (!context.mounted) return;
              _snack(
                context,
                ok
                    ? 'Подтверди добавление виджета в окне телефона'
                    : 'Зажми пустое место на главном экране → Виджеты → Habit Tracker',
              );
            },
          ),
          const SizedBox(height: 24),
          Text('Напоминания', style: textTheme.titleMedium),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Фоновые напоминания'),
            subtitle: const Text(
              'Каждые 4 часа (при наличии сети и заряда) обновляет цитаты '
              'и напоминает о невыполненных привычках',
            ),
            value: remindersOn,
            onChanged: (value) async {
              final ok =
                  await ref.read(remindersProvider.notifier).setEnabled(value);
              if (!ok && context.mounted) {
                _snack(context, 'Нет разрешения на уведомления');
              }
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('Проверить сейчас'),
            onPressed: () async {
              final ok = await ref.read(remindersProvider.notifier).runNow();
              if (!context.mounted) return;
              _snack(
                context,
                ok
                    ? 'Фоновая задача запущена. Уведомление придёт через несколько секунд, если есть невыполненные привычки.'
                    : 'Нет разрешения на уведомления',
              );
            },
          ),
          const SizedBox(height: 32),
          Text(
            'Трекер привычек · Flutter · финальный проект',
            style: textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
