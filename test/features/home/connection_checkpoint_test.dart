import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/home/application/connections_controller.dart';
import 'package:plexaverse/features/home/data/connections_repositories.dart';
import 'package:plexaverse/features/home/domain/connections_repository.dart';
import 'package:plexaverse/features/home/presentation/widgets/connection_checkpoint.dart';
import 'package:plexaverse/features/home/presentation/widgets/connection_series_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The roadmap's weekly connections check-in, held to the web's
/// `ConnectionCheckpoint` (`__tests__/components/connection-checkpoint.test.tsx`
/// pins the same behaviour there) and the LandingRoadmap / LandingRoadmapStates
/// boards: when it asks, what it says, what it sends, and what an answer turns
/// into.
void main() {
  const String why =
      'Connection growth is how your connect and invite levels show up over '
      'time.';

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<void> pump(
    WidgetTester tester,
    ConnectionsRepository repo, {
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(375, 667) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [connectionsRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: ConnectionCheckpoint()),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  /// The count and the word under it, as the card prints them.
  void expectCount(WidgetTester tester, String count) {
    expect(find.text(count), findsOneWidget);
    expect(find.text('connections'), findsOneWidget);
  }

  /// Every string on screen, rich text included.
  String allText(WidgetTester tester) => tester
      .widgetList<RichText>(find.byType(RichText))
      .map((RichText t) => t.text.toPlainText())
      .join('\n');

  group('asking', () {
    testWidgets('asks when there is no reading, and says where and why', (
      WidgetTester tester,
    ) async {
      await pump(tester, _Repo(const ConnectionSummary()));

      expect(
        find.text('How many connections do you have now?'),
        findsOneWidget,
      );
      expect(find.text('$why One number a week is enough.'), findsOneWidget);
      expect(
        find.text(
          'Find it on your LinkedIn profile under your name, or in My '
          'Network → Connections.',
        ),
        findsOneWidget,
      );
      expect(find.text('Not now'), findsOneWidget);
      expect(find.text('e.g. 480'), findsOneWidget);
      // When "Not now" would ask again (the board).
      expect(find.text('Not now asks again in 3 days.'), findsOneWidget);
      // The one white pill of the view.
      expect(find.widgetWithText(PrimaryButton, 'Save'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('asks again once the reading is over a week old', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        _Repo(_summaryOf(<ConnectionReading>[_reading(1240, daysAgo: 8)])),
      );

      expect(
        find.text('How many connections do you have now?'),
        findsOneWidget,
      );
      // The last answer is the placeholder, grouped as LinkedIn prints it.
      expect(find.text('1,240'), findsOneWidget);
    });

    testWidgets('a reading from this week shows the figure, not the question', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        _Repo(_summaryOf(<ConnectionReading>[_reading(1240, daysAgo: 2)])),
      );

      expect(find.text('How many connections do you have now?'), findsNothing);
      expectCount(tester, '1,240');
    });

    testWidgets('holds its place while the first read is in flight', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final _Repo repo = _Repo(const ConnectionSummary())
        ..pending = Completer<ConnectionSummary>();
      await pump(tester, repo, settle: false);

      expect(find.byType(LandingSkeleton), findsOneWidget);
      expect(find.bySemanticsLabel('Loading your connections'), findsOneWidget);
      expect(find.text('How many connections do you have now?'), findsNothing);
      semantics.dispose();
      repo.pending!.complete(const ConnectionSummary());
      await tester.pumpAndSettle();
      expect(
        find.text('How many connections do you have now?'),
        findsOneWidget,
      );
    });

    testWidgets('a read that failed still asks rather than leaving a hole', (
      WidgetTester tester,
    ) async {
      await pump(tester, _Repo(const ConnectionSummary())..readFails = true);
      expect(
        find.text('How many connections do you have now?'),
        findsOneWidget,
      );
    });
  });

  group('saving', () {
    testWidgets('saves a typed number, commas and all', (
      WidgetTester tester,
    ) async {
      final _Repo repo = _Repo(const ConnectionSummary());
      await pump(tester, repo);

      await tester.enterText(find.byType(TextField), '1,240');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repo.recorded, <int>[1240]);
      // The answer turns into the figure.
      expect(find.text('How many connections do you have now?'), findsNothing);
      expectCount(tester, '1,240');
      expect(
        find.text('First reading — growth shows from next week.'),
        findsOneWidget,
      );
    });

    testWidgets("refuses a number past LinkedIn's 30,000 cap without sending", (
      WidgetTester tester,
    ) async {
      final _Repo repo = _Repo(const ConnectionSummary());
      await pump(tester, repo);

      await tester.enterText(find.byType(TextField), '30001');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repo.recorded, isEmpty);
      expect(
        find.text('Enter a whole number between 0 and 30,000.'),
        findsOneWidget,
      );

      // Typing again clears the sentence: it described the last attempt.
      await tester.enterText(find.byType(TextField), '300');
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a whole number between 0 and 30,000.'),
        findsNothing,
      );
    });

    testWidgets('an empty answer is not sent, and Save and Done say why', (
      WidgetTester tester,
    ) async {
      final _Repo repo = _Repo(const ConnectionSummary());
      await pump(tester, repo);

      // Save is never greyed out (the board): an empty one is answered.
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repo.recorded, isEmpty);
      expect(
        find.text('Enter a whole number between 0 and 30,000.'),
        findsOneWidget,
      );
      // The alert stands in for "Not now asks again".
      expect(find.text('Not now asks again in 3 days.'), findsNothing);

      // Typing clears it; emptied again, Done answers the same way.
      await tester.enterText(find.byType(TextField), '3');
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a whole number between 0 and 30,000.'),
        findsNothing,
      );
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();

      await tester.showKeyboard(find.byType(TextField));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(repo.recorded, isEmpty);
      expect(
        find.text('Enter a whole number between 0 and 30,000.'),
        findsOneWidget,
      );
    });

    testWidgets("the server's refusal is said in its words", (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        _Repo(const ConnectionSummary())
          ..refusal = const ConnectionsInvalid(
            'That number is not one we keep.',
          ),
      );

      await tester.enterText(find.byType(TextField), '480');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('That number is not one we keep.'), findsOneWidget);
      // A refusal is not retried as it stands: the button stays "Save".
      expect(find.text('Try again'), findsNothing);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('any other failure is one plain sentence, never an exception', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        _Repo(const ConnectionSummary())..refusal = StateError('socket closed'),
      );

      await tester.enterText(find.byType(TextField), '480');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // LandingRoadmapStates "Could not save": the question, the number
      // still in the field, the alert and "Try again" — nothing else.
      expect(
        find.text('Could not save that. Your number is still here.'),
        findsOneWidget,
      );
      expect(allText(tester), isNot(contains('socket closed')));
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('480'), findsOneWidget);
      expect(find.text('$why One number a week is enough.'), findsNothing);
      expect(
        find.text(
          'Find it on your LinkedIn profile under your name, or in My '
          'Network → Connections.',
        ),
        findsNothing,
      );
    });

    testWidgets('"Try again" sends the same number again', (
      WidgetTester tester,
    ) async {
      final _Repo repo = _Repo(const ConnectionSummary())
        ..refusal = StateError('socket closed');
      await pump(tester, repo);

      await tester.enterText(find.byType(TextField), '480');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      repo.refusal = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(repo.recorded, <int>[480]);
      expectCount(tester, '480');
    });
  });

  group('not now', () {
    testWidgets('puts it away, and the snooze outlives the screen', (
      WidgetTester tester,
    ) async {
      await pump(tester, _Repo(const ConnectionSummary()));

      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      // Snoozed before ever answering: one line to add it, never an empty
      // card.
      expect(find.text('How many connections do you have now?'), findsNothing);
      expect(find.text('Add your connection count'), findsOneWidget);
      expect(find.text(why), findsOneWidget);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final int? until = prefs.getInt(ConnectionPromptSnooze.storageKey);
      expect(until, isNotNull);
      final Duration held = DateTime.fromMillisecondsSinceEpoch(
        until!,
      ).difference(DateTime.now());
      expect(held.inHours, inInclusiveRange(71, 72));

      // A fresh app: a new container reads the snooze back from the device.
      await tester.pumpWidget(const SizedBox.shrink());
      await pump(tester, _Repo(const ConnectionSummary()));
      expect(find.text('How many connections do you have now?'), findsNothing);
      expect(find.text('Add your connection count'), findsOneWidget);
    });

    testWidgets('a snooze that has run out asks again', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        ConnectionPromptSnooze.storageKey: DateTime.now()
            .subtract(const Duration(minutes: 1))
            .millisecondsSinceEpoch,
      });
      await pump(tester, _Repo(const ConnectionSummary()));
      expect(
        find.text('How many connections do you have now?'),
        findsOneWidget,
      );
    });

    testWidgets('snoozed with a stale reading shows when it was last updated', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        ConnectionPromptSnooze.storageKey: DateTime.now()
            .add(const Duration(days: 2))
            .millisecondsSinceEpoch,
      });
      await pump(
        tester,
        _Repo(
          _summaryOf(<ConnectionReading>[
            _fixed(400, '2026-10-01T12:00:00.000Z'),
            _reading(450, daysAgo: 9),
          ], week: null),
        ),
      );

      expect(find.text('How many connections do you have now?'), findsNothing);
      final String text = allText(tester);
      // Not "this week" — nothing was measured this week.
      expect(text, contains('Last updated '));
      expect(text, isNot(contains('this week')));
      expect(text, contains('+50 since 1 Oct'));
    });

    testWidgets('this week\'s count has nothing to press — no Update', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        _Repo(_summaryOf(<ConnectionReading>[_reading(480, daysAgo: 1)])),
      );

      expect(find.text('How many connections do you have now?'), findsNothing);
      expect(find.text('Update'), findsNothing);
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.byType(GhostButton), findsNothing);
      expect(
        find.bySemanticsLabel('Update your connection count'),
        findsNothing,
      );
    });

    testWidgets(
      '"Add your connection count" opens it; Cancel keeps the snooze',
      (WidgetTester tester) async {
        final int until = DateTime.now()
            .add(const Duration(days: 2))
            .millisecondsSinceEpoch;
        SharedPreferences.setMockInitialValues(<String, Object>{
          ConnectionPromptSnooze.storageKey: until,
        });
        await pump(tester, _Repo(const ConnectionSummary()));

        await tester.tap(find.text('Add your connection count'));
        await tester.pumpAndSettle();
        expect(
          find.text('How many connections do you have now?'),
          findsOneWidget,
        );
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Not now'), findsNothing);
        // An opened question is not a snooze to explain.
        expect(find.text('Not now asks again in 3 days.'), findsNothing);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(
          find.text('How many connections do you have now?'),
          findsNothing,
        );
        expect(find.text('Add your connection count'), findsOneWidget);
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        expect(prefs.getInt(ConnectionPromptSnooze.storageKey), until);
      },
    );
  });

  group('the figure', () {
    Future<String> lineFor(
      WidgetTester tester, {
      required int week,
      required int sinceFirst,
    }) async {
      await pump(
        tester,
        _Repo(
          ConnectionSummary(
            reading: _reading(530, daysAgo: 0),
            growth: ConnectionGrowth(
              week: week,
              sinceFirst: sinceFirst,
              firstMeasuredAt: '2026-10-01T12:00:00.000Z',
              daysCovered: 42,
              readings: 4,
            ),
            history: <ConnectionReading>[
              _fixed(480, '2026-10-01T12:00:00.000Z'),
              _reading(530, daysAgo: 0),
            ],
          ),
        ),
      );
      return allText(tester);
    }

    testWidgets('shows the week, the change since the first, and a line', (
      WidgetTester tester,
    ) async {
      final String text = await lineFor(tester, week: 25, sinceFirst: 50);
      expectCount(tester, '530');
      expect(text, contains('+25 this week · +50 since 1 Oct'));
      expect(find.byType(ConnectionSeriesChart), findsOneWidget);
      expect(chartDrawn(), findsOneWidget);
      expect(find.text(why), findsOneWidget);
      expect(find.text('Update'), findsNothing);
    });

    testWidgets('the graph is one accessible name for the whole chart', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await lineFor(tester, week: 25, sinceFirst: 50);
      expect(
        find.bySemanticsLabel('Connections over time: 480 to 530'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('says a drop plainly, with a real minus sign', (
      WidgetTester tester,
    ) async {
      final String text = await lineFor(tester, week: -12, sinceFirst: -12);
      expect(text, contains('−12 this week · −12 since 1 Oct'));
    });

    testWidgets('calls no movement "No change"', (WidgetTester tester) async {
      final String text = await lineFor(tester, week: 0, sinceFirst: 0);
      expect(text, contains('No change this week · no change since 1 Oct'));
    });

    testWidgets('does not invent growth from a single reading', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        _Repo(_summaryOf(<ConnectionReading>[_reading(480, daysAgo: 1)])),
      );
      expect(
        find.text('First reading — growth shows from next week.'),
        findsOneWidget,
      );
      expect(allText(tester), isNot(contains('this week')));
      expect(chartDrawn(), findsNothing);
      // When the one reading was logged, in the board's mono line.
      expect(find.textContaining('Last updated '), findsOneWidget);
    });
  });

  group('the series', () {
    test('is placed by date, oldest first, whatever order it arrives in', () {
      final List<({DateTime at, double value})> points =
          connectionSeries(<ConnectionReading>[
            _fixed(530, '2026-11-20T10:00:00.000Z'),
            _fixed(480, '2026-10-01T10:00:00.000Z'),
            _fixed(500, '2026-10-03T10:00:00.000Z'),
          ]);
      expect(points.map((p) => p.value), <double>[480, 500, 530]);
      // The dates ride along, so the chart can space a burst of readings
      // apart from a seven-week gap.
      expect(points.map((p) => p.at), <DateTime>[
        DateTime.parse('2026-10-01T10:00:00.000Z'),
        DateTime.parse('2026-10-03T10:00:00.000Z'),
        DateTime.parse('2026-11-20T10:00:00.000Z'),
      ]);
    });

    test('drops a reading whose date does not read', () {
      expect(
        connectionSeries(<ConnectionReading>[
          _fixed(480, 'not a date'),
          _fixed(500, '2026-10-03T10:00:00.000Z'),
        ]),
        hasLength(1),
      );
    });

    testWidgets('draws nothing with fewer than two dated readings', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConnectionSeriesChart(
            readings: <ConnectionReading>[
              _fixed(480, 'not a date'),
              _fixed(500, '2026-10-03T10:00:00.000Z'),
            ],
          ),
        ),
      );
      expect(chartDrawn(), findsNothing);
    });
  });
}

