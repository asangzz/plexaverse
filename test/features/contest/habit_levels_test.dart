import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/contest/application/contest_controllers.dart';
import 'package:plexaverse/features/contest/application/habit_level_controllers.dart';
import 'package:plexaverse/features/contest/data/contest_repositories.dart';
import 'package:plexaverse/features/contest/data/habit_level_repositories.dart';
import 'package:plexaverse/features/contest/domain/contest_repository.dart';
import 'package:plexaverse/features/contest/domain/habit_level_words.dart';
import 'package:plexaverse/features/contest/presentation/pages/contest_appeals_page.dart';
import 'package:plexaverse/features/contest/presentation/pages/contest_first_comment_page.dart';
import 'package:plexaverse/features/contest/presentation/pages/contest_stories_page.dart';

/// The habit levels (owner, 3 Dec 2026) and the appeals page, in the app.
/// The server's rules are pinned by the web's habit-level tests; here the
/// app is held to the web's words, to settling only once the fact holds,
/// and to the one appeal a claim allows.
void main() {
  setUp(FakeContestWorld.reset);

  ProviderContainer container(FakeHabitLevelRepository habits) {
    final ProviderContainer c = ProviderContainer(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        habitLevelRepositoryProvider.overrideWithValue(habits),
        contestRepositoryProvider.overrideWithValue(
          FakeContestRepository(latency: Duration.zero),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  group('the words', () {
    test('the check-in counts down to the level', () {
      expect(
        checkinSavedLine(1, 2),
        'Saved. 1 more story and this level is done.',
      );
      expect(
        checkinSavedLine(2, 2),
        'Saved. That’s 2 this week — enough for this level.',
      );
      expect(kCheckinPrompts.map((CheckinPrompt p) => p.kind), <String>[
        'story',
        'mistake',
        'metric',
        'lesson',
      ]);
    });

    test('the import says what it matched', () {
      expect(
        importResultLine(
          const ReachImportResult(matched: 3, unmatched: 2, followers: 1240),
        ),
        '3 of your posts got their numbers · 2 other posts left out · '
        '1,240 followers.',
      );
      expect(
        importResultLine(
          const ReachImportResult(source: 'screenshot', matched: 1),
        ),
        '1 of your post got its numbers.',
      );
    });

    test('an appeal needs a reason, and a steal a whole post', () {
      expect(appealMessageProblem('no'), isNotNull);
      expect(
        appealMessageProblem('These comments are mine, see the links.'),
        isNull,
      );
      expect(stealTextProblem('short'), isNotNull);
      expect(stealTextProblem('x' * 120), isNull);
    });

    test('a first comment waits for its post or its article', () {
      expect(
        firstCommentWaitText(
          const FirstCommentView(reason: FirstCommentReason.notClaimed),
        ),
        'Share your article’s link first. Then its first comment opens here.',
      );
      expect(
        firstCommentWaitText(const FirstCommentView()),
        'This opens once your post is out on LinkedIn.',
      );
    });

    test('the habit kinds dispatch to their pages', () {
      PathNode node(PathNodeKind kind) => PathNode(
        id: 'x',
        kind: kind,
        state: PathNodeState.today,
        href: '/levels',
      );
      expect(contestLevelRoute(node(PathNodeKind.stories)), '/contest/stories');
      expect(contestLevelRoute(node(PathNodeKind.steal)), '/contest/steal');
      expect(
        contestLevelRoute(node(PathNodeKind.numbersImport)),
        '/contest/import',
      );
      expect(
        contestLevelRoute(
          PathNode(
            id: 'x',
            kind: PathNodeKind.firstComment,
            state: PathNodeState.today,
            href: '/levels',
            firstComment: const NodeFirstComment(
              target: 'article',
              occurrence: 'article:6:1',
              article: '6:1',
            ),
          ),
        ),
        '/contest/first-comment?article=6%3A1',
      );
      expect(
        PathNode.fromJson(<String, dynamic>{
          'id': 'x',
          'kind': 'numbers_import',
          'state': 'today',
        }).kind,
        PathNodeKind.numbersImport,
      );
    });
  });

  group('the controllers', () {
    test('the stories check-in settles once the week has two', () async {
      final FakeHabitLevelRepository habits = FakeHabitLevelRepository(
        latency: Duration.zero,
      );
      final ProviderContainer c = container(habits);
      HabitLevelView view = await c.read(
        habitLevelProvider(HabitKind.stories).future,
      );
      final StoriesCheckin checkin = c.read(storiesCheckinProvider.notifier);
      checkin.start(view);
      expect(c.read(storiesCheckinProvider).turns, hasLength(2));

      expect(await checkin.send('We shipped the billing fix.', view), isTrue);
      expect(c.read(storiesCheckinProvider).paid, isNull);
      expect(
        await checkin.send('I skipped a review and paid for it.', view),
        isTrue,
      );
      expect(c.read(storiesCheckinProvider).paid, 50);
      view = await c.read(habitLevelProvider(HabitKind.stories).future);
      expect(view.isDone, isTrue);
    });

    test('a steal is saved, then settled; nothing is paid twice', () async {
      final FakeHabitLevelRepository habits = FakeHabitLevelRepository(
        latency: Duration.zero,
      );
      final ProviderContainer c = container(habits);
      final StealActions steal = c.read(stealActionsProvider.notifier);
      await steal.read(text: 'short', useImage: false);
      expect(c.read(stealActionsProvider).error, isNotNull);
      await steal.read(text: 'x' * 200, useImage: false);
      expect(c.read(stealActionsProvider).result?.draft.steps, hasLength(3));
      await steal.save(settle: true);
      expect(c.read(stealActionsProvider).saved, isTrue);
      expect(c.read(stealActionsProvider).paid, 50);
    });

    test('a claim takes one appeal', () async {
      final FakeHabitLevelRepository habits = FakeHabitLevelRepository(
        latency: Duration.zero,
      );
      final ProviderContainer c = container(habits);
      final AppealActions a = c.read(appealActionsProvider.notifier);
      expect(await a.send('fake-revoked-1', 'too short'), isFalse);
      expect(
        await a.send('fake-revoked-1', 'These two links are my own comments.'),
        isTrue,
      );
      final MyRevokedClaims after = await c.read(contestAppealsProvider.future);
      expect(after.claims.single.canAppeal, isFalse);
      expect(after.claims.single.appeal?.status, 'open');
      expect(
        await a.send('fake-revoked-1', 'And again, with a longer reason.'),
        isFalse,
      );
    });
  });

  group('the pages', () {
    Future<void> pump(WidgetTester tester, Widget page) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envProvider.overrideWithValue(Env.mock),
            habitLevelRepositoryProvider.overrideWithValue(
              FakeHabitLevelRepository(latency: Duration.zero),
            ),
            contestRepositoryProvider.overrideWithValue(
              FakeContestRepository(latency: Duration.zero),
            ),
          ],
          child: MaterialApp(home: Scaffold(body: page)),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
    }

    testWidgets('the check-in opens with Plexa’s first question', (
      WidgetTester tester,
    ) async {
      await pump(tester, const ContestStoriesPage());
      expect(find.text('Add this week’s stories'), findsOneWidget);
      expect(find.text(kCheckinIntro), findsOneWidget);
      expect(find.textContaining(kCheckinPrompts.first.ask), findsWidgets);
    });

    testWidgets('the appeals page lists a removed claim with its form', (
      WidgetTester tester,
    ) async {
      await pump(tester, const ContestAppealsPage());
      expect(find.text('Removed claims and appeals'), findsOneWidget);
      expect(find.textContaining('Reason: Two of the links'), findsOneWidget);
      expect(find.text('Send appeal'), findsOneWidget);
    });

    testWidgets('the first comment: copy, open, then the learner’s word', (
      WidgetTester tester,
    ) async {
      await pump(tester, const ContestFirstCommentPage(postId: 'p1'));
      expect(find.text('Add your first comment'), findsOneWidget);
      expect(find.text('Copy comment'), findsOneWidget);
      expect(find.text('Open post'), findsOneWidget);
      expect(find.text('I’ve posted it'), findsOneWidget);
      expect(find.text(kFirstCommentMeta), findsOneWidget);
    });

    testWidgets('a first-comment link naming nothing says so', (
      WidgetTester tester,
    ) async {
      await pump(tester, const ContestFirstCommentPage());
      expect(
        find.text(
          'This link does not name a post. Open the level from your path.',
        ),
        findsOneWidget,
      );
    });
  });
}
