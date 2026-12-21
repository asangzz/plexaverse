import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/features/contest/application/lesson_controllers.dart';
import 'package:plexaverse/features/contest/data/contest_repositories.dart';
import 'package:plexaverse/features/contest/domain/contest_repository.dart';
import 'package:plexaverse/features/contest/domain/contest_words.dart';
import 'package:plexaverse/features/contest/presentation/pages/contest_lesson_page.dart';
import 'package:plexaverse/features/contest/presentation/widgets/lesson/choice_view.dart';

/// `/contest/lesson`, every screen it can show, at the narrowest phone the
/// app ships on — in the web's words.
///
/// The running lesson plays against the mock flavor's own server
/// ([FakeContestRepository]), which grades as the real one does; the other
/// states are stood up by hand, because each is one answer from the server
/// and nothing more.
void main() {
  setUp(FakeContestWorld.reset);

  group('before there is a lesson', () {
    testWidgets('while the day opens: the player in outline, saying what it '
        'waits for, with the way out', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final Completer<void> open = Completer<void>();
      await _pump(tester, _Stub(quiz: _finished(), hold: open));

      expect(
        find.bySemanticsLabel('Getting today’s lesson ready'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Close the lesson and go back to today’s levels'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      open.complete();
      await _settle(tester);
      semantics.dispose();
    });

    testWidgets('could not load: one sentence, and a way to try again', (
      WidgetTester tester,
    ) async {
      final _Stub stub = _Stub(
        fail: const ContestUnavailable(
          'No connection. Check your network and try again.',
        ),
      );
      await _pump(tester, stub);

      expect(find.text('Couldn’t load today’s lesson'), findsOneWidget);
      expect(
        find.text('No connection. Check your network and try again.'),
        findsOneWidget,
      );
      expect(find.text('Back to today'), findsOneWidget);
      expect(tester.takeException(), isNull);

      stub
        ..fail = null
        ..quiz = _finished();
      await _tap(tester, find.text('Try again'));
      expect(find.text('Couldn’t load today’s lesson'), findsNothing);
    });

    final Map<String, (TodayQuiz, String, String)>
    statuses = <String, (TodayQuiz, String, String)>{
      'no contest': (
        const TodayQuiz(
          status: QuizStatus.noContest,
          reason: QuizReason.noContest,
        ),
        'New levels are on the way',
        'The levels reset between rounds, and the next round starts soon. Its lessons will show up on your levels page.',
      ),
      'an entrant before day 1': (
        const TodayQuiz(
          status: QuizStatus.upcoming,
          reason: QuizReason.notStarted,
        ),
        'Not open yet',
        'The daily lesson opens on the first day of the round.',
      ),
      'ended': (
        const TodayQuiz(
          status: QuizStatus.ended,
          reason: QuizReason.contestEnded,
        ),
        'This round has ended',
        'The daily lesson closed with it. The next round’s lessons will show up on your levels page.',
      ),
      'the band’s questions ran out': (
        const TodayQuiz(
          status: QuizStatus.noQuizToday,
          reason: QuizReason.bankEnded,
          day: 51,
          tomorrow: false,
        ),
        'No lesson today',
        'The lesson questions for your level have run out, so there is no lesson today.',
      ),
      'no lesson at this level': (
        const TodayQuiz(status: QuizStatus.noQuizToday, day: 51),
        'No lesson today',
        'There is no lesson at your level today.',
      ),
      'a status this build does not know': (
        const TodayQuiz(status: QuizStatus.ready, day: 11),
        'No lesson today',
        'There is no lesson at your level today.',
      ),
    };
    for (final MapEntry<String, (TodayQuiz, String, String)> s
        in statuses.entries) {
      testWidgets('${s.key}: the web’s words, and the way back', (
        WidgetTester tester,
      ) async {
        final (TodayQuiz quiz, String title, String line) = s.value;
        await _pump(tester, _Stub(quiz: quiz, fail: const ContestNotRunning()));

        expect(find.text(title), findsOneWidget);
        expect(find.text(line), findsOneWidget);
        expect(find.text('Back to today'), findsOneWidget);
        expect(find.text('Open your levels'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    // No join step (24 Nov 2026): reading the levels page enters the learner,
    // and this page says so — deliberately replacing "join first".
    testWidgets('no place yet, while it runs: open your levels once', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        FakeContestRepository(
          scenario: FakeContestScenario.notJoined,
          latency: Duration.zero,
        ),
      );

      expect(find.text('Open your levels first'), findsOneWidget);
      expect(
        find.text(
          'Open your levels page once and today’s lesson opens here. There is nothing to join.',
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text('Open your levels'));
      expect(find.text('THE PATH'), findsOneWidget);
    });

    testWidgets('no place yet, before it starts: the first day’s date, as the '
        'round counts it', (WidgetTester tester) async {
      await _pump(
        tester,
        FakeContestRepository(
          scenario: FakeContestScenario.upcoming,
          latency: Duration.zero,
        ),
      );

      expect(find.text('Open your levels first'), findsOneWidget);
      expect(
        find.text(
          'Your levels open on the first day of the round, 15 Nov 2026. There is nothing to join.',
        ),
        findsOneWidget,
      );
    });
  });

  group('the questions', () {
    testWidgets('the first unanswered question, in the web’s words; Check '
        'sends the pick and the verdict is the server’s', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _running());

      // Seven answered on an earlier visit: the eighth, in part 2.
      expect(find.text('Lesson · part 2 of 3'), findsOneWidget);
      expect(find.text('Question 3 of 5 · Vocabulary'), findsOneWidget);
      expect(find.text('A “stakeholder” is someone who ___.'), findsOneWidget);
      expect(find.text('For your work'), findsNothing);
      expect(
        find.text('This part stays open until the day ends.'),
        findsOneWidget,
      );
      expect(find.text('Check'), findsOneWidget);

      await _tap(
        tester,
        find.text('has an interest in how a project turns out'),
      );
      await _tap(tester, find.text('Check'));

      expect(find.text('Right'), findsOneWidget);
      expect(
        find.text(
          'A stakeholder is anyone affected by, or interested in, the outcome.',
        ),
        findsOneWidget,
      );
      expect(find.text('+12 XP'), findsOneWidget);
      expect(find.text('3 in a row'), findsOneWidget);

      // The next one was written for the learner's own work.
      await _tap(tester, find.text('Continue'));
      expect(find.text('Question 4 of 5'), findsOneWidget);
      expect(find.text('For your work'), findsOneWidget);

      await _tap(
        tester,
        find.text('We have shipped the first version last week.'),
      );
      await _tap(tester, find.text('Check'));
      expect(find.text('Not quite'), findsOneWidget);
      expect(find.text('Only your first try counts.'), findsOneWidget);
      expect(
        find.textContaining('We shipped the first version last week.'),
        findsWidgets,
      );
      expect(find.text('−2 XP'), findsOneWidget);
      expect(find.text('3 in a row'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a checkpoint between parts, in the web’s words', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _running());

      // The rest of part 2, right.
      for (final String right in <String>[
        'has an interest in how a project turns out',
        'We shipped the first version last week.',
        'approves',
      ]) {
        await _tap(tester, find.text(right));
        await _tap(tester, find.text('Check'));
        await _tap(tester, find.text('Continue'));
      }

      expect(find.text('Part 2 done'), findsOneWidget);
      expect(find.text('Checkpoint · part 2 of 3'), findsOneWidget);
      expect(find.textContaining('5 of 5 right'), findsWidgets);
      expect(find.text('Part 3 of 3'), findsOneWidget);
      expect(find.text('5 questions'), findsOneWidget);
      expect(
        find.textContaining(
          'every part before the day ends. Part 3 stays open until the day ends.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Keep going starts part 3: no start screen for it.
      await _tap(tester, find.text('Keep going'));
      expect(find.text('Part 2 done'), findsNothing);
      expect(find.text('Lesson · part 3 of 3'), findsOneWidget);
      expect(find.text('Question 1 of 5 · Saying it at work'), findsOneWidget);
    });

    testWidgets('Skip this part asks first; a skipped part leads to the next '
        'part’s start, and then the next level', (WidgetTester tester) async {
      await _pump(tester, _running());
      expect(find.text('Question 3 of 5 · Vocabulary'), findsOneWidget);
      expect(find.text(kSkipPartLabel), findsOneWidget);

      // Asked, and kept going: nothing skipped.
      await _tap(tester, find.text(kSkipPartLabel));
      expect(find.text('Skip part 2 for now?'), findsOneWidget);
      expect(
        find.text(
          'Part 2 stays open until the day ends. The answers you gave in it are kept.',
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text('Keep going'));
      expect(find.text('Skip part 2 for now?'), findsNothing);
      expect(find.text('Question 3 of 5 · Vocabulary'), findsOneWidget);

      await _tap(tester, find.text(kSkipPartLabel));
      await _tap(tester, find.text('Skip for now'));
      // Part 3's start screen.
      expect(find.text('Start part 3'), findsOneWidget);
      expect(find.textContaining('Lesson part 3 of 3'), findsOneWidget);
      expect(find.text('5 questions'), findsOneWidget);
      // The double-tap guard: no Skip where the finger still is.
      expect(find.text(kSkipPartLabel), findsNothing);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text(kSkipPartLabel), findsOneWidget);

      // Skip it too: nothing in the lesson is open now, so on to the
      // comment.
      await _tap(tester, find.text(kSkipPartLabel));
      expect(find.text('Skip part 3 for now?'), findsOneWidget);
      await _tap(tester, find.text('Skip for now'));
      expect(find.text('THE COMMENT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a part’s start screen, then its first question', (
      WidgetTester tester,
    ) async {
      final FakeContestRepository repo = _running();
      await repo.skipLevel('2026-11-11:lesson:2');
      await _pump(tester, repo);

      expect(find.text('Start part 3'), findsOneWidget);
      expect(
        find.textContaining('Today’s lesson has 3 parts and 15 questions.'),
        findsOneWidget,
      );
      expect(find.text('Only your first try counts.'), findsOneWidget);
      expect(find.text('Back to today'), findsOneWidget);
      await _tap(tester, find.text('Start part 3'));
      expect(find.text('Question 1 of 5 · Saying it at work'), findsOneWidget);
    });

    testWidgets('every part left skipped: parked, with each part to come '
        'back to', (WidgetTester tester) async {
      final FakeContestRepository repo = _running();
      await repo.skipLevel('2026-11-11:lesson:2');
      await repo.skipLevel('2026-11-11:lesson:3');
      await _pump(tester, repo);

      expect(find.text('Today’s lesson isn’t finished'), findsOneWidget);
      expect(
        find.text(
          'You skipped parts 2 and 3. They’re open until the day ends, and '
          'your streak needs every question.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Each part pays as usual once you finish it today.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // A skipped part opens without its start screen.
      await _tap(tester, find.text('Do part 3 now'));
      expect(find.text('Question 1 of 5 · Saying it at work'), findsOneWidget);
    });

    testWidgets('scoring paused: said over a question still to answer, and '
        'an answer given then reads "Not scored."', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        FakeContestRepository(
          scenario: FakeContestScenario.paused,
          latency: Duration.zero,
        ),
      );

      expect(find.text('Scoring is paused'), findsOneWidget);
      expect(find.text('See plans'), findsOneWidget);

      await _tap(
        tester,
        find.text('has an interest in how a project turns out'),
      );
      await _tap(tester, find.text('Check'));

      expect(find.text('Scoring is paused'), findsNothing);
      expect(find.text('Not scored'), findsOneWidget);
    });

    testWidgets('✕ leaves the lesson for the contest', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, _running());

      await _tap(
        tester,
        find.bySemanticsLabel('Close the lesson and go back to today’s levels'),
      );
      expect(find.text('THE PATH'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('the colours are the server’s verdict, not a guess', (
      WidgetTester tester,
    ) async {
      // The learner picked "b"; the server says it was wrong and "c" is
      // right. Nothing here may decide otherwise.
      final SemanticsHandle semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ChoiceView(
              options: <String>['a', 'b', 'c', 'd'],
              picked: null,
              verdict: LessonAnswer(
                value: 'b',
                correct: false,
                correctOption: 'c',
                explain: '',
              ),
              onPick: null,
            ),
          ),
        ),
      );

      expect(tester.getSemantics(find.text('c')).value, 'Right answer');
      expect(tester.getSemantics(find.text('b')).value, 'Your answer');
      expect(tester.getSemantics(find.text('a')).value, isEmpty);
      semantics.dispose();
    });
  });

  group('every width the app ships on', () {
    const Map<String, Size> sizes = <String, Size>{
      'iPhone SE': Size(375, 667),
      'iPhone 16 Pro': Size(402, 874),
      'iPhone Pro Max': Size(430, 932),
    };
    final Map<String, ContestRepository Function()> screens =
        <String, ContestRepository Function()>{
          'a question': _running,
          'paused': () => FakeContestRepository(
            scenario: FakeContestScenario.paused,
            latency: Duration.zero,
          ),
          'the score': () => _Stub(
            quiz: _finished(right: 7),
            overview: _overview(streak: 10),
            path: const ContestPath(
              weekReward: WeekReward(points: 500, earned: true, paid: 500),
            ),
          ),
          'not joined': () => FakeContestRepository(
            scenario: FakeContestScenario.upcoming,
            latency: Duration.zero,
          ),
          'could not load': () =>
              _Stub(fail: const ContestUnavailable('No connection.')),
        };
    for (final MapEntry<String, Size> size in sizes.entries) {
      for (final MapEntry<String, ContestRepository Function()> screen
          in screens.entries) {
        testWidgets('${screen.key} at ${size.key}', (
          WidgetTester tester,
        ) async {
          await _pump(tester, screen.value(), size: size.value);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('the score', () {
    testWidgets('the day done: the count, the days in a row, the lesson’s XP, '
        'what was learnt, and the way on', (WidgetTester tester) async {
      await _pump(
        tester,
        _Stub(
          quiz: _finished(),
          overview: _overview(streak: 10),
          path: const ContestPath(
            weekReward: WeekReward(points: 500, earned: true, paid: 500),
          ),
        ),
      );

      expect(find.text('Today’s lesson is done'), findsOneWidget);
      expect(find.text('12 of 15 right · 10 days in a row'), findsOneWidget);
      // 12 right at 12, 3 wrong at −4, and the finishing bonus.
      expect(find.text('12 right, 3 wrong first tries'), findsOneWidget);
      expect(find.text('+132 XP'), findsOneWidget);
      expect(find.text('9 or more right'), findsOneWidget);
      expect(find.text('+20 XP'), findsOneWidget);
      expect(find.text('Total today'), findsOneWidget);
      expect(find.text('+152 XP'), findsOneWidget);
      expect(find.textContaining('Week complete! +500 XP'), findsOneWidget);
      expect(find.text('A new lesson tomorrow.'), findsOneWidget);
      expect(find.text('What you learnt today'), findsOneWidget);
      expect(find.text('Show the 12 you got right'), findsOneWidget);
      expect(find.text('Missed'), findsNWidgets(3));
      expect(find.text('Back to today'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _tap(tester, find.text('Show the 12 you got right'));
      expect(find.text('Hide the 12 you got right'), findsOneWidget);
    });

    testWidgets('short of the bonus bar, it says what the bonus needs', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _Stub(quiz: _finished(right: 7)));

      expect(find.text('7 of 15 right'), findsOneWidget);
      expect(find.text('It needs 9 or more right'), findsOneWidget);
      expect(find.text('No bonus'), findsOneWidget);
      expect(find.textContaining('Week complete!'), findsNothing);
    });

    testWidgets('every answer given while paused: not counted, and where the '
        'plans are', (WidgetTester tester) async {
      await _pump(tester, _Stub(quiz: _finished(paid: false, paused: true)));

      expect(find.text('12 of 15 right.'), findsOneWidget);
      expect(find.text('Not counted: scoring is paused'), findsOneWidget);
      expect(find.text('Total today'), findsNothing);
      await _tap(tester, find.text('See plans'));
      expect(find.text('PLANS'), findsOneWidget);
    });

    testWidgets('an answered question opens again from the steps, revealed', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _pump(tester, _Stub(quiz: _finished()));

      await _tap(tester, find.bySemanticsLabel('Question 2, wrong'));
      expect(find.text('Not quite'), findsOneWidget);
      expect(find.text('See your score'), findsNothing);
      expect(find.text('Continue'), findsOneWidget);
      semantics.dispose();
    });
  });
}

/// The mock flavor's running contest: today's lesson half done.
FakeContestRepository _running() =>
    FakeContestRepository(latency: Duration.zero);

Future<GoRouter> _pump(
  WidgetTester tester,
  ContestRepository repo, {
  Size size = const Size(375, 667),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final GoRouter router = GoRouter(
    initialLocation: ZaveRoutes.contestLesson,
    routes: <RouteBase>[
      GoRoute(
        path: ZaveRoutes.contest,
        builder: (_, _) => const Scaffold(body: Text('THE PATH')),
      ),
      GoRoute(
        path: ZaveRoutes.contestLesson,
        builder: (_, _) => const ContestLessonPage(),
      ),
      GoRoute(
        path: ZaveRoutes.pricing,
        builder: (_, _) => const Scaffold(body: Text('PLANS')),
      ),
      GoRoute(
        path: ZaveRoutes.contestComment,
        builder: (_, _) => const Scaffold(body: Text('THE COMMENT')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[contestRepositoryProvider.overrideWithValue(repo)],
      // As the app's container: a failed read stays failed.
      retry: (int retryCount, Object error) => null,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await _settle(tester);
  return router;
}

/// Every answer crosses a few frames — a future, a rebuild, a still. Pumped
/// in steps rather than settled: the outline shimmers, and a shimmer never
/// settles.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 30));
  }
}

/// Scroll it to the middle of the screen, then tap it: the result bar sits
/// over the foot of the question.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder.first), alignment: 0.5);
  await tester.pump();
  await tester.tap(finder.first);
  await _settle(tester);
}

/// A finished day of fifteen: [right] of them right, each paid unless
/// [paid] is false.
TodayQuiz _finished({int right = 12, bool paid = true, bool paused = false}) {
  final List<PublicQuizItem> questions = <PublicQuizItem>[
    for (int i = 0; i < 15; i++)
      PublicQuizItem(
        id: i % 3 == 2 ? 'ai-11-${i ~/ 3 + 1}' : 'qz-b1-${i + 1}',
        skill: QuizSkill.values[i % 4],
        prompt: 'Question ${i + 1}',
        options: <String>['a$i', 'b$i', 'c$i', 'd$i'],
      ),
  ];
  // The wrong ones on the even questions first — 2, 4, 6 … — so the steps
  // have a wrong answer to reopen near the top.
  final Set<int> wrong = <int>[
    for (int i = 1; i < 15; i += 2) i,
    for (int i = 0; i < 15; i += 2) i,
  ].take(15 - right).toSet();
  return TodayQuiz(
    status: QuizStatus.ready,
    day: 11,
    band: 'B1',
    started: true,
    tomorrow: true,
    ownQuestions: 5,
    questions: questions,
    answered: <QuizAnswerView>[
      for (int i = 0; i < 15; i++)
        QuizAnswerView(
          itemId: questions[i].id,
          value: wrong.contains(i) ? 'a$i' : 'b$i',
          correct: !wrong.contains(i),
          correctOption: 'b$i',
          explain: 'Why b$i.',
          pointsApplied: paid ? (wrong.contains(i) ? -4 : 12) : null,
        ),
    ],
    completed: true,
    score: QuizScore(
      correct: right,
      wrong: 15 - right,
      points: paid ? right * 12 - (15 - right) * 4 + (right >= 9 ? 20 : 0) : 0,
    ),
    finishBonus: const FinishBonus(points: 20, minCorrect: 9),
    scoringPaused: paused,
  );
}

ContestOverview _overview({required int streak}) => ContestOverview(
  contest: ContestInfo(
    startsAt: DateTime.utc(2026, 10, 31, 18, 30),
    endsAt: DateTime.utc(2027, 2, 8, 18, 30),
    firstDayKey: '2026-11-01',
    lastDayKey: '2027-02-08',
  ),
  phase: ContestPhase.running,
  dayNumber: 11,
  entry: ContestEntryView(
    joinedAt: DateTime.utc(2026, 11, 1, 4),
    streak: streak,
  ),
);

/// One answer from the server for each read the page makes.
class _Stub implements ContestRepository {
  _Stub({
    this.quiz,
    this.overview,
    this.path = const ContestPath(),
    this.fail,
    this.hold,
  });

  TodayQuiz? quiz;
  ContestOverview? overview;
  ContestPath path;

  /// Every read and the open refuse with this.
  Object? fail;

  /// The open waits on this.
  Completer<void>? hold;

  @override
  Future<TodayQuiz> startLesson() async {
    final Completer<void>? h = hold;
    if (h != null) await h.future;
    final Object? f = fail;
    if (f != null) throw f;
    return quiz!;
  }

  @override
  Future<TodayQuiz> fetchTodayQuiz() async {
    final Object? f = fail;
    if (f != null && f is! ContestNotRunning) throw f;
    return quiz!;
  }

  @override
  Future<ContestOverview?> fetchOverview() async => overview;

  @override
  Future<ContestPath> fetchPath() async => path;

  @override
  Future<BoardResult> fetchBoard({int? limit}) async => const BoardResult();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used here');
}
