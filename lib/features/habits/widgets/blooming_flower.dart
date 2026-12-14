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
        duration: const Duration(milliseconds: 2400),
        curve: Curves.easeInOutCubic,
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

  static const _white = Color(0xFFFFFFFF);
  static const _black = Color(0xFF000000);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final center = Offset(w / 2, w * 0.42);
    final petal = Color(kind.petalColor);
    final throat = Color(kind.centerColor);

    _paintStem(canvas, w, center);

    // Мягкое свечение вокруг раскрытого цветка.
    canvas.drawCircle(
      center,
      w * 0.46 * bloom,
      Paint()..color = petal.withValues(alpha: 0.14 * bloom),
    );

    final n = kind.petals;
    final many = n > 10;
    // Два ряда лепестков, как у настоящего цветка: задний ряд чуть темнее
    // и раскрывается первым, передний — следом.
    final rows = many ? [(0.0, 1.0, false)] : [(0.0, 1.06, true), (0.5, 0.96, false)];
    for (final (shift, scale, back) in rows) {
      final count = many ? n : (n / 2).ceil();
      for (var i = 0; i < count; i++) {
        final order = back ? i : i + count;
        final delay = order / (count * 2) * 0.55;
        final t = ((bloom - delay) / 0.45).clamp(0.0, 1.0);
        final p = Curves.easeOutBack.transform(t);
        final openAngle = 2 * math.pi * (i + shift) / count - math.pi / 2;
        final budAngle = -math.pi / 2 + ((i + shift) / count - 0.5) * 0.5;
        final angle = budAngle + (openAngle - budAngle) * p;
        final length =
            w * scale * (many ? 0.12 + 0.2 * p : 0.15 + 0.29 * p);
        final width = length * (many ? 0.3 : (kind.pointed ? 0.46 : 0.68));
        // Кончик лепестка загибается наружу по мере раскрытия.
        final curl = kind.pointed ? 0.18 * p * (i.isEven ? 1 : -1) : 0.0;

        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(angle + math.pi / 2);
        final path = _petalPath(length, width, curl);
        if (!back) {
          canvas.drawShadow(path, _black.withValues(alpha: 0.5), 2, false);
        }
        final base = back ? Color.lerp(petal, _black, 0.12)! : petal;
        canvas.drawPath(
          path,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset.zero,
              Offset(0, -length),
              [
                Color.lerp(throat, _black, 0.25)!,
                throat,
                Color.lerp(base, throat, 0.25)!,
                Color.lerp(base, _white, 0.35)!,
              ],
              const [0.0, 0.22, 0.6, 1.0],
            ),
        );
        // Светлая полоса посередине (как у амариллиса).
        canvas.drawPath(
          path,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(-width / 2, 0),
              Offset(width / 2, 0),
              [
                _white.withValues(alpha: 0),
                _white.withValues(alpha: 0.45),
                _white.withValues(alpha: 0),
              ],
              const [0.25, 0.5, 0.75],
            ),
        );
        // Тонкий край.
        canvas.drawPath(
          path,
          Paint()
            ..color = Color.lerp(base, _black, 0.25)!.withValues(alpha: 0.6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.007,
        );
        canvas.restore();
      }
    }

    // Длинные тычинки, загнутые вверх, появляются в самом конце.
    final stamens = ((bloom - 0.55) / 0.45).clamp(0.0, 1.0);
    if (stamens > 0 && !many) {
      final filament = Paint()
        ..color = Color.lerp(_white, petal, 0.4)!
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.01;
      for (var i = 0; i < 6; i++) {
        final a = -math.pi / 2 + (i - 2.5) * 0.28;
        final len = w * (0.22 + (i == 3 ? 0.05 : 0)) * stamens;
        final end = center + Offset(math.cos(a), math.sin(a)) * len;
        final control = center +
            Offset(math.cos(a), math.sin(a)) * len * 0.5 +
            Offset(0, len * 0.15);
        canvas.drawPath(
          Path()
            ..moveTo(center.dx, center.dy)
            ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy),
          filament,
        );
        canvas.drawOval(
          Rect.fromCenter(center: end, width: w * 0.045, height: w * 0.022),
          Paint()..color = const Color(0xFFB8862B),
        );
      }
    }

    // Серединка; у бутона — зелёная чашечка.
    canvas.drawCircle(
      center,
      w * (many ? 0.05 + 0.08 * bloom : 0.035 + 0.025 * bloom),
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          w * 0.08,
          [
            Color.lerp(const Color(0xFF7CB342), throat, bloom)!,
            Color.lerp(const Color(0xFF33691E), _black, bloom * 0.5)!,
          ],
        ),
    );
  }

  void _paintStem(Canvas canvas, double w, Offset center) {
    final stem = Paint()
      ..shader = ui.Gradient.linear(
        Offset(w * 0.47, 0),
        Offset(w * 0.53, 0),
        const [Color(0xFF7CB342), Color(0xFF33691E)],
      )
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, Offset(w / 2, w * 0.98), stem);
    canvas.save();
    canvas.translate(w / 2, w * 0.8);
    canvas.rotate(-0.6);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(w * 0.1, -w * 0.07, w * 0.22, 0)
        ..quadraticBezierTo(w * 0.1, w * 0.05, 0, 0),
      Paint()..color = const Color(0xFF558B2F),
    );
    canvas.restore();
  }

  /// Лепесток «вверх» от центра. Острый (лилия, амариллис) — с изгибом
  /// кончика [curl]; круглый — для ромашки, сакуры, подсолнуха.
  Path _petalPath(double length, double width, double curl) {
    final gap = length * 0.06;
    if (kind.pointed) {
      final tip = Offset(width * curl, -length);
      return Path()
        ..moveTo(0, -gap)
        ..cubicTo(width * 0.55, -length * 0.2, width * 0.6, -length * 0.65,
            tip.dx, tip.dy)
        ..cubicTo(-width * 0.6, -length * 0.65, -width * 0.55, -length * 0.2,
            0, -gap)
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
