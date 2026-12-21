import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/planner/domain/weekly_article.dart';
import 'package:plexaverse/features/planner/presentation/sheets/article_sheet.dart';

/// LandingPlannerArticle: "Not marked, from Fri", "Not this week", "Marked as
/// published", the link sheet and "Read and edit".
void main() {
  const WeeklyArticle ready = WeeklyArticle(
    id: 'a1',
    weekNumber: 3,
    season: 1,
    title: 'How I say no to a dashboard',
  );
  final DateTime thursday = DateTime(2026, 12, 17);

  Future<void> pump(
    WidgetTester tester,
    WeeklyArticle article, {
    required DateTime now,
    VoidCallback? onSkip,
  }) async {
    tester.view.physicalSize = const Size(800, 1800) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ArticleSteps(
                state: ArticleState(article: article, newsletterName: 'Notes'),
                weekLine: 'Week 3 of 5',
                words: 1380,
                day: thursday,
                publicProfileOn: false,
                now: now,
                onSkip: onSkip,
                onCopyTitle: () {},
                onCopyArticle: () {},
                onOpenEditor: () {},
                onMarkPublished: () {},
                onNameNewsletter: () {},
                onSetReminder: () {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('on its day: the steps and the reminder', (tester) async {
    await pump(tester, ready, now: thursday);
    expect(find.text('Ready to copy into LinkedIn'), findsOneWidget);
    expect(find.text('Set a reminder'), findsOneWidget);
    expect(find.text('Not this week'), findsNothing);
  });

  testWidgets('from Friday, unmarked: I published it or Not this week', (
    tester,
  ) async {
    int skips = 0;
    await pump(
      tester,
      ready,
      now: DateTime(2026, 12, 18, 9),
      onSkip: () => skips++,
    );
    expect(find.text('Not marked as published'), findsOneWidget);
    expect(
      find.text(
        'Thursday has passed and the article isn’t marked. If it went out, '
        'mark it so it counts.',
      ),
      findsOneWidget,
    );
    expect(find.text('Set a reminder'), findsNothing);
    await tester.tap(find.text('Not this week'));
    expect(skips, 1);
  });

  testWidgets('Not this week: still markable until Saturday', (tester) async {
    await pump(
      tester,
      ready.copyWith(status: 'skipped'),
      now: DateTime(2026, 12, 18, 9),
    );
    expect(
      find.text(
        'Not counted as published. You can still mark it until Sat 19 Dec.',
      ),
      findsOneWidget,
    );
    expect(find.text('I published it'), findsWidgets);
  });

  testWidgets('published with a link: when, and View on LinkedIn', (
    tester,
  ) async {
    await pump(
      tester,
      ready.copyWith(
        status: 'published',
        publishedAt: DateTime(2026, 12, 17, 20, 40).toUtc().toIso8601String(),
        publishedUrl: 'https://www.linkedin.com/pulse/how-i-say-no',
      ),
      now: DateTime(2026, 12, 18),
    );
    expect(
      find.text('You marked it on Thu 17 Dec at 8:40 pm.'),
      findsOneWidget,
    );
    expect(find.text('View on LinkedIn'), findsOneWidget);
  });

  test('only an https LinkedIn link is kept', () {
    expect(articleLinkOf('https://www.linkedin.com/pulse/x'), isNotNull);
    expect(articleLinkOf('http://www.linkedin.com/pulse/x'), isNull);
    expect(articleLinkOf('https://evil.com/linkedin.com'), isNull);
    expect(articleLinkOf('javascript:alert(1)'), isNull);
  });

  testWidgets('the link sheet refuses a link that is not LinkedIn', (
    tester,
  ) async {
    String? popped = 'unset';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                popped = await showModalBottomSheet<String>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const MarkArticlePublishedSheet(),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'https://example.com/a');
    await tester.tap(find.text('Mark as published'));
    await tester.pump();
    expect(find.textContaining('isn’t a LinkedIn link'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Mark as published'));
    await tester.pumpAndSettle();
    expect(popped, '');
  });

  testWidgets('Read and edit saves only what changed', (tester) async {
    ({String? title, String? body})? saved;
    tester.view.physicalSize = const Size(800, 1800) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ArticleEditSheet(
              title: 'Old title',
              body: 'One two three.',
              onSave: (String? t, String? b) async {
                saved = (title: t, body: b);
                return null;
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('The article · 3 words'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'One two three four.');
    await tester.pump();
    expect(find.text('The article · 4 words'), findsOneWidget);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(saved?.title, isNull);
    expect(saved?.body, 'One two three four.');
  });
}
