import 'dart:math' as math;
import 'dart:ui' as ui;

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
        duration: const Duration(milliseconds: 1600),
        curve: Curves.easeInOut,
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
    final petalColor = Color(kind.petalColor);
    final centerColor = Color(kind.centerColor);

    // Стебель и листик.
    final stem = Paint()
      ..color = const Color(0xFF4CAF50)
      ..strokeWidth = w * 0.045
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

    // Мягкое свечение вокруг раскрытого цветка.
    canvas.drawCircle(
      center,
      w * 0.44 * bloom,
      Paint()..color = petalColor.withValues(alpha: 0.16 * bloom),
    );

    // Лепестки раскрываются по очереди: у каждого свой «момент» (stagger),
    // и каждый немного пружинит (easeOutBack), как в замедленной съёмке.
    final n = kind.petals;
    final many = n > 10;
    for (var i = 0; i < n; i++) {
      final delay = i / n * 0.5;
      final t = ((bloom - delay) / 0.5).clamp(0.0, 1.0);
      final p = Curves.easeOutBack.transform(t);
      final openAngle = 2 * math.pi * i / n - math.pi / 2;
      final budAngle = -math.pi / 2 + (i / n - 0.5) * 0.7;
      final angle = budAngle + (openAngle - budAngle) * p;
      final length = w * (many ? 0.12 + 0.2 * p : 0.14 + 0.28 * p);
      final width = length * (many ? 0.3 : (kind.pointed ? 0.5 : 0.7));

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle + math.pi / 2);
      final path = _petalPath(length, width);
      // Цвет от тёмной середины к светлому кончику.
      final fill = Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, -length),
          [Color.lerp(petalColor, centerColor, 0.55)!, petalColor],
        );
      canvas.drawPath(path, fill);
      canvas.drawPath(
        path,
        Paint()
          ..color = Color.lerp(petalColor, const Color(0xFF000000), 0.3)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.01,
      );
      // Прожилка посередине лепестка.
      canvas.drawLine(
        Offset(0, -length * 0.1),
        Offset(0, -length * 0.7),
        Paint()
          ..color = centerColor.withValues(alpha: 0.35)
          ..strokeWidth = w * 0.008,
      );
      canvas.restore();
    }

    // Тычинки появляются, когда цветок почти раскрылся.
    final stamens = ((bloom - 0.6) / 0.4).clamp(0.0, 1.0);
    if (stamens > 0 && !many) {
      final line = Paint()
        ..color = const Color(0xFFE8D27A)
        ..strokeWidth = w * 0.01;
      for (var i = 0; i < 5; i++) {
        final a = -math.pi / 2 + (i - 2) * 0.35;
        final end = center + Offset(math.cos(a), math.sin(a)) * (w * 0.2 * stamens);
        canvas.drawLine(center, end, line);
        canvas.drawCircle(end, w * 0.018, Paint()..color = const Color(0xFFC9A227));
      }
    }

    // Серединка; у бутона — зелёная чашечка.
    canvas.drawCircle(
      center,
      w * (many ? 0.05 + 0.08 * bloom : 0.04 + 0.04 * bloom),
      Paint()
        ..color = Color.lerp(const Color(0xFF66BB6A), centerColor, bloom)!,
    );
  }

  /// Лепесток «вверх» от центра: острый (лилия) или круглый.
  Path _petalPath(double length, double width) {
    final gap = length * 0.08;
    if (kind.pointed) {
      return Path()
        ..moveTo(0, -gap)
        ..quadraticBezierTo(width, -length * 0.45, 0, -length)
        ..quadraticBezierTo(-width, -length * 0.45, 0, -gap)
        ..close();
    }
    return Path()
      ..addOval(Rect.fromCenter(
        center: Offset(0, -length / 2 - gap / 2),
        width: width,
        height: length,
      ));
  }

  @override
  bool shouldRepaint(_FlowerPainter old) =>
      old.bloom != bloom || old.kind != kind;
}
