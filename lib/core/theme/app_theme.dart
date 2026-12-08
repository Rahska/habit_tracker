import 'package:flutter/material.dart';

/// Material 3 тема приложения. Все цвета берутся из ColorScheme,
/// которую Flutter строит из одного «seed»-цвета.
abstract final class AppTheme {
  static const Color seed = Color(0xFF2E7D6B);

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
    );
  }
}

/// Цвета, которые пользователь выбирает для привычки. Это «seed»-цвета:
/// из каждого строится своя ColorScheme для светлой или тёмной темы.
abstract final class HabitPalette {
  static const List<Color> seeds = [
    Color(0xFF2E7D6B),
    Color(0xFF3F51B5),
    Color(0xFFE65100),
    Color(0xFFC2185B),
    Color(0xFF6A1B9A),
    Color(0xFF0277BD),
    Color(0xFF558B2F),
    Color(0xFF8D6E63),
  ];

  static ColorScheme schemeFor(int colorValue, Brightness brightness) =>
      ColorScheme.fromSeed(seedColor: Color(colorValue), brightness: brightness);
}
