# Трекер привычек (Habit Tracker)

Финальный проект курса **Android Development**. Трек: **Flutter (Dart)**.

Приложение помогает формировать полезные привычки. Пользователь создаёт привычки
(например, «Пить 2 литра воды»), ставит цель на неделю и каждый день отмечает
выполнение. Приложение считает серии дней подряд и показывает прогресс недели
и историю за 28 дней. На отдельной вкладке есть мотивационные цитаты из REST API,
которые сохраняются в базе и доступны без интернета. Фоновая задача WorkManager
обновляет цитаты и напоминает уведомлением о невыполненных привычках.

## Почему Flutter

Flutter — стек, который мы использовали на занятиях: лабораторные и код-ревью
шли на нём. Один язык (Dart), горячая перезагрузка (hot reload) и Riverpod для
состояния и DI позволяют быстро собрать приложение со всеми слоями.

## Скриншоты

| Светлая тема | Тёмная тема |
|---|---|
| <img src="docs/screenshots/light.png" width="270"> | <img src="docs/screenshots/dark.png" width="270"> |
| <img src="docs/screenshots/light_stats.png" width="270"> | <img src="docs/screenshots/dark_stats.png" width="270"> |

## Запуск

Требуется Flutter 3.35+ (Dart 3.8+) и Android-эмулятор или телефон.

```powershell
git clone https://github.com/Rahska/habit_tracker.git
cd habit_tracker
powershell -ExecutionPolicy Bypass -File setup.ps1   # первая настройка
flutter run
```

Проверки:

```powershell
flutter analyze   # 0 issues
flutter test      # unit- и widget-тесты
```

На Windows всё это делает один файл **`TESTS.bat`** (двойной клик): пакеты,
генерация кода, `flutter analyze`, `flutter test`, сборка `HabitTracker.apk`
для телефона. Результат пишется в `test_log.txt`.

## API

