import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/network/dio_client.dart';
import 'package:plexaverse/core/network/interceptors/error_interceptor.dart';
import 'package:plexaverse/features/home/application/roadmap_days_controller.dart';
import 'package:plexaverse/features/home/data/home_repositories.dart';
import 'package:plexaverse/features/home/domain/home_repository.dart';
import 'package:plexaverse/features/home/domain/roadmap_planets.dart';
import 'package:plexaverse/features/home/presentation/widgets/planet_days_sheet.dart';

/// The roadmap's planet's days sheet (LandingRoadmapPlanetDays; the
/// web's PlanetDaysSheet, `GET /roadmap/days`): newest first, today the
/// pill, a day with no figure draws none (never 0%), notes as one line,
/// "Show earlier days" asks for 14 more and keeps the days on a failure.
void main() {
  group('the words', () {
    test('are the web\'s', () {
      expect(dayKeyShort('2026-11-26'), 'Thu 26 Nov');
      expect(dayKeyWeekdayDate('2026-11-25'), 'Wed 25');
      expect(daysRangeCaption(4, 9), 'Days 4–9');
      expect(daysRangeCaption(9, 9), 'Day 9');
      expect(
        dayNotesLine(<String>['post published', 'logged 612 connections']),
        'Post published · logged 612 connections',
      );
      expect(dayNotesLine(const <String>[]), '');
    });
  });

  group('the wire', () {
    test(
      'asks with ?behind= and reads the envelope; data null is null',
      () async {
        final _Canned ok = _Canned(200, <String, dynamic>{
          'data': <String, dynamic>{
            'today': 5,
            'todayKey': '2026-11-25',
            'days': <Map<String, dynamic>>[
              <String, dynamic>{
                'day': 5,
                'dayKey': '2026-11-25',
                'figure': <String, dynamic>{
                  'done': 1,
                  'offered': 5,
                  'percent': 20,
                },
                'notes': <String>['post published'],
              },
              <String, dynamic>{
                'day': 6,
                'dayKey': '2026-11-26',
                'figure': null,
                'notes': <String>[],
              },
            ],
          },
          'error': null,
        });
        final RoadmapDays? days = await _repo(ok).fetchRoadmapDays(27);
        expect(ok.seen.single.path, '/roadmap/days');
        expect(ok.seen.single.queryParameters['behind'], 27);
        expect(days!.today, 5);
        expect(days.days.first.figure!.percent, 20);
        expect(days.days.last.figure, isNull);

        final RoadmapDays? none = await _repo(
          _Canned(200, <String, dynamic>{'data': null, 'error': null}),
        ).fetchRoadmapDays(13);
        expect(none, isNull);
      },
    );

    test('a failure is HomeUnavailable', () async {
      await expectLater(
        _repo(
          _Canned(500, <String, dynamic>{
            'data': null,
            'error': <String, dynamic>{'code': 'INTERNAL', 'message': 'x'},
          }),
        ).fetchRoadmapDays(13),
        throwsA(isA<HomeUnavailable>()),
      );
    });
  });

  group('the sheet', () {
    final RoadmapPlanet mercury = roadmapPlanets.first;

    Future<_Repo> pump(WidgetTester tester, {bool failMore = false}) async {
      final _Repo repo = _Repo(failMore: failMore);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [homeRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: Scaffold(body: PlanetDaysSheet(planet: mercury)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('draws the planet, today and the days newest first', (
      WidgetTester tester,
    ) async {
      await pump(tester);
      expect(find.text('${mercury.name}’s days'), findsOneWidget);
      expect(
        find.text('What you did each day. Days ahead stay blank.'),
        findsOneWidget,
      );
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('1/5 · 20%'), findsOneWidget);
      expect(find.text('5/5 · 100%'), findsOneWidget);
      expect(
        find.text('Post published · logged 612 connections'),
        findsOneWidget,
      );
      // Day 19 (ahead) above Today above day 17.
      final double ahead = tester.getTopLeft(find.text('Day 19')).dy;
      final double today = tester.getTopLeft(find.text('Today')).dy;
      final double behind = tester.getTopLeft(find.text('Day 17')).dy;
      expect(ahead < today && today < behind, isTrue);
      // A day with no figure draws no 0%.
      expect(find.textContaining('0/'), findsNothing);
    });

    testWidgets('Show earlier days asks for 14 more', (
      WidgetTester tester,
    ) async {
      final _Repo repo = await pump(tester);
      expect(repo.asked, <int>[13]);
      await tester.tap(find.text('Show earlier days'));
      await tester.pumpAndSettle();
      expect(repo.asked, <int>[13, 27]);
    });

    testWidgets('a failed longer read keeps the days and offers Try again', (
      WidgetTester tester,
    ) async {
      final _Repo repo = await pump(tester, failMore: true);
      await tester.tap(find.text('Show earlier days'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      expect(
        find.text(
          'Couldn’t load earlier days. Your days above are still here.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(repo.asked, <int>[13, 27, 27]);
    });

    test('the controller starts at 13', () async {
      final ProviderContainer c = ProviderContainer(
        overrides: [homeRepositoryProvider.overrideWithValue(_Repo())],
      );
      addTearDown(c.dispose);
      final RoadmapDaysState s = await c.read(
        roadmapDaysControllerProvider.future,
      );
      expect(s.behind, 13);
    });
  });
}

class _Repo implements HomeRepository {
  _Repo({this.failMore = false});

  final bool failMore;
  final List<int> asked = <int>[];

  @override
  Future<RoadmapDays?> fetchRoadmapDays(int behind) async {
    asked.add(behind);
    if (failMore && behind > 13) throw const HomeUnavailable();
    return RoadmapDays(
      today: 18,
      todayKey: '2026-11-25',
      days: <RoadmapDayRecord>[
        for (int d = 18 - behind; d <= 19; d++)
          if (d >= 1)
            RoadmapDayRecord(
              day: d,
              dayKey: '2026-11-${(7 + d).toString().padLeft(2, '0')}',
              figure: d == 18
                  ? const RoadmapDayFigure(done: 1, offered: 5, percent: 20)
                  : d == 17
                  ? const RoadmapDayFigure(done: 5, offered: 5, percent: 100)
                  : null,
              notes: d == 16
                  ? const <String>['post published', 'logged 612 connections']
                  : const <String>[],
            ),
      ],
    );
  }

  @override
  Future<RoadmapProgress> fetchRoadmapProgress() => throw UnimplementedError();

  @override
  Future<LevelsFinished> fetchLevelsFinished() => throw UnimplementedError();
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

ApiHomeRepository _repo(_Canned adapter) {
  final Dio dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter
    ..interceptors.add(ErrorInterceptor());
  return ApiHomeRepository(DioClient(dio));
}
