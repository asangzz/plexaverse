import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/features/notifications/presentation/open_notice_route.dart';

/// A notice pointing at a tab used to be PUSHED on top of the shell already
/// showing it; the navigator stopped on a duplicate page key and the app
/// froze (found on a phone, 22 Dec 2026). A tab is gone to; any other
/// screen is pushed.
void main() {
  GoRouter build() => GoRouter(
    initialLocation: '/contest',
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (_, _, StatefulNavigationShell shell) => shell,
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/contest',
                builder: (_, _) => const Text('levels'),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'lesson',
                    builder: (_, _) => const Text('lesson'),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/profile',
                builder: (_, _) => const Text('profile'),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/notifications', builder: (_, _) => const Text('inbox')),
      GoRoute(path: '/settings', builder: (_, _) => const Text('settings')),
    ],
  );

  testWidgets('a notice for the Levels tab opens it without freezing', (
    WidgetTester tester,
  ) async {
    final GoRouter router = build();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('/notifications');
    await tester.pumpAndSettle();
    openNoticeRoute(router, '/levels');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('levels'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/contest');
  });

  testWidgets('a /levels/<section> notice lands on that screen in the tab', (
    WidgetTester tester,
  ) async {
    final GoRouter router = build();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('/notifications');
    await tester.pumpAndSettle();
    openNoticeRoute(router, '/levels/lesson');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('lesson'), findsOneWidget);
  });

  testWidgets('a screen outside the tabs is pushed, so Back returns', (
    WidgetTester tester,
  ) async {
    final GoRouter router = build();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('/notifications');
    await tester.pumpAndSettle();
    openNoticeRoute(router, '/settings');
    await tester.pumpAndSettle();
    expect(find.text('settings'), findsOneWidget);
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('inbox'), findsOneWidget);
  });
}