[DummyJSON Quotes](https://dummyjson.com/docs/quotes) — `GET https://dummyjson.com/quotes?limit=30&skip=0`.
Ключ API не нужен. Картинки-обложки привычек загружаются с `picsum.photos`
через `cached_network_image`.

## Архитектура

```
UI (виджеты)  ->  State holder (Riverpod Notifier)  ->  Repository  ->  drift (SQLite) / dio + retrofit
      ^                                                                           |
      +------------------ Stream (реактивные обновления) <------------------------+
```

```
lib/
  core/        тема, роутер, общие виджеты, утилиты
  data/        local (drift), remote (retrofit), repositories
  domain/      модели предметной области (Habit, Quote, SaveResult)
  di/          провайдеры Riverpod — граф зависимостей
  background/  WorkManager и уведомления
  features/    экраны: habits, quotes, settings
test/
  unit/        тесты state holder'ов и репозиториев (с фейками)
  widget_test.dart   UI-тесты
```

## Где выполнено каждое требование

| # | Требование | Файл(ы) |
|---|---|---|
| 1 | Экраны (≥4): список, детали, форма | `features/habits/habits_list_screen.dart`, `habit_detail_screen.dart`, `habit_form_screen.dart`, `features/stats/stats_screen.dart`, `features/quotes/quotes_screen.dart`, `features/settings/settings_screen.dart` |
| 2 | Lazy list / grid с реальными данными | `ListView.builder` в `habits_list_screen.dart` и `quotes_screen.dart`; `GridView.builder` в `habit_detail_screen.dart` |
| 3 | Material 3, своя схема, светлая и тёмная тема | `core/theme/app_theme.dart`, `app.dart` |
| 4 | Анимация | `AnimatedContainer` (`habits/widgets/habit_widgets.dart`, `habits_list_screen.dart`), `AnimationController` (`WeeklyProgressRing`), `Hero` (`HabitAvatar`) |
| 5 | Доступность | `Semantics` в `habit_widgets.dart`, `habit_detail_screen.dart`, `habit_form_screen.dart` |
| 6 | Жизненный цикл | `initState`/`dispose` + `AppLifecycleListener` в `habits_list_screen.dart` и `quotes_screen.dart`; состояние в Riverpod переживает поворот |
| 7 | State holder (Notifier) | `features/habits/habits_notifiers.dart`, `features/quotes/quotes_notifier.dart`, `features/settings/settings_notifiers.dart` |
| 8 | Навигация: вкладки + маршрут с аргументом | `core/router/app_router.dart` (`StatefulShellRoute`, `/habits/:id`) |
| 9 | Async UI: загрузка / ошибка с повтором / пусто / данные | `core/widgets/async_value_view.dart` |
| 10 | REST API через retrofit, типизированные модели | `data/remote/quotes_api.dart`, `data/remote/quote_dto.dart` |
| 11 | Репозитории + DI | `data/repositories/*`, `di/providers.dart` |
| 12 | drift (3 таблицы, `watch()`, миграции v1 → v2 → v3), ключ–значение, офлайн | `data/local/app_database.dart`, `data/repositories/settings_repository.dart` |
| 13 | Фоновая работа + уведомление + разрешение Android 13+ | `background/background_tasks.dart`, `background/notification_service.dart`, `features/settings/settings_notifiers.dart` |
| — | Тесты (≥5 unit, ≥3 UI) | `test/unit/*` (27 unit), `test/widget_test.dart` (5 UI) |
| — | Статический анализ | `analysis_options.yaml` (`flutter_lints`) |

## Идеи из книг

Функции приложения опираются на две известные книги о привычках:

| Идея | Книга | Как сделано в приложении |
|---|---|---|
| «Не пропускай дважды»: один пропуск — случайность, два подряд — начало новой привычки | James Clear, *Atomic Habits* | Если ежедневная привычка вчера пропущена, на карточке и экране деталей появляется предупреждение (`HabitStats.needsAttentionOn` в `domain/habit.dart`) |
| Трекер привычек и серии — «не разрывай цепочку» | James Clear, *Atomic Habits* | Галочка выполнения, текущая и лучшая серия, история за 28 дней |
| Связка привычек (habit stacking): новая привычка выполняется после уже существующей | James Clear, *Atomic Habits* | Поле «После чего?» в форме, показывается на карточке и экране привычки (колонка `anchor`, миграция схемы v2 → v3) |
| Правило двух минут: начать с очень маленькой версии привычки | James Clear, *Atomic Habits* | Поле «Минимальная версия» (колонка `minimal_version`) |
| Утренний ритуал SAVERS: Silence, Affirmations, Visualization, Exercise, Reading, Scribing | Hal Elrod, *The Miracle Morning* | Кнопка ☀ «Утренний набор» добавляет шесть привычек одним нажатием (`domain/habit_templates.dart`, `HabitsListNotifier.addMorningSet`) |

## Дополнительные баллы

- **Всегда на виду** (правило «сделай это очевидным» из «Атомных привычек»):
  - виджет «Привычки на сегодня» на главном экране Android — Kotlin `HabitsWidgetProvider.kt`, данные из Flutter через platform channel `habit_tracker/home_widget` (`lib/background/today_publisher.dart`, `MainActivity.kt`). Новый день виджет замечает сам, даже если приложение закрыто;
  - постоянное уведомление со списком на экране блокировки (`NotificationService.showTodayList`), включается в настройках;
  - кнопка «Добавить виджет на главный экран» в настройках (`requestPinAppWidget`);
  - привычку можно отметить прямо в виджете, нажав на строку. Отметка сохраняется в Kotlin и при открытии приложения переносится в базу (`habitsToToggle` в `domain/today_summary.dart`).
- **Напоминание в своё время для каждой привычки**: на экране деталей выбирается время (`showTimePicker`), каждый день приходит уведомление (`zonedSchedule`, переживает перезагрузку телефона). Время хранится в shared_preferences (`HabitRemindersNotifier`).
- **Награды за серии** 🥉 3 · 🥈 7 · 🥇 21 · 🏆 66 дней подряд (`domain/awards.dart`, enhanced enum): на экране деталей и всплывающее сообщение, когда награда получена.
- **Своя иконка приложения**: зелёный квадрат с галочкой и кольцом прогресса (`android/app/src/main/res/mipmap-*/ic_launcher.png`).
- **Адаптивный интерфейс**: на узком экране — нижняя панель `NavigationBar`, на широком (планшет, горизонтальный режим, ширина ≥ 600) — боковая `NavigationRail` (`core/router/app_router.dart`).

- **Offline-first синхронизация**: экран цитат читает только из базы, обновление
  скачивает данные из API и делает upsert (`data/repositories/quotes_repository.dart`).
- **Периодическая фоновая задача с ограничениями** (только с сетью и не на разряженной
  батарее) и её отмена из настроек (`background/background_tasks.dart`, `settings_screen.dart`).
