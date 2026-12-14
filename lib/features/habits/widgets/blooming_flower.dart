import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/flower.dart';

/// Цветок, который раскрывается по мере выполнения привычек.
/// [progress]: 0 — бутон, 1 — раскрыт. Изменение плавно анимируется.
class BloomingFlower extends StatelessWidget {
  const BloomingFlower({
    super.key,
    required this.kind,
    required this.progress,
    this.size = 96,
  });

  final FlowerKind kind;
  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${kind.label}: раскрыт на ${(progress * 100).round()} процентов',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutBack,
        builder: (context, value, _) => CustomPaint(
          size: Size.square(size),
          painter: _FlowerPainter(kind: kind, bloom: value.clamp(0, 1)),
        ),
      ),
    );
  }
}

/// Кнопка «выполнено» в виде цветка: бутон — не сделано,
/// раскрытый цветок — сделано. Заменяет обычную галочку.
class FlowerCheckButton extends StatelessWidget {
  const FlowerCheckButton({
    super.key,
    required this.kind,
    required this.done,
    required this.colorValue,
    required this.habitName,
    required this.onPressed,
  });

  final FlowerKind kind;
  final bool done;
  final int colorValue;
  final String habitName;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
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
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: BloomingFlower(kind: kind, progress: done ? 1 : 0, size: 52),
        ),
      ),
    );
  }
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter({required this.kind, required this.bloom});

  final FlowerKind kind;
  final double bloom;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final center = Offset(w / 2, w * 0.42);

    // Стебель и листик.
    final stem = Paint()
      ..color = const Color(0xFF4CAF50)
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, Offset(w / 2, w * 0.98), stem);
    canvas.save();
    canvas.translate(w / 2, w * 0.8);
    canvas.rotate(-0.6);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.1, 0), width: w * 0.22, height: w * 0.09),
      Paint()..color = const Color(0xFF66BB6A),
    );
    canvas.restore();

    // Лепестки: в бутоне собраны вверх и маленькие, потом расходятся по кругу.
    // Мягкое свечение вокруг раскрытого цветка.
    canvas.drawCircle(
      center,
      w * 0.42 * bloom,
      Paint()..color = Color(kind.petalColor).withValues(alpha: 0.18 * bloom),
    );

    final petalColor = Color(kind.petalColor);
    final petalPaint = Paint()..color = petalColor;
    final outline = Paint()
      ..color = Color.lerp(petalColor, const Color(0xFF000000), 0.35)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.012;
    final length = w * (0.14 + 0.24 * bloom);
    final width = length * (kind.petals > 10 ? 0.34 : 0.62);
    for (var i = 0; i < kind.petals; i++) {
      final openAngle = 2 * math.pi * i / kind.petals - math.pi / 2;
      final budAngle = -math.pi / 2 + (i / kind.petals - 0.5) * 0.9;
      final angle = budAngle + (openAngle - budAngle) * bloom;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle + math.pi / 2);
      final rect = Rect.fromCenter(
        center: Offset(0, -length / 2 - w * 0.03),
        width: width,
        height: length,
      );
      canvas.drawOval(rect, petalPaint);
      canvas.drawOval(rect, outline);
      canvas.restore();
    }

    // Серединка растёт вместе с цветком; у бутона — зелёная чашечка.
    canvas.drawCircle(
      center,
      w * (0.05 + 0.07 * bloom),
      Paint()
        ..color = Color.lerp(
          const Color(0xFF66BB6A),
          Color(kind.centerColor),
          bloom,
        )!,
    );
  }

  @override
  bool shouldRepaint(_FlowerPainter old) =>
      old.bloom != bloom || old.kind != kind;
}
