import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/core/week/week_shape.dart';
import 'package:plexaverse/features/contest/application/plan_week_controllers.dart';
import 'package:plexaverse/features/contest/data/contest_repositories.dart';
import 'package:plexaverse/features/contest/domain/contest_repository.dart';
import 'package:plexaverse/features/contest/presentation/pages/contest_plan_page.dart';
import 'package:plexaverse/features/contest/presentation/widgets/sheet/contest_sheet.dart';

/// Sunday's level: plan this week, day by day, and mark it planned.
///
/// The button waits for the Planner — the server refuses it until the week
/// exists there — and says why instead of failing. The day list is the
/// server's words, dated as calendar days, never moved by a timezone.
void main() {
  setUp(FakeContestWorld.reset);

  test('a day key prints as the web prints it, whatever the timezone', () {
    expect(weekdayDate('2026-11-18'), 'Wed 18 Nov');
    expect(weekdayDate('2026-11-15'), 'Sun 15 Nov');
    expect(weekdayDate('2027-01-01'), 'Fri 1 Jan');
    expect(weekdayDate('not a day'), '');
    expect(weekdayDate(null), '');
  });

  testWidgets('not in the Planner yet: the button waits, and says why', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo(_view(planned: false));
    await _pump(tester, repo);

    expect(find.text('Sunday · plan this week'), findsOneWidget);
    expect(find.text('Plan this week'), findsOneWidget);
    expect(
      find.text(
        'This week is not in the Planner yet. Open the Planner to generate '
        'it, or ask ChatGPT to plan it through the connector below.',
      ),
      findsOneWidget,
    );
    expect(find.text(kNoPlanLine), findsOneWidget);
    // The Planner's ChatGPT panel, under the days.
    expect(find.text('Fill this week with ChatGPT (optional)'), findsOneWidget);
    // Nothing to set up until the week is planned.
    expect(find.text('Set up the week'), findsNothing);

    await tester.ensureVisible(find.text('I’ve planned this week'));
    await tester.tap(find.text('I’ve planned this week'));
    await tester.pump();
    expect(repo.marks, 0);
  });

  testWidgets('the days, in the server’s words, dated as calendar days', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _Repo(_view()));
    expect(find.text('Writing updates people act on'), findsOneWidget);
    // A week with no set-up steps keeps "Plan this week".
    expect(find.text('Set up the week'), findsNothing);
    expect(find.text('Mon 16 Nov · Post'), findsOneWidget);
    expect(find.text('Wed 18 Nov · Post'), findsOneWidget);
    expect(find.text('Thu 19 Nov · Newsletter article'), findsOneWidget);
    // A post day says its role and format, and whether its image is in.
    expect(find.text('Teach · Numbered steps · image in'), findsOneWidget);
    expect(find.text('Story · Mistake → lesson'), findsOneWidget);
    expect(
      find.text('The deadline I said yes to, and what it cost'),
      findsOneWidget,
    );
    expect(find.text('Planned — not written yet'), findsOneWidget);
    expect(find.text('Article not written yet'), findsOneWidget);
    // No video promised anywhere on a new week.
    expect(find.textContaining('video'), findsNothing);
    expect(find.textContaining('Video'), findsNothing);
    // A rest day is a quiet line, not a panel.
    expect(find.text('Sun 15 Nov'), findsOneWidget);
    expect(find.text('Tue 17 Nov'), findsOneWidget);
    expect(
      find.text(
        'Set up the week — write each post and add its image. Nothing to '
        'post today.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a playbook week is set up step by step: each step opens the '
      'stepper on its day and step', (WidgetTester tester) async {
    final _Repo repo = _Repo(
      _view(status: PlanWeekStatus.open).copyWith(
        setup: const <PlanWeekSetupStep>[
          PlanWeekSetupStep(
            id: 'plan_week:post:0',
            title: 'Write Monday’s post',
            done: true,
          ),
          PlanWeekSetupStep(
            id: 'plan_week:post:2',
            dayIndex: 2,
            title: 'Write Wednesday’s post',
          ),
          PlanWeekSetupStep(
            id: 'plan_week:image:2',
            dayIndex: 2,
            step: 'image',
            title: 'Add Wednesday’s image',
          ),
        ],
      ),
    );
    await _pump(tester, repo);

    expect(find.text('This week · set up'), findsOneWidget);
    expect(find.text('Set up this week'), findsOneWidget);
    expect(find.text('Set up the week'), findsOneWidget);
    expect(find.text('1 of 3 done'), findsOneWidget);
    // Set up step by step, never by the old button.
    expect(find.text('I’ve planned this week'), findsNothing);

    await tester.ensureVisible(find.text('Add Wednesday’s image'));
    await tester.tap(find.text('Add Wednesday’s image'));
    await tester.pumpAndSettle();
    expect(
      find.text('setup week=7&day=2&step=image&from=levels'),
      findsOneWidget,
    );
  });

  testWidgets('a week planned before the video levels were retired still '
      'labels its video day', (WidgetTester tester) async {
    await _pump(
      tester,
      _Repo(
        _view().copyWith(
          days: const <PlanWeekDay>[
            PlanWeekDay(
              index: 2,
              weekday: 'Wednesday',
              dayKey: '2026-11-18',
              kind: DayKind.videoScript,
              title: 'Three numbers I check before every client call',
              status: 'Script ready',
              ready: true,
              instruction:
                  'Record and post this video if you like. The video levels '
                  'were retired on 25 Nov 2026, so no link is asked for it.',
            ),
          ],
        ),
      ),
    );
    expect(find.text('Wed 18 Nov · Video'), findsOneWidget);
    expect(find.text('Script ready'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('planned: marked once, then done, and the standing re-read', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo(_view());
    await _pump(tester, repo);
    final int reads = repo.viewReads;

    await tester.ensureVisible(find.text('I’ve planned this week'));
    await tester.tap(find.text('I’ve planned this week'));
    await tester.pump();
    await tester.pump();

    expect(repo.marks, 1);
    expect(
      find.text(
        'This week is planned. Today’s next levels write each post and add '
        'its image; the article’s link is a level of its own day.',
      ),
      findsOneWidget,
    );
    expect(find.text('I’ve planned this week'), findsNothing);
    expect(repo.viewReads, greaterThan(reads));
  });

  testWidgets('refused at the gate: the server’s sentence and the way back', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _Repo(
        _view(),
        refuse: const ContestLocked('Finish Post 5 valuable comments first.'),
      ),
    );
    await tester.ensureVisible(find.text('I’ve planned this week'));
    await tester.tap(find.text('I’ve planned this week'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Finish Post 5 valuable comments first.'), findsOneWidget);
    expect(find.text('Back to the path'), findsOneWidget);
  });

  testWidgets('locked by the view itself: plan now, mark it after', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _Repo(
        _view(
          status: PlanWeekStatus.locked,
          lockedDetail: 'Unlocks after Comment on a top voice',
        ),
      ),
    );
    expect(
      find.text(
        'Unlocks after Comment on a top voice. Plan the week now, and mark it '
        'planned once they are done.',
      ),
      findsOneWidget,
    );
    expect(find.text('I’ve planned this week'), findsNothing);
  });

  testWidgets('not Sunday: the list still reads, the marking waits', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _Repo(
        _view(
          status: PlanWeekStatus.unavailable,
          reason: PlanWeekReason.notToday,
        ),
      ),
    );
    expect(
      find.text(
        'You mark this week planned on Sunday, its first day, as that day’s '
        'level.',
      ),
      findsOneWidget,
    );
    expect(find.text('Wed 18 Nov · Post'), findsOneWidget);
  });

  testWidgets('"Open the Planner" opens the app’s own Planner, not the web '
      'path the view carries', (WidgetTester tester) async {
    await _pump(tester, _Repo(_view()));
    await tester.ensureVisible(find.text('Open the Planner'));
    await tester.tap(find.text('Open the Planner'));
    await tester.pumpAndSettle();
    expect(find.text('planner'), findsOneWidget);
  });

  testWidgets('the mock flavor’s Wednesday renders at the narrowest phone', (
    WidgetTester tester,
  ) async {
    await _pump(tester, FakeContestRepository(latency: Duration.zero));
    expect(find.text('This week'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

// ── Fixtures ────────────────────────────────────────────────────────────────

PlanWeekView _view({
  bool planned = true,
  PlanWeekStatus status = PlanWeekStatus.open,
  PlanWeekReason? reason,
  String? lockedDetail,
}) => PlanWeekView(
  status: status,
  reason: reason,
  lockedDetail: lockedDetail,
  weekNumber: 7,
  planned: planned,
  topic: 'Writing updates people act on',
  plannerHref: '/planner?week=7',
  days: const <PlanWeekDay>[
    PlanWeekDay(
      index: 6,
      weekday: 'Sunday',
      dayKey: '2026-11-15',
      kind: DayKind.rest,
      status: 'Rest',
      ready: true,
      instruction:
          'Set up the week — write each post and add its image. Nothing to '
          'post today.',
    ),
    PlanWeekDay(
      index: 0,
      weekday: 'Monday',
      dayKey: '2026-11-16',
      kind: DayKind.post,
      role: 'teach',
      formatName: 'Numbered steps',
      imageReady: true,
      title: 'The status update nobody has to chase',
      status: 'Approved and scheduled',
      ready: true,
      instruction:
          'This post teaches something worth saving. Write it and add its '
          'image in the Planner today, then approve it — we publish it for '
          'you on its day.',
    ),
    PlanWeekDay(
      index: 1,
      weekday: 'Tuesday',
      dayKey: '2026-11-17',
      kind: DayKind.rest,
      status: 'Rest',
      ready: true,
      instruction: 'Rest.',
    ),
    PlanWeekDay(
      index: 2,
      weekday: 'Wednesday',
      dayKey: '2026-11-18',
      kind: DayKind.post,
      role: 'story',
      formatName: 'Mistake → lesson',
      title: 'The deadline I said yes to, and what it cost',
      status: 'Planned — not written yet',
      instruction:
          'This post tells a real story of yours, with the evidence. Write it '
          'and add its image in the Planner today, then approve it — we '
          'publish it for you on its day.',
    ),
    PlanWeekDay(
      index: 3,
      weekday: 'Thursday',
      dayKey: '2026-11-19',
      kind: DayKind.article,
      status: 'Article not written yet',
      instruction:
          'Get the article ready to paste into LinkedIn’s newsletter. On '
          'Thursday, 19 Nov, this level will ask for the article’s link.',
    ),
  ],
);

class _Repo extends FakeContestRepository {
  _Repo(this.view, {this.refuse}) : super(latency: Duration.zero);

  final PlanWeekView view;
  final ContestRefusal? refuse;
  int marks = 0;
  int viewReads = 0;

  @override
  Future<PlanWeekView> fetchPlanWeek() async {
    viewReads++;
    return view;
  }

  @override
  Future<PlanWeekResult> completePlanWeek() async {
    final ContestRefusal? no = refuse;
    if (no != null) throw no;
    marks++;
    return const PlanWeekResult(taskId: 'plan-1');
  }
}

Future<void> _pump(WidgetTester tester, ContestRepository repository) async {
  tester.view.physicalSize = const Size(375, 667) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final GoRouter router = GoRouter(
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (_, _) => const ContestPlanPage()),
      GoRoute(path: ZaveRoutes.contest, builder: (_, _) => const Text('path')),
      GoRoute(
        path: ZaveRoutes.planner,
        builder: (_, _) => const Text('planner'),
      ),
      GoRoute(
        path: ZaveRoutes.plannerSetup,
        builder: (_, GoRouterState s) => Text('setup ${s.uri.query}'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        contestRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump();
}
