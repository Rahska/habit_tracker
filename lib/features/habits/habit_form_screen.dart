import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/habit.dart';
import '../../domain/save_result.dart';
import 'habits_notifiers.dart';

/// Экран 3: форма создания (habitId == null) или редактирования привычки.
class HabitFormScreen extends ConsumerStatefulWidget {
  const HabitFormScreen({super.key, this.habitId});

  final int? habitId;

  @override
  ConsumerState<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends ConsumerState<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _anchorController = TextEditingController();
  final _minimalController = TextEditingController();
  int _colorValue = HabitPalette.seeds.first.toARGB32();
  int _targetPerWeek = 7;
  bool _prefilled = false;

  bool get _isEdit => widget.habitId != null;

  @override
  void dispose() {
    // Контроллеры обязательно освобождаем, иначе утечка памяти.
    _nameController.dispose();
    _descriptionController.dispose();
    _anchorController.dispose();
    _minimalController.dispose();
    super.dispose();
  }

  void _prefill(Habit habit) {
    _nameController.text = habit.name;
    _descriptionController.text = habit.description;
    _anchorController.text = habit.anchor;
    _minimalController.text = habit.minimalVersion;
    _colorValue = habit.colorValue;
    _targetPerWeek = habit.targetPerWeek;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final draft = HabitDraft(
      name: _nameController.text,
      description: _descriptionController.text,
      colorValue: _colorValue,
      targetPerWeek: _targetPerWeek,
      anchor: _anchorController.text,
      minimalVersion: _minimalController.text,
    );
    final result = await ref
        .read(habitFormProvider.notifier)
        .save(draft: draft, habitId: widget.habitId);
    if (!mounted) return;
    switch (result) {
      case SaveSuccess():
        context.pop();
      case SaveFailure(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? 'Редактировать' : 'Новая привычка';

    // В режиме редактирования один раз заполняем поля из базы.
    if (_isEdit && !_prefilled) {
      final existing = ref.watch(habitDetailProvider(widget.habitId!));
      if (existing.isLoading && !existing.hasValue) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      final habit = existing.hasValue ? existing.requireValue : null;
      if (habit != null) _prefill(habit);
      _prefilled = true;
    }

    final isSaving = ref.watch(habitFormProvider).isSaving;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('habit_name_field'),
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Название',
                hintText: 'Например: Пить 2 литра воды',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Введите название'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Описание (необязательно)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            // Связка привычек: новая привычка «цепляется» за уже существующую.
            TextFormField(
              key: const Key('habit_anchor_field'),
              controller: _anchorController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'После чего? (связка привычек)',
                hintText: 'Например: после утреннего кофе',
                prefixIcon: Icon(Icons.link),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            // Правило двух минут: маленькая версия привычки на плохой день.
            TextFormField(
              key: const Key('habit_minimal_field'),
              controller: _minimalController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Минимальная версия (правило 2 минут)',
                hintText: 'Например: прочитать 1 страницу',
                prefixIcon: Icon(Icons.timer_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            Text('Цвет', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (index, seed) in HabitPalette.seeds.indexed)
                  _ColorDot(
                    colorValue: seed.toARGB32(),
                    index: index + 1,
                    selected: seed.toARGB32() == _colorValue,
                    onTap: () =>
                        setState(() => _colorValue = seed.toARGB32()),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Цель: $_targetPerWeek раз в неделю',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Slider(
              value: _targetPerWeek.toDouble(),
              min: 1,
              max: 7,
              divisions: 6,
              label: '$_targetPerWeek',
              semanticFormatterCallback: (v) => '${v.round()} раз в неделю',
              onChanged: (v) => setState(() => _targetPerWeek = v.round()),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('save_habit_button'),
              onPressed: isSaving ? null : _save,
              icon: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.colorValue,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final int colorValue;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme =
        HabitPalette.schemeFor(colorValue, Theme.of(context).brightness);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Цвет $index',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: scheme.primary,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent,
              width: 3,
            ),
          ),
          child: selected ? Icon(Icons.check, color: scheme.onPrimary) : null,
        ),
      ),
    );
  }
}
