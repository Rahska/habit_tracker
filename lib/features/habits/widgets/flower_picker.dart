import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/flower.dart';
import '../../settings/settings_notifiers.dart';
import 'blooming_flower.dart';

/// Выбор своего цветка. При первом запуске окно нельзя закрыть,
/// пока цветок не выбран.
Future<void> showFlowerPicker(BuildContext context, {bool firstTime = false}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: !firstTime,
    enableDrag: !firstTime,
    showDragHandle: !firstTime,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final current = ref.watch(flowerProvider);
        final textTheme = Theme.of(context).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  firstTime ? 'Выбери свой цветок 🌱' : 'Мой цветок',
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Он будет вместо галочки: выполнила привычку — цветок раскрылся',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final kind in FlowerKind.values)
                      _FlowerOption(
                        kind: kind,
                        selected: kind == current && !firstTime,
                        onTap: () async {
                          await ref.read(flowerProvider.notifier).choose(kind);
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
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

class _FlowerOption extends StatelessWidget {
  const _FlowerOption({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final FlowerKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Выбрать цветок ${kind.label}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 100,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primaryContainer
                : scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? scheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              BloomingFlower(kind: kind, progress: 1, size: 64),
              const SizedBox(height: 4),
              Text(kind.label),
            ],
          ),
        ),
      ),
    );
  }
}
