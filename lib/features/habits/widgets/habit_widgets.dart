import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/habit.dart';

/// Круглая «аватарка» привычки с первой буквой названия.
/// Обёрнута в Hero: при переходе на экран деталей она «перелетает».
class HabitAvatar extends StatelessWidget {
  const HabitAvatar({super.key, required this.habit, this.radius = 22});

  final Habit habit;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = HabitPalette.schemeFor(
      habit.colorValue,
      Theme.of(context).brightness,
    );
    final letter =
        habit.name.isEmpty ? '?' : habit.name.characters.first.toUpperCase();
    return Hero(
      tag: 'habit-avatar-${habit.id}',
      child: CircleAvatar(
        radius: radius,
        backgroundColor: scheme.primaryContainer,
        child: Text(
          letter,
          style: TextStyle(
            color: scheme.onPrimaryContainer,
            fontSize: radius * 0.9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

/// Кнопка «выполнено сегодня» с анимацией (AnimatedContainer)
/// и описанием для экранного диктора (Semantics).
class CheckButton extends StatelessWidget {
  const CheckButton({
    super.key,
    required this.done,
    required this.colorValue,
    required this.habitName,
    required this.onPressed,
  });

  final bool done;
  final int colorValue;
  final String habitName;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme =
        HabitPalette.schemeFor(colorValue, Theme.of(context).brightness);
    return Semantics(
      button: true,
      checked: done,
      label: done
          ? 'Снять отметку с привычки $habitName'
          : 'Отметить привычку $habitName как выполненную',
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          width: done ? 48 : 44,
          height: done ? 48 : 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? scheme.primary : Colors.transparent,
            border: Border.all(color: scheme.primary, width: 2),
          ),
          child: Icon(
            Icons.check,
            color: done ? scheme.onPrimary : scheme.primary,
          ),
        ),
      ),
    );
  }
}

/// Анимированное кольцо прогресса недели (AnimationController).
class WeeklyProgressRing extends StatefulWidget {
  const WeeklyProgressRing({
    super.key,
    required this.progress,
    required this.caption,
  });

  final double progress;
  final String caption;

  @override
  State<WeeklyProgressRing> createState() => _WeeklyProgressRingState();
}

class _WeeklyProgressRingState extends State<WeeklyProgressRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _animation = _tween(0, widget.progress);
    _controller.forward();
  }

  Animation<double> _tween(double from, double to) =>
      Tween<double>(begin: from, end: to).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );

  @override
  void didUpdateWidget(WeeklyProgressRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _animation = _tween(_animation.value, widget.progress);
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final value = _animation.value;
        return Semantics(
          label: 'Прогресс недели ${(widget.progress * 100).round()} процентов',
          excludeSemantics: true,
          child: SizedBox(
            width: 130,
            height: 130,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: value,
                  strokeWidth: 12,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(value * 100).round()}%',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        widget.caption,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
