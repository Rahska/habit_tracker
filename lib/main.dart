import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'app.dart';
import 'background/background_tasks.dart';
import 'background/notification_service.dart';
import 'di/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('HabitTracker: main() started');

  final prefs = await SharedPreferences.getInstance();
  debugPrint('HabitTracker: preferences loaded');

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const HabitApp(),
    ),
  );
  debugPrint('HabitTracker: runApp called');

  // Уведомления и WorkManager настраиваем после запуска интерфейса,
  // чтобы ошибка в них не мешала приложению открыться.
  unawaited(_initBackgroundServices());
}

Future<void> _initBackgroundServices() async {
  try {
    await NotificationService.instance.init();
    debugPrint('HabitTracker: notifications ready');
  } catch (e) {
    debugPrint('HabitTracker: notifications init failed: $e');
  }
  try {
    await Workmanager().initialize(callbackDispatcher);
    debugPrint('HabitTracker: workmanager ready');
  } catch (e) {
    debugPrint('HabitTracker: workmanager init failed: $e');
  }
}
