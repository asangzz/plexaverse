import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/network/dio_client.dart';
import 'package:plexaverse/core/network/interceptors/error_interceptor.dart';
import 'package:plexaverse/features/profile/application/public_page_controllers.dart';
import 'package:plexaverse/features/profile/data/profile_repositories.dart';
import 'package:plexaverse/features/profile/domain/public_profile.dart';
import 'package:plexaverse/features/profile/presentation/pages/public_article_page.dart';
import 'package:plexaverse/features/profile/presentation/pages/public_profile_view_page.dart';
import 'package:plexaverse/features/profile/presentation/widgets/public_page_sections.dart';

/// Someone's public page in the app (the web's `/<handle>`, read from
/// `GET /profile/<handle>/full`), its newsletter articles, and the owner's
/// page extras (`/user/page-extras`).
void main() {
  group('the wire', () {
    test('reads the whole page and asks for later pages by number', () async {
      final _Canned c = _Canned(200, <String, dynamic>{
        'data': <String, dynamic>{
          'handle': 'riya-kapoor',
          'name': 'Riya Kapoor',
          'headline': 'Data analyst',
          'skills': <String>['SQL', ''],
          'experience': <Map<String, dynamic>>[
            <String, dynamic>{
              'title': 'Analyst',
              'company': 'Co',
              'duration': null,
            },
          ],
          'education': <Map<String, dynamic>>[],
          'followers': 23,
          'viewerFollows': true,
          'isOwner': false,
          'url': 'https://www.plexaverse.com/riya-kapoor',
          'posts': <String, dynamic>{
            'items': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'p1',
                'text': 'Hello',
                'imageUrl': null,
                'publishedAt': '2026-11-23T04:00:00.000Z',
                'linkedinUrl': 'https://www.linkedin.com/feed/update/x',
                'reach': <String, dynamic>{'reactions': 1234, 'comments': null},
              },
            ],
            'page': 2,
            'hasMore': true,
          },
          'articles': <String, dynamic>{
            'items': <dynamic>[],
            'page': 1,
            'hasMore': false,
          },
          'guide': null,
          'extras': <String, dynamic>{
            'results': <Map<String, dynamic>>[
              <String, dynamic>{
                'figure': '6h → 40m',
                'line': 'The report',
                'label': '',
              },
            ],
            'linkedinUrl': 'https://www.linkedin.com/in/riya',
            'bestPosts': <dynamic>[],
          },
        },
        'error': null,
      });
      final PublicPage p = await _repo(
        c,
      ).fetchFullPage('Riya-Kapoor', postsPage: 2);
      expect(c.seen.single.path, '/profile/riya-kapoor/full');
      expect(c.seen.single.queryParameters, <String, dynamic>{'page': 2});
      expect(p.skills, <String>['SQL']);
      expect(p.viewerFollows, isTrue);
      expect(p.posts.page, 2);
      expect(p.posts.hasMore, isTrue);
      expect(reachLine(p.posts.items.single.reach), '1,234 reactions');
      expect(p.extras!.results.single.figure, '6h → 40m');
      expect(p.guide, isNull);
    });

    test('a missing page is ProfileNotFound', () async {
      await expectLater(
        _repo(
          _Canned(404, <String, dynamic>{
            'data': null,
            'error': <String, dynamic>{
              'code': 'NOT_FOUND',
              'message': 'No public profile has that handle.',
            },
          }),
        ).fetchFullPage('nobody'),
        throwsA(isA<ProfileNotFound>()),
      );
    });

    test(
      'extras: a yes sends what to show; PROFILE_NOT_PUBLIC is its own',
      () async {
        final _Canned c = _Canned(200, <String, dynamic>{
          'data': <String, dynamic>{
            'on': true,
            'stale': false,
            'results': <dynamic>[],
            'linkedinUrl': null,
            'profilePublished': true,
          },
          'error': null,
        });
        await _repo(c).savePageExtras(
          show: true,
          results: const <PageResult>[PageResult(figure: '9', line: 'Trained')],
          linkedinUrl: 'https://www.linkedin.com/in/x',
        );
        expect(c.seen.single.method, 'PUT');
        expect(c.seen.single.path, '/user/page-extras');
        expect(c.seen.single.data, <String, dynamic>{
          'show': true,
          'results': <Map<String, dynamic>>[
            <String, dynamic>{'figure': '9', 'line': 'Trained', 'label': ''},
          ],
          'linkedinUrl': 'https://www.linkedin.com/in/x',
        });
        await expectLater(
          _repo(
            _Canned(409, <String, dynamic>{
              'data': null,
              'error': <String, dynamic>{
                'code': 'PROFILE_NOT_PUBLIC',
                'message': 'Publish your page first.',
              },
            }),
          ).savePageExtras(show: true),
          throwsA(isA<ProfileNotPublic>()),
        );
      },
    );
  });

  group('the words', () {
    test('the last line names only what the owner chose', () {
      expect(
        transparencyNote('Riya Kapoor'),
        startsWith('Riya chose to publish this page. It shows only'),
      );
      expect(transparencyNote('Riya'), endsWith('own profile.'));
      expect(
        transparencyNote('Riya', guide: true),
        endsWith('— and, because they chose it too, their free guide.'),
      );
    });

    test(
      'dates are India time, with the year only when it is not this year',
      () {
        final DateTime now = DateTime.utc(2026, 12, 21);
        expect(
          pageDate(DateTime.utc(2026, 11, 22, 20), now: now),
          'Mon 23 Nov',
        );
        expect(
          pageDate(DateTime.utc(2025, 11, 23, 4), now: now),
          'Sun 23 Nov 2025',
        );
      },
    );
  });

  group('the page', () {
    Future<FakeProfileRepository> pump(
      WidgetTester tester,
      String handle,
    ) async {
      final FakeProfileRepository repo = FakeProfileRepository(
        latency: Duration.zero,
        handle: 'priya-sharma',
      );
      await tester.binding.setSurfaceSize(const Size(390, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [profileRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(home: PublicProfileViewPage(handle: handle)),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('a visitor sees the page and can follow', (
      WidgetTester tester,
    ) async {
      final FakeProfileRepository repo = await pump(tester, 'asha-rao');
      expect(find.text('Riya Kapoor'), findsOneWidget);
      expect(find.text('23 followers on Plexaverse'), findsOneWidget);
      expect(find.text('Results'), findsOneWidget);
      expect(
        find.text('Reports people actually read: 5 steps'),
        findsOneWidget,
      );
      expect(find.text('Posts'), findsOneWidget);
      expect(find.text('Newsletter · 1 article'), findsOneWidget);

      await tester.tap(find.text('Follow on Plexaverse'));
      await tester.pumpAndSettle();
      expect(repo.writes, <String>['follow:asha-rao']);
      expect(find.text('Following on Plexaverse'), findsOneWidget);
      expect(find.text('12 followers on Plexaverse'), findsOneWidget);
    });

    testWidgets('Show older posts appends the next page', (
      WidgetTester tester,
    ) async {
      await pump(tester, 'asha-rao');
      expect(find.textContaining('(3)'), findsNothing);
      await tester.ensureVisible(find.text('Show older posts'));
      await tester.tap(find.text('Show older posts'));
      await tester.pumpAndSettle();
      expect(find.textContaining('(7)'), findsOneWidget);
      expect(find.text('Show older posts'), findsNothing);
    });

    testWidgets('the owner sees no Follow', (WidgetTester tester) async {
      await pump(tester, 'priya-sharma');
      expect(find.text('Follow on Plexaverse'), findsNothing);
      expect(find.text('Copy my link'), findsOneWidget);
    });

    testWidgets('a page nobody published says so', (WidgetTester tester) async {
      await pump(tester, 'nobody-here');
      expect(find.text('No public page here'), findsOneWidget);
    });

    testWidgets('an article opens from the newsletter', (
      WidgetTester tester,
    ) async {
      await pump(tester, 'asha-rao');
      await tester.ensureVisible(find.text('Reports people actually read'));
      await tester.tap(find.text('Reports people actually read'));
      await tester.pumpAndSettle();
      expect(find.byType(PublicArticlePage), findsOneWidget);
      expect(find.textContaining('Nobody got to page three'), findsOneWidget);
    });
  });

  test('the extras controller saves and refreshes', () async {
    final FakeProfileRepository repo = FakeProfileRepository(
      latency: Duration.zero,
      handle: 'priya-sharma',
    );
    final ProviderContainer c = ProviderContainer(
      overrides: [profileRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    expect((await c.read(pageExtrasProvider.future)).on, isFalse);
    final bool ok = await c
        .read(pageExtrasActionsProvider.notifier)
        .save(show: true, linkedinUrl: 'not a link');
    expect(ok, isFalse);
    expect(c.read(pageExtrasActionsProvider).error, contains('LinkedIn'));
    expect(
      await c.read(pageExtrasActionsProvider.notifier).save(show: true),
      isTrue,
    );
    expect((await c.read(pageExtrasProvider.future)).on, isTrue);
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

ApiProfileRepository _repo(_Canned adapter) {
  final Dio dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter
    ..interceptors.add(ErrorInterceptor());
  return ApiProfileRepository(DioClient(dio));
}
