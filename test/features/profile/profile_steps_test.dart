import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/network/dio_client.dart';
import 'package:plexaverse/core/network/interceptors/error_interceptor.dart';
import 'package:plexaverse/features/profile/data/profile_steps_repository.dart';
import 'package:plexaverse/features/profile/domain/profile_steps.dart';
import 'package:plexaverse/features/profile/presentation/pages/profile_steps_page.dart';

/// "Your LinkedIn profile": the headline, About and banner, written with
/// Plexa (`/profile-steps/**`) and finished when saved here.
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

    test('a plan refusal reads as a limit, in the server\'s words', () async {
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
          isA<ProfileStepFailure>()
              .having((ProfileStepFailure f) => f.limit, 'limit', isTrue)
              .having(
                (ProfileStepFailure f) => f.message,
                'message',
                'You have used this week’s drafts.',
              ),
        ),
      );
    });
  });

  group('the page', () {
    Future<FakeProfileStepsRepository> pump(
      WidgetTester tester, {
      ProfileStepFailure? refuse,
    }) async {
      final FakeProfileStepsRepository repo = FakeProfileStepsRepository(
        latency: Duration.zero,
        refuse: refuse,
      );
      await tester.binding.setSurfaceSize(const Size(390, 4000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [profileStepsRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: ProfileStepsPage()),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('a rewrite picked and pasted is saved', (
      WidgetTester tester,
    ) async {
      final FakeProfileStepsRepository repo = await pump(tester);
      expect(find.text('Your LinkedIn profile'), findsOneWidget);
      await tester.tap(find.text('Write me better ones'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Proof: not yet.'), findsOneWidget);
      const String pick =
          'Data analyst for retail teams | Reports a manager acts on';
      await tester.tap(find.text(pick));
      await tester.pumpAndSettle();
      await tester.tap(find.text('I’ve pasted it').first);
      await tester.pumpAndSettle();
      expect(repo.writes, <String>['grade', 'headline:$pick']);
      expect(find.text('Saved. This one’s done.'), findsOneWidget);
    });

    testWidgets('the About is drafted, then the banner marked updated', (
      WidgetTester tester,
    ) async {
      final FakeProfileStepsRepository repo = await pump(tester);
      await tester.tap(find.text('Draft my About'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Most sales reports'), findsOneWidget);
      await tester.tap(find.text('Write lines for me'));
      await tester.pumpAndSettle();
      expect(find.text('Reports a manager acts on'), findsOneWidget);
      await tester.tap(find.text('I’ve updated my banner'));
      await tester.pumpAndSettle();
      expect(repo.writes, <String>['draft:about', 'draft:banner', 'banner']);
    });

    testWidgets('a refusal is said beside its step', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        refuse: const ProfileStepFailure(
          'You have used this week’s drafts.',
          limit: true,
        ),
      );
      await tester.tap(find.text('Write me better ones'));
      await tester.pumpAndSettle();
      expect(find.text('You have used this week’s drafts.'), findsOneWidget);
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
