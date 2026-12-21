import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/features/home/domain/roadmap_level.dart';
import 'package:plexaverse/features/home/domain/roadmap_planets.dart';
import 'package:plexaverse/features/home/domain/roadmap_progress.dart';
import 'package:plexaverse/features/home/presentation/pages/home_page.dart';
import 'package:plexaverse/features/home/presentation/widgets/follower_checkpoint.dart';
import 'package:plexaverse/features/home/presentation/widgets/persona_chip.dart';
import 'package:plexaverse/features/home/presentation/widgets/roadmap_path.dart';
import 'package:plexaverse/features/preferences/application/preferences_controller.dart';
import 'package:plexaverse/features/preferences/domain/user_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The roadmap is a calendar of the journey (web, 12 Nov 2026): a day's place
/// on it is the date and nothing else, a day opens nothing, and under the
/// path are the planner and the connections check-in — not the day's
/// missions, which are the levels' now, and not the follower card (25 Nov
/// 2026). Drawn as a phone draws it (LandingRoadmap): yesterday to two days
/// ahead, under the head of each planet they fall on.
void main() {
  group('a day is behind, today, or ahead', () {
    test('read off the date alone', () {
      expect(roadmapDayStatus(47, 48), LevelStatus.completed);
      expect(roadmapDayStatus(48, 48), LevelStatus.active);
      expect(roadmapDayStatus(49, 48), LevelStatus.locked);
    });

    test('there is no missed day to name', () {
      // The missions verdict ("Steps Missed", "In Progress") went with the
      // missions; a status with no date behind it cannot come back.
      expect(LevelStatus.values, hasLength(3));
    });

    test('no step on the roadmap pays XP', () {
      final List<RoadmapLevel> days = buildRoadmap(
        RoadmapProgress(
          currentDay: 3,
          roadmapStartedAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      );
      for (final RoadmapLevel day in days) {
        for (final RoadmapStep step in day.steps) {
          expect(step.xpReward, 0, reason: 'day ${day.id} ${step.key}');
        }
      }
    });
  });

  group('the path', () {
    /// Day 48 of a journey nobody has ticked a step on: Venus (31–60), far
    /// from day 1, which is the case that matters.
    Future<void> pumpPath(WidgetTester tester, {int today = 48}) async {
      tester.view.physicalSize = const Size(375, 667) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final List<RoadmapLevel> levels = buildRoadmap(
        RoadmapProgress(
          currentDay: today,
          roadmapStartedAt: DateTime.now().subtract(Duration(days: today - 1)),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RoadmapPath(levels: levels, today: today),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    List<int> daysDrawn(WidgetTester tester) => tester
        .widgetList<RoadmapDayRow>(find.byType(RoadmapDayRow))
        .map((RoadmapDayRow r) => r.day)
        .toList();

    testWidgets('draws yesterday, today and two days ahead', (
      WidgetTester tester,
    ) async {
      await pumpPath(tester);
      expect(daysDrawn(tester), <int>[47, 48, 49, 50]);
      // Every day behind is travelled, missions or not: the old verdict
      // would have called it "Steps Missed".
      expect(find.text('Travelled'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('STEPS MISSED'), findsNothing);
      expect(find.text('IN PROGRESS'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets("today's planet heads it, with today's place on it", (
      WidgetTester tester,
    ) async {
      await pumpPath(tester);
      expect(find.text('Venus'), findsOneWidget);
      // The mono line under the name: day 48 is Venus's 18th of 30.
      expect(find.text('Day 18 of 30'), findsOneWidget);
      // Each row names its day on its planet.
      expect(find.textContaining('Day 17 of 30 — '), findsOneWidget);
      expect(find.textContaining('Day 20 of 30 — '), findsOneWidget);
    });

    testWidgets('days on the next planet sit under that planet\'s head', (
      WidgetTester tester,
    ) async {
      // Day 30 is Mercury's last; 31 and 32 are Venus's first two.
      await pumpPath(tester, today: 30);
      expect(daysDrawn(tester), <int>[29, 30, 31, 32]);
      expect(find.text('Mercury'), findsOneWidget);
      expect(find.text('Day 30 of 30'), findsOneWidget);
      expect(find.text('Venus'), findsOneWidget);
      expect(find.text('Ahead'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Venus')).dy,
        greaterThan(
          tester.getTopLeft(find.textContaining('Day 30 of 30 — ')).dy,
        ),
      );
    });

    testWidgets('day 1 has nothing behind it', (WidgetTester tester) async {
      await pumpPath(tester, today: 1);
      expect(daysDrawn(tester), <int>[1, 2, 3]);
      expect(find.text('Travelled'), findsNothing);
    });

    testWidgets('a day is a marker, not a control', (
      WidgetTester tester,
    ) async {
      await pumpPath(tester);
      expect(
        find.descendant(
          of: find.byType(RoadmapPath),
          matching: find.byType(GestureDetector),
        ),
        findsNothing,
      );
    });
  });

  group('the page', () {
    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

    Future<GoRouter> pumpRoadmap(
      WidgetTester tester, {
      // Tall enough that the whole page is built without a scroll.
      Size size = const Size(430, 1600),
    }) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final GoRouter router = GoRouter(
        initialLocation: ZaveRoutes.roadmap,
        routes: <RouteBase>[
          GoRoute(
            path: ZaveRoutes.roadmap,
            builder: (_, _) => const HomePage(),
          ),
          GoRoute(
            path: ZaveRoutes.planner,
            builder: (_, _) => const Scaffold(body: Text('PLANNER')),
          ),
          GoRoute(
            path: ZaveRoutes.persona,
            builder: (_, _) => const Scaffold(body: Text('PERSONA')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envProvider.overrideWithValue(Env.mock),
            preferencesControllerProvider.overrideWith(_RunningPrefs.new),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      return router;
    }

    testWidgets(
      "the heading names today's phase and its mark, as the web does",
      (WidgetTester tester) async {
        await pumpRoadmap(tester);
        // Day 12 of the journey: Getting Seen, aiming at 3,000 followers.
        expect(find.text('Getting Seen'), findsOneWidget);
        // The journey's length ungrouped and the mark grouped, as the web
        // prints them.
        expect(roadmapTotalDays.toString(), '1000');
        expect(
          find.text(
            'Day 12 of $roadmapTotalDays — next checkpoint 3,000 followers.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('66-day'), findsNothing);
      },
    );

    testWidgets(
      '"Today" shows only while today is out of view, and goes to it',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        await pumpRoadmap(tester, size: const Size(430, 520));
        expect(find.bySemanticsLabel('Go to today'), findsNothing);
        await tester.drag(find.byType(ListView).first, const Offset(0, -900));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(find.bySemanticsLabel('Go to today'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Go to today'));
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        await tester.pump();
        expect(find.bySemanticsLabel('Go to today'), findsNothing);
        semantics.dispose();
      },
    );

    testWidgets('a screen reader hears the page by its name', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpRoadmap(tester);
      expect(
        find.bySemanticsLabel('LinkedIn Personal Branding Roadmap'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('holds the planner and the connections check-in', (
      WidgetTester tester,
    ) async {
      await pumpRoadmap(tester);

      // The path draws no back button of its own: it is a dock page.
      expect(find.bySemanticsLabel('Back'), findsNothing);
      expect(find.text('Open planner'), findsOneWidget);
      // The mock's count has lapsed, so the weekly question is up.
      expect(
        find.text('How many connections do you have now?'),
        findsOneWidget,
      );
      // The follower card left the sheet (web, 25 Nov 2026).
      expect(find.byType(FollowerCheckpoint), findsNothing);
      expect(find.text('How many followers do you have?'), findsNothing);
      expect(find.text('Open Plexa'), findsNothing);
      expect(find.textContaining('small things'), findsNothing);
      // The persona pill, after the card (the web's phone keeps it).
      expect(find.byType(PersonaChip), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(PersonaChip)).dy,
        greaterThan(
          tester
              .getTopLeft(find.text('How many connections do you have now?'))
              .dy,
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Open planner switches to the planner', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpRoadmap(tester);
      await tester.tap(find.text('Open planner'));
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        ZaveRoutes.planner,
      );
    });

    testWidgets('the persona pill opens the persona', (
      WidgetTester tester,
    ) async {
      await pumpRoadmap(tester);
      await tester.ensureVisible(find.byType(PersonaChip));
      await tester.tap(find.byType(PersonaChip));
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(find.text('PERSONA'), findsOneWidget);
    });
  });
}

class _RunningPrefs extends PreferencesController {
  @override
  Future<UserPreferences> build() async =>
      UserPreferences.fromJson(<String, dynamic>{
        'exists': true,
        'onboardingCompleted': true,
        'roadmapStartedAt': DateTime.now()
            .subtract(const Duration(days: 11))
            .toIso8601String(),
      });
}
