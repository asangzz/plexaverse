import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/contest/domain/contest_tasks.dart';
import 'package:plexaverse/features/contest/presentation/widgets/feed/feed_halves.dart';
import 'package:plexaverse/features/discover/data/discover_repositories.dart';
import 'package:plexaverse/features/discover/application/discover_setup_controller.dart';
import 'package:plexaverse/features/discover/presentation/widgets/discover_onboarding_panel.dart';
import 'package:plexaverse/features/discover/presentation/widgets/discover_parts.dart';
import 'package:plexaverse/features/discover/domain/discover.dart';
import 'package:plexaverse/features/discover/presentation/widgets/discover_setup_chat.dart';
import 'package:shared_preferences/shared_preferences.dart';

FeedCommentsView _view(
  Map<String, dynamic>? halves, {
  String status = 'open',
}) => FeedCommentsView.fromJson(<String, dynamic>{
  'status': status,
  'perDay': halves == null ? 5 : 10,
  'points': 100,
  'halves': ?halves,
});

void main() {
  group('the feed’s Today strip (the web’s TodayCard)', () {
    Future<void> pump(WidgetTester tester, DiscoverToday t) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: DiscoverTodayStrip(today: t)),
          ),
        );

    testWidgets('a day without the level shows why, and no count', (
      WidgetTester tester,
    ) async {
      await pump(tester, const DiscoverToday(perComment: 10));
      expect(
        find.textContaining('Comments count toward your levels'),
        findsOneWidget,
      );
      expect(find.text('0 of 5'), findsNothing);
    });

    testWidgets('Discover’s half in: the own comments are on the level', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        const DiscoverToday(
          levelOpen: true,
          perDay: 10,
          perComment: 10,
          discoverHalf: (sent: 5, cap: 5),
        ),
      );
      expect(find.text('5 of 5'), findsOneWidget);
      expect(find.textContaining('All 5 from Discover are in'), findsOneWidget);
    });
  });

  group('a ten-comment day’s halves', () {
    test('parse, and a five-comment day has none', () {
      final FeedCommentsView v = _view(<String, dynamic>{
        'discover': <String, dynamic>{'sent': 2, 'cap': 5, 'open': 7},
        'own': <String, dynamic>{'sent': 5, 'cap': 5},
      });
      expect(v.halves!.discover.open, 7);
      expect(v.halves!.discoverOpen, isTrue);
      expect(v.halves!.ownFull, isTrue);
      expect(_view(null).halves, isNull);
    });

    test('the Levels shortcut shows only while Discover has room', () {
      Map<String, dynamic> h(int sent, int cap) => <String, dynamic>{
        'discover': <String, dynamic>{'sent': sent, 'cap': cap, 'open': 3},
        'own': <String, dynamic>{'sent': 0, 'cap': 10 - cap},
      };
      expect(discoverShortcutShows(_view(h(1, 5))), isTrue);
      expect(discoverShortcutShows(_view(h(5, 5))), isFalse);
      expect(discoverShortcutShows(_view(h(0, 0))), isFalse);
      expect(discoverShortcutShows(_view(null)), isFalse);
      expect(discoverShortcutShows(_view(h(1, 5), status: 'done')), isFalse);
      expect(discoverShortcutShows(null), isFalse);
    });

    testWidgets('an empty Discover says all can be the learner’s own', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FeedHalvesCard(
              halves: _view(<String, dynamic>{
                'discover': <String, dynamic>{'sent': 0, 'cap': 0},
                'own': <String, dynamic>{'sent': 3, 'cap': 10},
              }).halves!,
            ),
          ),
        ),
      );
      expect(
        find.text(
          'Discover has no members’ posts for you today — all 10 can be your own.',
        ),
        findsOneWidget,
      );
      expect(find.text('From Discover'), findsNothing);
      expect(find.text('3 of 10'), findsWidgets);
    });
  });

  group('onboarding’s Discover step', () {
    Future<List<bool>> pump(
      WidgetTester tester,
      FakeDiscoverRepository repo,
    ) async {
      final List<bool> done = <bool>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [discoverRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: DiscoverOnboardingPanel(onDone: done.add),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return done;
    }

    testWidgets('left off, Continue goes on and joins nobody', (
      WidgetTester tester,
    ) async {
      final FakeDiscoverRepository repo = FakeDiscoverRepository(
        latency: Duration.zero,
      );
      final List<bool> done = await pump(tester, repo);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(done, <bool>[false]);
      expect(repo.writes, isEmpty);
    });

    testWidgets('ticked with no 18+ on record: asks it, then joins', (
      WidgetTester tester,
    ) async {
      final FakeDiscoverRepository repo = FakeDiscoverRepository(
        latency: Duration.zero,
        adultDeclared: false,
      );
      final List<bool> done = await pump(tester, repo);
      await tester.tap(find.text('Show me in Discover'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(done, isEmpty, reason: 'no 18+ tick yet');
      await tester.tap(find.text('I am 18 or older.'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(repo.writes, <String>['join:adult']);
      expect(done, <bool>[true]);
    });
  });

  group('the comments level’s setup chat', () {
    Future<ProviderContainer> pump(
      WidgetTester tester,
      FakeDiscoverRepository repo,
    ) async {
      tester.view.physicalSize = const Size(1170, 6000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final ProviderContainer c = ProviderContainer(
        overrides: [discoverRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: DiscoverSetupChat()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return c;
    }

    testWidgets('“Not now” puts it away until tomorrow', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ProviderContainer c = await pump(
        tester,
        FakeDiscoverRepository(latency: Duration.zero),
      );
      expect(await c.read(discoverSetupAnsweredProvider.future), isFalse);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kDiscoverSetupKey), startsWith('later:'));
      expect(await c.read(discoverSetupAnsweredProvider.future), isTrue);
    });

    testWidgets('set up without showing: 18+ only, then done', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final FakeDiscoverRepository repo = FakeDiscoverRepository(
        latency: Duration.zero,
        adultDeclared: false,
      );
      await pump(tester, repo);
      await tester.tap(find.text('Set up Discover'));
      await tester.pumpAndSettle();
      expect(find.text('Members see'), findsOneWidget);
      await tester.tap(find.text('I am 18 or older.'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(repo.writes, <String>['adult']);
      expect(find.text('Just let me comment'), findsOneWidget);
      await tester.tap(find.text('Go to my own five'));
      await tester.pumpAndSettle();
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kDiscoverSetupKey), 'done');
    });
  });
}
