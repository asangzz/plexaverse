import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/network/dio_client.dart';
import 'package:plexaverse/core/network/interceptors/error_interceptor.dart';
import 'package:plexaverse/features/profile/data/profile_steps_repository.dart';
import 'package:plexaverse/features/profile/domain/profile_steps.dart';
import 'package:plexaverse/core/plan/plan_limit_sheet.dart';
import 'package:plexaverse/core/plan/plan_refusal.dart';
import 'package:plexaverse/features/profile/data/free_guide_repository.dart';
import 'package:plexaverse/features/profile/presentation/pages/profile_step_chat_page.dart';

/// The LinkedIn profile steps: Plexa's helpers (`/profile-steps/**`), the
/// level's save (`/contest/tasks/profile`) and each step's chat.
void main() {
  group('the wire', () {
    test('a grade reads the checks in order and the rewrites', () async {
      final _Canned c = _Canned(200, <String, dynamic>{
        'data': <String, dynamic>{
          'headline': 'Analyst',
          'checks': <String, dynamic>{
            'what': <String, dynamic>{'pass': true, 'note': 'Clear.'},
            'proof': <String, dynamic>{'pass': false, 'note': 'None.'},
            'number': <String, dynamic>{'pass': false, 'note': 'None.'},
            'length': <String, dynamic>{'pass': true, 'note': '7 of 220.'},
          },
          'rewrites': <Map<String, dynamic>>[
            <String, dynamic>{
              'text': 'Analyst | 5 years',
              'parts': <String>['what', 'number'],
              'length': 17,
            },
          ],
          'remaining': 13,
        },
        'error': null,
      });
      final HeadlineGrade g = await ApiProfileStepsRepository(
        _client(c),
      ).gradeHeadline('Analyst');
      expect(c.seen.single.path, '/profile-steps/headline-grade');
      expect(c.seen.single.data, <String, dynamic>{'headline': 'Analyst'});
      expect(g.checks['what']!.pass, isTrue);
      expect(g.rewrites.single.text, 'Analyst | 5 years');
      expect(
        rewriteMeta(g.rewrites.single.parts, 17),
        'What I do · Number · 17 of 220',
      );
    });

    test('a plan refusal is thrown as the PlanRefusal itself', () async {
      await expectLater(
        ApiProfileStepsRepository(
          _client(
            _Canned(402, <String, dynamic>{
              'data': null,
              'error': <String, dynamic>{
                'code': 'LIMIT_REACHED',
                'message': 'You have used this week’s drafts.',
              },
            }),
          ),
        ).draftAbout(),
        throwsA(
          isA<PlanRefusal>()
              .having((PlanRefusal f) => f.isLimit, 'isLimit', isTrue)
              .having(
                (PlanRefusal f) => f.message,
                'message',
                'You have used this week’s drafts.',
              ),
        ),
      );
    });

    test('a refusal keeps its code (NO_MATERIAL)', () async {
      await expectLater(
        ApiProfileStepsRepository(
          _client(
            _Canned(422, <String, dynamic>{
              'data': null,
              'error': <String, dynamic>{
                'code': 'NO_MATERIAL',
                'message': 'Tell me one story first.',
              },
            }),
          ),
        ).draftBannerLines(),
        throwsA(
          isA<ProfileStepFailure>().having(
            (ProfileStepFailure f) => f.code,
            'code',
            'NO_MATERIAL',
          ),
        ),
      );
    });

    test(
      'a save goes to the level, with the text, and reads the view back',
      () async {
        final _Canned c = _Canned(200, <String, dynamic>{
          'data': <String, dynamic>{
            'result': <String, dynamic>{
              'alreadyDone': false,
              'view': <String, dynamic>{
                'anchorDayKey': '2026-12-20',
                'steps': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'step': 'headline',
                    'title': 'Write your headline',
                    'dayKey': '2026-12-20',
                    'day': 1,
                    'done': true,
                    'when': 'today',
                  },
                  <String, dynamic>{
                    'step': 'about',
                    'title': 'Rewrite your About',
                    'dayKey': '2026-12-21',
                    'day': 2,
                    'done': false,
                    'when': 'ahead',
                  },
                ],
                'headline': 'Analyst | 5 years',
                'about': null,
                'hasGuide': false,
                'guideTitle': null,
              },
            },
          },
          'error': null,
        });
        final ProfileLevelsView v = await ApiProfileStepsRepository(
          _client(c),
        ).saveLevel('headline', 'Analyst | 5 years');
        expect(c.seen.single.path, '/contest/tasks/profile');
        expect(c.seen.single.data, <String, dynamic>{
          'step': 'headline',
          'value': 'Analyst | 5 years',
        });
        expect(v.isDone('headline'), isTrue);
        expect(v.isOpen('about'), isFalse);
        // From the levels the next step waits for its day; from the profile
        // every step is open.
        expect(v.nextAfter('headline'), isNull);
        expect(v.nextAfter('headline', anyDay: true), 'about');
      },
    );
  });

  group('the rules', () {
    test('with no round, done is what is saved; the guide only once made', () {
      const ProfileLevelsView v = ProfileLevelsView(headline: 'Analyst');
      expect(v.isDone('headline'), isTrue);
      expect(v.isDone('about'), isFalse);
      expect(v.isDone('banner'), isFalse);
      expect(v.firstStep(), 'about');
      expect(const ProfileLevelsView(hasGuide: true).isDone('guide'), isTrue);
    });

    test('banner and rewrite meta lines', () {
      expect(bannerMeta('proof', 1), 'Proof · 1 character');
      expect(countOf(594, aboutMax), '594 of 2,600');
      expect(
        rewritesLine(2),
        'Two rewrites, built only from what you told me. I never add a '
        'credential or a figure you did not give me.',
      );
    });
  });

  group('the chat', () {
    const ProfileLevelsView open = ProfileLevelsView(
      steps: <ProfileLevelStep>[
        ProfileLevelStep(step: 'headline', done: false),
        ProfileLevelStep(step: 'about', done: false),
        ProfileLevelStep(step: 'banner', done: false),
        ProfileLevelStep(step: 'guide', done: false),
      ],
      headline: 'Sample: data analyst',
    );

    Future<FakeProfileStepsRepository> pump(
      WidgetTester tester, {
      required String step,
      ProfileStepOrigin origin = ProfileStepOrigin.profile,
      ProfileLevelsView levels = open,
      Object? refuse,
    }) async {
      final FakeProfileStepsRepository repo = FakeProfileStepsRepository(
        latency: Duration.zero,
        levels: levels,
        refuse: refuse,
      );
      await tester.binding.setSurfaceSize(const Size(390, 5000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileStepsRepositoryProvider.overrideWithValue(repo),
            freeGuideRepositoryProvider.overrideWithValue(
              FakeFreeGuideRepository(latency: Duration.zero),
            ),
          ],
          child: MaterialApp(
            home: ProfileStepChatPage(step: step, origin: origin),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('the headline: graded on open, picked, pasted, saved', (
      WidgetTester tester,
    ) async {
      final FakeProfileStepsRepository repo = await pump(
        tester,
        step: 'headline',
      );
      expect(find.text('Write your headline'), findsOneWidget);
      expect(find.textContaining('No proof yet.'), findsOneWidget);
      await tester.tap(find.text('Write me better ones'));
      await tester.pumpAndSettle();
      expect(find.text('Pick the one that sounds like you.'), findsOneWidget);
      const String pick =
          'Sample: I turn sales data into one-page decisions | 5 years in retail';
      await tester.tap(find.text(pick));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use this one'));
      await tester.pumpAndSettle();
      expect(find.text('Paste it on LinkedIn, then tell me.'), findsOneWidget);
      await tester.tap(find.text('I’ve pasted it'));
      await tester.pumpAndSettle();
      expect(repo.writes, <String>['grade', 'save:headline:$pick']);
      expect(find.text('Done. Today’s level is finished.'), findsOneWidget);
      expect(find.text('Back to profile'), findsWidgets);
      expect(find.text('Next: Rewrite your About'), findsOneWidget);
    });

    testWidgets('the chat is anchored to the bottom, its actions pinned '
        'under it (the web\'s ProfileStepShell)', (WidgetTester tester) async {
      await pump(tester, step: 'headline');
      await tester.binding.setSurfaceSize(const Size(390, 1400));
      await tester.pumpAndSettle();
      final Finder log = find.bySemanticsLabel('Conversation with Plexa');
      expect(log, findsOneWidget);
      final Finder button = find.text('Write me better ones');
      // The main action is outside the scrolling log, at the foot.
      expect(
        find.ancestor(of: button, matching: find.byType(Scrollable)),
        findsNothing,
      );
      final double logBottom = tester.getRect(log).bottom;
      expect(tester.getTopLeft(button).dy, greaterThan(logBottom - 1));
      // A short question sits just above its answer: the log's content ends
      // at the log's foot, with the room above it.
      final double asks = tester
          .getBottomLeft(
            find.text(
              'I grade every headline on one formula: what you do and who you help, proof anyone could check, and a number.',
            ),
          )
          .dy;
      expect(asks, greaterThan(tester.getRect(log).top + 200));
    });

    testWidgets('the About: drafted, checked, changed, pasted', (
      WidgetTester tester,
    ) async {
      final FakeProfileStepsRepository repo = await pump(tester, step: 'about');
      await tester.tap(find.text('Draft it'));
      await tester.pumpAndSettle();
      expect(
        find.text('Here’s your About. Does it sound like you?'),
        findsOneWidget,
      );
      expect(find.textContaining('No result with a number'), findsOneWidget);
      await tester.tap(find.text('Shorter'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Your About is updated.'), findsOneWidget);
      await tester.tap(find.text('Looks right'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('I’ve pasted it'));
      await tester.pumpAndSettle();
      expect(repo.writes.first, 'draft:about');
      expect(repo.writes[1], 'refine:about');
      expect(repo.writes.last, startsWith('save:about:Sample: most sales'));
    });

    testWidgets('the About comes back in the box after leaving the step', (
      WidgetTester tester,
    ) async {
      final FakeProfileStepsRepository repo = FakeProfileStepsRepository(
        latency: Duration.zero,
        levels: open,
      );
      final ValueNotifier<bool> shown = ValueNotifier<bool>(true);
      addTearDown(shown.dispose);
      await tester.binding.setSurfaceSize(const Size(390, 5000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileStepsRepositoryProvider.overrideWithValue(repo),
            freeGuideRepositoryProvider.overrideWithValue(
              FakeFreeGuideRepository(latency: Duration.zero),
            ),
          ],
          child: MaterialApp(
            home: ValueListenableBuilder<bool>(
              valueListenable: shown,
              builder: (BuildContext context, bool on, Widget? _) => on
                  ? const ProfileStepChatPage(
                      step: 'about',
                      origin: ProfileStepOrigin.profile,
                    )
                  : const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Draft it'));
      await tester.pumpAndSettle();
      final String drafted = tester
          .widget<TextField>(find.byType(TextField).first)
          .controller!
          .text;
      expect(drafted, isNotEmpty);
      await tester.enterText(find.byType(TextField).first, '$drafted Mine.');
      await tester.pumpAndSettle();

      shown.value = false;
      await tester.pumpAndSettle();
      shown.value = true;
      await tester.pumpAndSettle();

      // Back on the same question, with the learner's own edit — and no
      // second draft spent.
      expect(
        find.text('Here’s your About. Does it sound like you?'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '$drafted Mine.',
      );
      expect(repo.writes.where((String w) => w == 'draft:about'), hasLength(1));
    });

    testWidgets('a wide screen shows how it reads on LinkedIn beside it', (
      WidgetTester tester,
    ) async {
      final FakeProfileStepsRepository repo = FakeProfileStepsRepository(
        latency: Duration.zero,
        levels: open,
      );
      await tester.binding.setSurfaceSize(const Size(1280, 2000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            useFakeBackendProvider.overrideWithValue(true),
            profileStepsRepositoryProvider.overrideWithValue(repo),
            freeGuideRepositoryProvider.overrideWithValue(
              FakeFreeGuideRepository(latency: Duration.zero),
            ),
          ],
          child: const MaterialApp(
            home: ProfileStepChatPage(
              step: 'about',
              origin: ProfileStepOrigin.profile,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('How it reads on LinkedIn'), findsOneWidget);
      expect(find.text('Make your profile a landing page'), findsOneWidget);
      await tester.tap(find.text('Draft it'));
      await tester.pumpAndSettle();
      // The draft in the box is the About in the preview.
      expect(find.text('About'), findsWidgets);
      expect(find.textContaining('Sample: most sales'), findsWidgets);
    });

    testWidgets('the banner: lines on open, one picked, marked up', (
      WidgetTester tester,
    ) async {
      final FakeProfileStepsRepository repo = await pump(
        tester,
        step: 'banner',
      );
      expect(
        find.text('Two lines, each from your own headline. Pick one.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Use this line'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My banner is up'));
      await tester.pumpAndSettle();
      expect(repo.writes, <String>['draft:banner', 'save:banner']);
    });

    testWidgets('from the levels a done step opens on its done screen', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        step: 'headline',
        origin: ProfileStepOrigin.levels,
        levels: const ProfileLevelsView(
          steps: <ProfileLevelStep>[
            ProfileLevelStep(step: 'headline', done: true),
          ],
          headline: 'Sample: analyst',
        ),
      );
      expect(find.text('This one’s done.'), findsOneWidget);
      // The web's phone header: the title and "Headline · 1 of 4".
      expect(find.text('Write your headline'), findsOneWidget);
      expect(find.text('Headline · 1\u00a0of\u00a04'), findsOneWidget);
      expect(find.bySemanticsLabel('Close'), findsOneWidget);
      expect(find.text('Back to levels'), findsWidgets);
    });

    testWidgets('a plan refusal opens the plan sheet', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        step: 'about',
        refuse: const PlanRefusal(
          kind: PlanRefusalKind.limitReached,
          message: 'You have used this week’s drafts.',
        ),
      );
      await tester.tap(find.text('Draft it'));
      await tester.pumpAndSettle();
      expect(find.text('You have used this week’s drafts.'), findsOneWidget);
      expect(find.byType(PlanLimitSheet), findsOneWidget);
    });
  });
}

class _Canned implements HttpClientAdapter {
  _Canned(this.status, this.body);

  final int status;
  final Object body;
  final List<RequestOptions> seen = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

DioClient _client(_Canned adapter) => DioClient(
  Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter
    ..interceptors.add(ErrorInterceptor()),
);
