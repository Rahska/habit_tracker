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
  static const _green = Color(0xFF6B8E23);

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final center = Offset(w / 2, w / 2);
    final petal = Color(kind.petalColor);
    final throat = Color(kind.centerColor);
    final n = kind.petals;
    final many = n > 10;

    // Мягкое свечение вокруг раскрытого цветка.
    canvas.drawCircle(
      center,
      w * 0.48 * bloom,
      Paint()..color = petal.withValues(alpha: 0.14 * bloom),
    );

    // Зелёные чашелистики: видны у бутона, у раскрытого цветка прячутся.
    final sepals = 1 - bloom;
    if (sepals > 0.05) {
      for (var i = 0; i < 5; i++) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(2 * math.pi * i / 5 + 0.3);
        canvas.drawPath(
          _petalPath(w * 0.26 * sepals + w * 0.05, w * 0.12, 0, pointed: true),
          Paint()..color = Color.lerp(_green, _black, 0.1)!,
        );
        canvas.restore();
      }
    }

    // Два ряда лепестков. В бутоне они короткие, широкие, закручены
    // спиралью и накрывают друг друга. При раскрытии спираль
    // раскручивается, лепестки вытягиваются — сначала внешний ряд.
    final rows = many
        ? [(0.0, 1.0, true)]
        : [(0.0, 1.0, true), (0.5, 0.88, false)];
    final count = many ? n : (n / 2).ceil();
    for (final (shift, scale, outer) in rows) {
      for (var i = 0; i < count; i++) {
        final order = outer ? i : i + count;
        final delay = order / (count * 2) * 0.5;
        final t = ((bloom - delay) / 0.5).clamp(0.0, 1.0);
        final p = Curves.easeOutBack.transform(t);
        final twist = 0.9 * (1 - p);
        final angle = 2 * math.pi * (i + shift) / count + twist;
        final length = w * scale * _lerp(outer ? 0.2 : 0.16, many ? 0.34 : 0.46, p);
        final width = length *
            _lerp(1.15, many ? 0.3 : (kind.pointed ? 0.46 : 0.68), p);
        final curl = kind.pointed ? 0.18 * p * (i.isEven ? 1 : -1) : 0.0;

        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(angle);
        final path = _petalPath(length, width, curl, pointed: kind.pointed);
        canvas.drawShadow(path, _black.withValues(alpha: 0.5), 1.5 + p, false);
        // В бутоне лепесток плотнее и с зеленцой у основания.
        final base = Color.lerp(
          outer ? Color.lerp(petal, _black, 0.1)! : petal,
          _green,
          0.25 * (1 - p),
        )!;
        canvas.drawPath(
          path,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset.zero,
              Offset(0, -length),
              [
                Color.lerp(throat, _black, 0.3 * p + 0.1)!,
                Color.lerp(base, throat, 0.7 * p)!,
                Color.lerp(base, throat, 0.2)!,
                Color.lerp(base, _white, 0.3)!,
              ],
              const [0.0, 0.25, 0.6, 1.0],
            ),
        );
        // Светлая полоса посередине.
        canvas.drawPath(
          path,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(-width / 2, 0),
              Offset(width / 2, 0),
              [
                _white.withValues(alpha: 0),
                _white.withValues(alpha: 0.35 * p + 0.1),
                _white.withValues(alpha: 0),
              ],
              const [0.25, 0.5, 0.75],
            ),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = Color.lerp(base, _black, 0.3)!.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.007,
        );
        canvas.restore();
      }
    }

    // Тычинки появляются, когда цветок почти раскрылся.
    final stamens = ((bloom - 0.6) / 0.4).clamp(0.0, 1.0);
    if (stamens > 0 && !many) {
      final filament = Paint()
        ..color = Color.lerp(_white, petal, 0.4)!
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.01;
      for (var i = 0; i < 6; i++) {
        final a = -math.pi / 2 + (i - 2.5) * 0.3;
        final len = w * (0.2 + (i == 3 ? 0.05 : 0)) * stamens;
        final dir = Offset(math.cos(a), math.sin(a));
        final end = center + dir * len;
        final control = center + dir * (len * 0.5) + Offset(0, len * 0.15);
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

    // Сердцевина видна только у раскрытого цветка.
    if (bloom > 0.3) {
      canvas.drawCircle(
        center,
        w * (many ? 0.12 : 0.05) * ((bloom - 0.3) / 0.7),
        Paint()
          ..shader = ui.Gradient.radial(
            center,
            w * 0.1,
            [throat, Color.lerp(throat, _black, 0.5)!],
          ),
      );
    }
  }

  /// Лепесток «вверх» от центра: острый (лилия, амариллис) с изгибом
  /// кончика [curl] или круглый (ромашка, сакура, подсолнух).
  Path _petalPath(double length, double width, double curl,
      {required bool pointed}) {
    final gap = length * 0.04;
    if (pointed) {
      return Path()
        ..moveTo(0, -gap)
        ..cubicTo(width * 0.55, -length * 0.2, width * 0.6, -length * 0.65,
            width * curl, -length)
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
