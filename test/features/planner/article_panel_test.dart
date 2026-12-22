import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/planner/domain/article_blocks.dart';
import 'package:plexaverse/features/planner/domain/weekly_article.dart';
import 'package:plexaverse/features/planner/presentation/sheets/article_sheet.dart';

/// The newsletter panel as the web's SundayArticlePanel draws it.
void main() {
  group('article blocks (lib/article-blocks.ts)', () {
    const String body =
        'Intro line one\nstill the intro.\n\n'
        '## The first week\n\n'
        'A **bold** claim and an *aside*.\n\n'
        '- one\n- **two**\n\n'
        '### Smaller';

    test('headings, paragraphs and bullets', () {
      final List<ArticleBlock> b = parseArticleBlocks(body);
      expect(b, hasLength(5));
      expect(
        (b[0] as ArticleParagraph).text,
        'Intro line one still the intro.',
      );
      expect((b[1] as ArticleH2).text, 'The first week');
      expect((b[3] as ArticleBullets).items, <String>['one', '**two**']);
      expect((b[4] as ArticleH3).text, 'Smaller');
      expect(articleSections(b), 1);
    });

    test('plain text drops the markers and counts no bullet glyph', () {
      final List<ArticleBlock> b = parseArticleBlocks(body);
      final String plain = blocksToPlain(b);
      expect(plain, contains('A bold claim and an aside.'));
      expect(plain, contains('• one\n• two'));
      expect(plain, isNot(contains('**')));
      expect(countArticleWords(b), 18);
    });

    test('inline runs: bold wins over italic', () {
      expect(inlineRuns('a **b** c'), <InlineRun>[
        (text: 'a ', bold: false, italic: false),
        (text: 'b', bold: true, italic: false),
        (text: ' c', bold: false, italic: false),
      ]);
    });
  });

  test('the reminder reads as the web’s en-US time', () {
    expect(reminderClock(DateTime(2026, 12, 17, 9)), '9:00 AM');
    expect(reminderClock(DateTime(2026, 12, 17, 20, 5)), '8:05 PM');
    expect(reminderClock(DateTime(2026, 12, 17, 0, 30)), '12:30 AM');
  });

  const WeeklyArticle ready = WeeklyArticle(
    id: 'a1',
    weekNumber: 3,
    season: 1,
    title: 'How I say no to a dashboard',
  );

  Future<void> pumpActions(
    WidgetTester tester, {
    WeeklyArticle article = ready,
    bool needsNewsletter = false,
    bool copied = false,
    bool failed = false,
  }) async {
    tester.view.physicalSize = const Size(800, 1600) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ArticleActions(
              article: article,
              published: article.isPublished,
              needsNewsletter: needsNewsletter,
              titleCopied: false,
              articleCopied: copied,
              copyFailed: failed,
              publicProfileOn: false,
              marking: false,
              reminder: const Text('reminder'),
              onCopyTitle: () {},
              onCopyArticle: () {},
              onOpenEditor: () {},
              onMarkPublished: () {},
              onDone: () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('ready: copy, the editor, I published it, the reminder', (
    tester,
  ) async {
    await pumpActions(tester);
    expect(find.text('Copy title'), findsOneWidget);
    expect(find.text('Copy article'), findsOneWidget);
    expect(find.text('Open LinkedIn’s editor'), findsOneWidget);
    expect(find.text('I published it'), findsOneWidget);
    expect(find.text('reminder'), findsOneWidget);
    expect(find.text(manualRouteStep), findsOneWidget);
    expect(find.text('Done'), findsNothing);
  });

  testWidgets('copied: never claims the formatting was kept', (tester) async {
    await pumpActions(tester, copied: true);
    expect(find.text('Copied'), findsOneWidget);
    expect(find.textContaining('formatting kept'), findsNothing);
  });

  testWidgets('a blocked clipboard says how to copy by hand', (tester) async {
    await pumpActions(tester, failed: true);
    expect(find.textContaining('copy it by hand'), findsOneWidget);
  });

  testWidgets('no newsletter yet: everything waits for its name', (
    tester,
  ) async {
    await pumpActions(tester, needsNewsletter: true);
    expect(find.text('reminder'), findsNothing);
    final Finder copy = find.ancestor(
      of: find.text('Copy article'),
      matching: find.byWidgetPredicate(
        (Widget w) => w.runtimeType.toString() == 'PrimaryButton',
      ),
    );
    expect(copy, findsOneWidget);
    expect((tester.widget(copy) as dynamic).onPressed, isNull);
  });

  testWidgets('published: Done, nothing to copy', (tester) async {
    await pumpActions(
      tester,
      article: ready.copyWith(
        status: 'published',
        publishedAt: '2026-12-17T10:00:00.000Z',
      ),
    );
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Copy article'), findsNothing);
    expect(find.text('I published it'), findsNothing);
  });

  testWidgets('the editor’s steps name the newsletter on a first article', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ArticleHandoffSheet(
                copied: true,
                firstEdition: true,
                newsletterName: 'The Onboarding Letter',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Article copied'), findsOneWidget);
    expect(find.text('Open LinkedIn\'s article editor'), findsOneWidget);
    expect(
      find.textContaining('Create a newsletter', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('The Onboarding Letter', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('the body: title, subtitle, words and sections', (tester) async {
    tester.view.physicalSize = const Size(800, 1800) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ArticleBody(
              article: ready.copyWith(subtitle: 'Why less is more.'),
              blocks: parseArticleBlocks('## One\n\nTwo words.'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('How I say no to a dashboard'), findsOneWidget);
    expect(find.text('Why less is more.'), findsOneWidget);
    expect(find.text('3 words'), findsOneWidget);
    expect(find.text('1 sections'), findsOneWidget);
  });
}
