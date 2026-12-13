import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/today/screen.dart';
import '../../features/wellbeing/screen.dart';
import '../../features/planner/screen.dart';
import '../../features/inclusion/screen.dart';
import '../../features/identity/session.dart';
import '../../features/identity/screen.dart';

GoRouter createRouter(Session session) {
  final tabs = [
    (
      path: '/',
      label: 'Today',
      icon: Icons.today,
      screen: TodayScreen(client: session.client),
    ),
    (
      path: '/wellbeing',
      label: 'Wellbeing',
      icon: Icons.favorite_outline,
      screen: WellbeingScreen(session: session),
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
      screen: InclusionScreen(session: session),
    ),
  ];
  return GoRouter(
    refreshListenable: session,
    redirect: (_, state) {
      final public = AuthPage.values.any((page) => page.path == state.uri.path);
      if (session.signedIn) return public ? '/' : null;
      return public ? null : '/welcome';
    },
    routes: [
      for (final page in AuthPage.values)
        GoRoute(
          path: page.path,
          pageBuilder: (_, state) => NoTransitionPage(
            key: state.pageKey,
            child: IdentityScreen(page: page, session: session),
          ),
        ),
      ShellRoute(
        routes: [
          for (final view in InclusionView.values)
            GoRoute(
              path: '/inclusion/${view.name}',
              pageBuilder: (_, state) => NoTransitionPage(
                key: ValueKey(state.uri.toString()),
                child: InclusionScreen(
                  session: session,
                  view: view,
                  params: state.extra is Map
                      ? Map<String, String>.from(state.extra as Map)
                      : const {},
                ),
              ),
            ),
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
            (tab) =>
                tab.path == state.matchedLocation ||
                (tab.path == "/inclusion" &&
                    state.uri.path.startsWith("/inclusion/")),
          );
          void select(int i) => context.go(tabs[i].path);
          final wide = MediaQuery.sizeOf(context).width > 600;
          return Scaffold(
            appBar:
                const {'/inclusion', '/wellbeing'}.contains(tabs[index].path)
                ? null
                : AppBar(
                    title: Text(
                      session.email ?? 'Demo',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    actions: [
                      TextButton.icon(
                        onPressed: () => session.logout(),
                        icon: const Icon(Icons.logout),
                        label: const Text('Log out'),
                      ),
                    ],
                  ),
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
