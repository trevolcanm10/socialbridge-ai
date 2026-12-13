import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/today/screen.dart';
import '../../features/wellbeing/screen.dart';
import '../../features/planner/screen.dart';
import '../../features/inclusion/screen.dart';
import '../network/api_client.dart';

GoRouter createRouter(APIClient client) {
  final tabs = [
    (
      path: '/',
      label: 'Today',
      icon: Icons.today,
      screen: TodayScreen(client: client),
    ),
    (
      path: '/wellbeing',
      label: 'Wellbeing',
      icon: Icons.favorite_outline,
      screen: const WellbeingScreen(),
    ),
    (
      path: '/planner',
      label: 'Planner',
      icon: Icons.calendar_month_outlined,
      screen: const PlannerScreen(),
    ),
    (
      path: '/inclusion',
      label: 'Inclusion',
      icon: Icons.accessibility_new,
      screen: const InclusionScreen(),
    ),
  ];
  return GoRouter(
    routes: [
      ShellRoute(
        routes: [
          for (final tab in tabs)
            GoRoute(
              path: tab.path,
              name: tab.label.toLowerCase(),
              pageBuilder: (_, state) =>
                  NoTransitionPage(key: state.pageKey, child: tab.screen),
            ),
        ],
        builder: (context, state, child) {
          final index = tabs.indexWhere(
            (tab) => tab.path == state.matchedLocation,
          );
          void select(int i) => context.go(tabs[i].path);
          final wide = MediaQuery.sizeOf(context).width > 600;
          return Scaffold(
            bottomNavigationBar: wide
                ? null
                : NavigationBar(
                    selectedIndex: index,
                    onDestinationSelected: select,
                    destinations: [
                      for (final tab in tabs)
                        NavigationDestination(
                          icon: Icon(tab.icon),
                          label: tab.label,
                          tooltip: tab.label,
                        ),
                    ],
                  ),
            body: SafeArea(
              child: Row(
                children: [
                  if (wide)
                    NavigationRail(
                      scrollable: true,
                      labelType: NavigationRailLabelType.all,
                      selectedIndex: index,
                      onDestinationSelected: select,
                      destinations: [
                        for (final tab in tabs)
                          NavigationRailDestination(
                            icon: Icon(tab.icon),
                            label: Text(tab.label),
                          ),
                      ],
                    ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 800),
                        child: child,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ],
  );
}
