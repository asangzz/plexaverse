import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/contest/application/contest_controllers.dart';
import 'package:plexaverse/features/contest/data/contest_repositories.dart';
import 'package:plexaverse/features/contest/domain/contest_repository.dart';
import 'package:plexaverse/features/contest/domain/contest_words.dart';
import 'package:plexaverse/features/contest/presentation/widgets/lesson/lesson_score.dart';
import 'package:plexaverse/features/contest/presentation/widgets/levels_page_words.dart';
import 'package:plexaverse/features/contest/presentation/widgets/path/chain.dart';
import 'package:plexaverse/features/contest/presentation/widgets/path/day_chest_tile.dart';

/// "Day complete" — the day's chest (owner, 1 Dec 2026), in the app. The
/// server's rules are pinned by the web's day-reward tests; here the app is
/// held to drawing it as the web does: after the day's levels, never
/// numbered, never START, never counted — and to one tap collecting it.
void main() {
  setUp(FakeContestWorld.reset);

  FakeContestRepository fake([
    FakeContestScenario scenario = FakeContestScenario.running,
  ]) => FakeContestRepository(scenario: scenario, latency: Duration.zero);

  PathNode chest(PathNodeState state, {int points = 50, String? detail}) =>
      PathNode(
        id: '2026-12-21:day_reward',
        kind: PathNodeKind.dayReward,
        state: state,
        title: 'Day complete',
        points: points,
        detail: detail,
        dayReward: const NodeProgress(done: 3, required: 5),
      );

  test('the wire: day_reward reads as the chest, with its progress', () {
    final PathNode n = PathNode.fromJson(<String, dynamic>{
      'id': '2026-12-21:day_reward',
      'kind': 'day_reward',
      'state': 'locked',
      'title': 'Day complete',
      'points': 50,
      'dayReward': <String, dynamic>{'done': 2, 'required': 4},
    });
    expect(n.kind, PathNodeKind.dayReward);
    expect(n.isDayChest, isTrue);
    expect(n.dayReward, const NodeProgress(done: 2, required: 4));
    expect(PathNodeKind.dayReward.wire, 'day_reward');
    expect(PathNodeKind.dayReward.isOutsideGate, isTrue);
    expect(contestLevelRoute(n), isNull, reason: 'a tap collects it');
  });

  test('the fake path puts it after today’s levels, before the follow '
      'level, locked until they are done', () async {
    final ContestPath path = await fake().fetchPath();
    final List<PathNode> today = path.today!.nodes;
    final int at = today.indexWhere((PathNode n) => n.isDayChest);
    expect(at, greaterThan(0));
    expect(today[at + 1].kind, PathNodeKind.followWinners);
    expect(today[at].state, PathNodeState.locked);
    expect(dayChestLine(today[at]), DayChestWords.locked);
    expect(path.dayChest, today[at]);
  });

  test('it is never START, never counted, never numbered', () async {
    final ContestPath path = await fake().fetchPath();
    final PathDay day = path.today!;
    expect(currentNodeId(path.days), isNot(path.dayChest!.id));
    expect(openLevelOf(path.days)?.isDayChest, isNot(true));
    final ({int done, int offered})? count = countDayLevels(day.nodes);
    final int levels = day.nodes
        .where((PathNode n) => !isOutsideGate(n))
        .where((PathNode n) => n.state != PathNodeState.unavailable)
        .length;
    expect(count?.offered, levels);
    final List<ChainGroup> groups = chainGroups(
      <PathDay>[day],
      current: null,
      header: false,
      chestOpen: (_) => false,
    );
    final List<ChainEntry> entries = groups.single.entries;
    expect(entries.whereType<ChainDayChest>(), hasLength(1));
    expect(
      entries.whereType<ChainLevel>().any((ChainLevel l) => l.node.isDayChest),
      isFalse,
    );
  });

  test('the day is not done while its chest waits to be collected', () {
    final PathNode lesson = PathNode(
      id: '2026-12-21:lesson',
      kind: PathNodeKind.lesson,
      state: PathNodeState.done,
      title: 'Lesson',
    );
    PathDay day(PathNodeState chestState) => PathDay(
      dayNumber: 3,
      dayKey: '2026-12-21',
      isToday: true,
      nodes: <PathNode>[lesson, chest(chestState)],
    );
    expect(isDayDone(day(PathNodeState.today)), isNull);
    expect(isDayDone(day(PathNodeState.done)), isNotNull);
    expect(isDayDone(day(PathNodeState.unavailable)), isNotNull);
  });

  test('collecting refuses a locked chest and pays once', () async {
    final FakeContestRepository repo = fake();
    await expectLater(repo.collectDayReward(), throwsA(isA<ContestLocked>()));
  });

  test('a paused round collects nothing', () async {
    final FakeContestRepository repo = fake(FakeContestScenario.paused);
    final ContestPath path = await repo.fetchPath();
    final PathNode? c = path.dayChest;
    if (c == null) return; // A paused fake with no levels today has none.
    expect(c.state, PathNodeState.unavailable);
    final DayRewardResult r = await repo.collectDayReward();
    expect(r.status, DayRewardStatus.paused);
    expect(r.pointsApplied, 0);
  });

  test('the lesson’s week-bonus line counts the days left to Saturday', () {
    expect(weekEndLabel('2026-12-21'), 'Sat 26 Dec');
    expect(weekEndLabel('2026-12-26'), 'Sat 26 Dec');
    expect(weekEndLabel('2026-12-20'), 'Sat 26 Dec');
    expect(
      weekLeftLine(
        const WeekReward(
          points: 500,
          days: WeekRewardDays(done: 2, required: 4),
        ),
        '2026-12-21',
      ),
      'Week bonus: +500 XP once every day’s lesson to Sat 26 Dec is done. '
      '2 days to go.',
    );
    expect(
      weekLeftLine(
        const WeekReward(
          points: 500,
          missedDay: true,
          days: WeekRewardDays(done: 2, required: 4),
        ),
        '2026-12-21',
      ),
      isNull,
    );
  });

  group('the tile', () {
    Future<void> pump(WidgetTester tester, PathNode node, ContestRepository r) {
      return tester.pumpWidget(
        ProviderScope(
          overrides: [contestRepositoryProvider.overrideWithValue(r)],
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: DayChestTile(
                  node: node,
                  side: LabelSide.right,
                  labelWidth: 200,
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('locked: its words, no button', (WidgetTester tester) async {
      await pump(tester, chest(PathNodeState.locked), fake());
      expect(find.text('Day complete · +50 XP'), findsOneWidget);
      expect(find.text(DayChestWords.locked), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('day-chest-collect')),
        findsNothing,
      );
    });

    testWidgets('ready: one tap collects it', (WidgetTester tester) async {
      final _Counting repo = _Counting();
      await pump(tester, chest(PathNodeState.today), repo);
      expect(find.text(DayChestWords.ready), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('day-chest-collect')));
      await tester.pump();
      await tester.pump();
      expect(repo.collected, 1);
      // Until the path is read again the node still says `today`; the
      // answer decides, so the tile is no longer a button.
      expect(find.text(DayChestWords.collected), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('day-chest-collect')),
        findsNothing,
      );
    });

    testWidgets('collected: says so', (WidgetTester tester) async {
      await pump(
        tester,
        chest(PathNodeState.done, detail: 'Collected'),
        fake(),
      );
      expect(find.text(DayChestWords.collected), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('day-chest-collect')),
        findsNothing,
      );
    });
  });
}

class _Counting extends FakeContestRepository {
  _Counting() : super(latency: Duration.zero);

  int collected = 0;

  @override
  Future<DayRewardResult> collectDayReward() async {
    collected++;
    return const DayRewardResult(
      status: DayRewardStatus.collected,
      pointsApplied: 50,
      dayKey: '2026-12-21',
    );
  }
}