/// The series chart's drawing, if it drew one.
Finder chartDrawn() => find.descendant(
  of: find.byType(ConnectionSeriesChart),
  matching: find.byType(CustomPaint),
);

ConnectionReading _reading(int count, {required int daysAgo}) =>
    ConnectionReading(
      count: count,
      measuredAt: DateTime.now()
          .subtract(Duration(days: daysAgo))
          .toUtc()
          .toIso8601String(),
    );

ConnectionReading _fixed(int count, String at) =>
    ConnectionReading(count: count, measuredAt: at);

/// A summary shaped as the server would send it for [history], with the week
/// figure given rather than computed (the arithmetic has its own test).
ConnectionSummary _summaryOf(List<ConnectionReading> history, {int? week = 0}) {
  final ConnectionReading first = history.first;
  final ConnectionReading last = history.last;
  return ConnectionSummary(
    reading: last,
    growth: ConnectionGrowth(
      week: history.length > 1 ? week : 0,
      sinceFirst: last.count - first.count,
      firstMeasuredAt: first.measuredAt,
      readings: history.length,
    ),
    history: history,
  );
}

/// Answers [summary], records every save, and refuses when told to.
class _Repo implements ConnectionsRepository {
  _Repo(this.summary);

  ConnectionSummary summary;
  final List<int> recorded = <int>[];

  /// Holds the read open until completed, when set.
  Completer<ConnectionSummary>? pending;
  bool readFails = false;
  Object? refusal;

  @override
  Future<ConnectionSummary> fetchSummary() async {
    if (pending case final Completer<ConnectionSummary> c) return c.future;
    if (readFails) throw const ConnectionsUnavailable();
    return summary;
  }

  @override
  Future<void> record(int count) async {
    if (refusal case final Object e) throw e;
    recorded.add(count);
    summary = _summaryOf(<ConnectionReading>[_reading(count, daysAgo: 0)]);
  }
}
