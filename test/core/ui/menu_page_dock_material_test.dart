import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/ui/zave/zave_shell_host.dart';

import '../../support/no_material_fallback.dart';

/// A menu page is routed as a CupertinoPage whose child is MenuPageDock, so
/// the dock sits outside the page's Scaffold. Its labels drew in Flutter's
/// no-Material fallback (yellow underlines) on a phone, 22 Dec 2026.
void main() {
  testWidgets('the dock under a menu page draws its labels in a Material', (
    WidgetTester tester,
  ) async {
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          pageBuilder: (_, GoRouterState state) => CupertinoPage<void>(
            key: state.pageKey,
            child: const MenuPageDock(child: Scaffold(body: Text('page'))),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[envProvider.overrideWithValue(Env.mock)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Levels'), findsOneWidget);
    expect(textsWithoutMaterial(tester), isEmpty);
  });
}
