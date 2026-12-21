import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/features/contest/domain/contest_repository.dart';
import 'package:plexaverse/features/contest/presentation/widgets/contest_kit.dart';
import 'package:plexaverse/features/contest/presentation/widgets/path/level_chain.dart';
import 'package:plexaverse/features/contest/presentation/widgets/path/node_card.dart';
import 'package:plexaverse/features/contest/presentation/widgets/path/path_node.dart';
import 'package:plexaverse/features/contest/presentation/widgets/path/path_view.dart';

import 'contest_home_harness.dart';

/// What a finger does on the level chain: every part of a level that is
/// drawn takes the press (the web's label and bubble sit inside its
/// button), and a pull down at the lane's top refreshes the page.
void main() {
  PathNode level(int n, PathNodeState state) => PathNode(
    id: '2026-11-11:level:$n',
    kind: PathNodeKind.comment,
    state: state,
    title: 'Level title $n',
    detail: 'Detail of level $n',
  );

  ContestPath today(int count) => ContestPath(
    status: ContestPathStatus.running,
    dayNumber: 11,
    days: <PathDay>[
      PathDay(
        dayNumber: 11,
        dayKey: '2026-11-11',
        weekday: 3,
        isToday: true,
        nodes: <PathNode>[
          for (int i = 1; i <= count; i++)
            level(i, i == 1 ? PathNodeState.today : PathNodeState.locked),
        ],
      ),
    ],
  );

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(375, 667) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final GoRouter router = contestRouter(
      Scaffold(body: ContestGround(child: home)),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await settle(tester);
  }

  testWidgets('a press on a level’s label or its Start bubble opens and '
      'closes its card, as a press on the disc does', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      SingleChildScrollView(
        padding: const EdgeInsets.only(top: 80),
        child: TodayLevels(path: today(2)),
      ),
    );
    expect(find.byType(NodeCard), findsNothing);
    Finder labelOf(int n) => find.descendant(
      of: find.byType(PathNodeButton),
      matching: find.text('Level title $n'),
    );
    final Finder bubble = find.descendant(
      of: find.byType(PathNodeButton),
      matching: find.text('Start'),
    );

    // The label's name, drawn beside the disc, outside its 52px box.
    await tester.tap(labelOf(2));
    await settle(tester);
    expect(find.text('Detail of level 2'), findsOneWidget);
    // The label is inside the card's region: pressing it again closes the
    // card rather than closing and reopening it.
    await tester.tap(labelOf(2));
    await settle(tester);
    expect(find.byType(NodeCard), findsNothing);

    // The white Start bubble over the current level.
    expect(bubble, findsOneWidget);
    await tester.tap(bubble);
    await settle(tester);
    expect(find.text('Detail of level 1'), findsOneWidget);
    await tester.tap(bubble);
    await settle(tester);
    expect(find.byType(NodeCard), findsNothing);
  });

  testWidgets('a pull down at the top of the lane refreshes the page', (
    WidgetTester tester,
  ) async {
    int refreshed = 0;
    await pump(
      tester,
      RefreshIndicator(
        notificationPredicate: levelsRefreshPredicate,
        onRefresh: () async => refreshed++,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(height: 260, child: TodayLevels(path: today(8))),
        ),
      ),
    );
    // The lane scrolls on its own: it is taller than its 260px.
    final ScrollableState lane = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(LevelChain),
        matching: find.byType(Scrollable),
      ),
    );
    expect(lane.position.maxScrollExtent, greaterThan(0));
    expect(lane.position.pixels, 0);

    await tester.drag(find.byType(PathNodeButton).at(1), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(refreshed, 1);
  });
}
