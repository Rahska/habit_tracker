import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/habits/habit_detail_screen.dart';
import '../../features/habits/habit_form_screen.dart';
import '../../features/habits/habits_list_screen.dart';
import '../../features/quotes/quotes_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/stats/stats_screen.dart';

/// Маршруты приложения:
///   /habits              — список привычек (вкладка 1)
///   /habits/new          — форма создания
///   /habits/:id          — детали привычки (маршрут с аргументом)
///   /habits/:id/edit     — форма редактирования
///   /stats               — статистика (вкладка 2)
///   /quotes              — цитаты из API (вкладка 3)
///   /settings            — настройки (вкладка 4)
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/habits',
    routes: [
      // StatefulShellRoute хранит отдельный стек навигации для каждой вкладки.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/habits',
                builder: (context, state) => const HabitsListScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const HabitFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => HabitDetailScreen(
                      habitId: int.parse(state.pathParameters['id']!),
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => HabitFormScreen(
                          habitId: int.parse(state.pathParameters['id']!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stats',
                builder: (context, state) => const StatsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/quotes',
                builder: (context, state) => const QuotesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Вкладки приложения: (иконка, иконка выбранной вкладки, подпись).
const _destinations = <(IconData, IconData, String)>[
  (Icons.checklist_outlined, Icons.checklist, 'Привычки'),
  (Icons.bar_chart_outlined, Icons.bar_chart, 'Статистика'),
  (Icons.format_quote_outlined, Icons.format_quote, 'Мотивация'),
  (Icons.settings_outlined, Icons.settings, 'Настройки'),
];

/// Каркас с навигацией. Адаптивный: на узком экране (телефон) — нижняя
/// панель NavigationBar, на широком (планшет, горизонтальный режим) —
/// боковая панель NavigationRail.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const double wideLayoutWidth = 600;

  void _onSelect(int index) => navigationShell.goBranch(
        index,
        // Повторное нажатие на активную вкладку возвращает к её началу.
        initialLocation: index == navigationShell.currentIndex,
      );

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= wideLayoutWidth;

    if (isWide) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onSelect,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final (icon, selectedIcon, label) in _destinations)
                    NavigationRailDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selectedIcon),
                      label: Text(label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onSelect,
        destinations: [
          for (final (icon, selectedIcon, label) in _destinations)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selectedIcon),
              label: label,
            ),
        ],
      ),
    );
  }
}
