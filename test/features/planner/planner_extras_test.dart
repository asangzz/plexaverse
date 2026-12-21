import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/planner/application/planner_extras_controllers.dart';
import 'package:plexaverse/features/planner/data/planner_extras_repositories.dart';
import 'package:plexaverse/features/planner/data/planner_repositories.dart';
import 'package:plexaverse/features/planner/domain/planner_extras.dart';
import 'package:plexaverse/features/planner/domain/planner_repository.dart';
import 'package:plexaverse/features/planner/domain/weekly_article.dart';
import 'package:plexaverse/features/planner/presentation/month/month_cards.dart'
    show postAllowanceLine;
import 'package:plexaverse/features/planner/presentation/widgets/planner_extras_panels.dart';
import 'package:plexaverse/features/pricing/domain/allowance.dart';

/// The planner's parity hand-offs (21 Dec 2026): the first plan, Write it
/// now, the first-comment fold, the five openings and the ChatGPT connector.
class _InitFails extends FakePlannerRepository {
  int calls = 0;

  @override
  Future<void> initWeekPlan() async {
    calls++;
    throw const PlannerActionFailure(
      code: 'FAILED',
      message: 'Failed to generate your content plan.',
    );
  }
}

class _ExtrasFails extends FakePlannerExtrasRepository {
  @override
  Future<FirstCommentView> draftFirstComment(
    FirstCommentTarget kind,
    String id, {
    bool force = false,
  }) async => throw const PlannerActionFailure(
    code: 'FAILED',
    message: 'Couldn’t draft the first comment. Try again.',
  );
}

Widget _host(Widget child, List<Override> overrides) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  group('the first plan', () {
    test('fires once per session and says why it failed', () async {
      final _InitFails repo = _InitFails();
      final ProviderContainer c = ProviderContainer(
        overrides: [plannerRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      final FirstPlanController first = c.read(
        firstPlanControllerProvider.notifier,
      );
      await first.ensure();
      await first.ensure();
      expect(repo.calls, 1);
      final FirstPlanState s = c.read(firstPlanControllerProvider);
      expect(s.phase, FirstPlanPhase.failed);
      expect(s.message, 'Failed to generate your content plan.');
      await first.ensure(retry: true);
      expect(repo.calls, 2);
    });
  });

  group('Write it now', () {
    test('writes from the picked post', () async {
      final ProviderContainer c = ProviderContainer(
        overrides: [
          plannerRepositoryProvider.overrideWithValue(FakePlannerRepository()),
        ],
      );
      addTearDown(c.dispose);
      c.listen(articleWriteProvider(3, 1), (_, _) {});
      final ArticleWritten? r = await c
          .read(articleWriteProvider(3, 1).notifier)
          .write(sourcePostId: 'mock-post-wed');
      expect(r?.written, isTrue);
      expect(r?.article.sourcePostId, 'mock-post-wed');
    });

    test('the source lines read as the web writes them', () {
      const ArticleSourceOption o = ArticleSourceOption(
        postId: 'p',
        weekNumber: 3,
        dayIndex: 2,
        day: 'Wed',
        title: 'The handoff',
        impressions: 412,
        status: 'published',
      );
      expect(expandsLine(o, 3), contains('412'));
      expect(sourceOptionLabel(o, 3), contains('The handoff'));
    });
  });

  group('first comment fold', () {
    testWidgets('drafts one, then folds it with Copy', (WidgetTester t) async {
      await t.pumpWidget(
        _host(
          const FirstCommentFold(
            kind: FirstCommentTarget.post,
            id: 'p1',
            canDraft: true,
          ),
          [
            plannerExtrasRepositoryProvider.overrideWithValue(
              FakePlannerExtrasRepository(),
            ),
          ],
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('No first comment yet'), findsOneWidget);
      await t.tap(find.text('Draft it'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('First comment ready'), findsOneWidget);
      await t.tap(find.text('First comment ready'));
      await t.pump();
      expect(find.text('Copy'), findsOneWidget);
    });

    testWidgets('a failed draft says so on the fold', (WidgetTester t) async {
      await t.pumpWidget(
        _host(
          const FirstCommentFold(
            kind: FirstCommentTarget.post,
            id: 'p1',
            canDraft: true,
          ),
          [plannerExtrasRepositoryProvider.overrideWithValue(_ExtrasFails())],
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Draft it'));
      await t.pump();
      expect(
        find.text('Couldn’t draft the first comment. Try again.'),
        findsOneWidget,
      );
    });

    testWidgets('nothing to show when nothing can be drafted', (
      WidgetTester t,
    ) async {
      await t.pumpWidget(
        _host(
          const FirstCommentFold(
            kind: FirstCommentTarget.article,
            id: 'a1',
            canDraft: false,
          ),
          [
            plannerExtrasRepositoryProvider.overrideWithValue(
              FakePlannerExtrasRepository(),
            ),
          ],
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('No first comment yet'), findsNothing);
    });
  });

  testWidgets('five openings, one tap swaps the opening', (
    WidgetTester t,
  ) async {
    String? applied;
    await t.pumpWidget(
      _host(
        HookPickerPanel(postId: 'p1', onApplied: (String c) => applied = c),
        [
          plannerExtrasRepositoryProvider.overrideWithValue(
            FakePlannerExtrasRepository(),
          ),
        ],
      ),
    );
    await t.tap(find.text('Try five opening lines'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Sample:'), findsNWidgets(5));
    await t.tap(find.text('Sample: 3 weeks. 1 change.'));
    await t.pump(const Duration(seconds: 1));
    expect(applied, startsWith('Sample: 3 weeks. 1 change.'));
  });

  test('the ChatGPT connector disconnects', () async {
    final FakePlannerExtrasRepository repo = FakePlannerExtrasRepository()
      ..connectForMock();
    final ProviderContainer c = ProviderContainer(
      overrides: [plannerExtrasRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    expect(
      (await c.read(mcpConnectionControllerProvider.future)).connected,
      isTrue,
    );
    await c.read(mcpConnectionControllerProvider.notifier).disconnect();
    expect(
      (await c.read(mcpConnectionControllerProvider.future)).connected,
      isFalse,
    );
  });

  testWidgets('the ChatGPT panel walks a new user through set-up', (
    WidgetTester t,
  ) async {
    await t.pumpWidget(
      _host(const ChatGptPanel(), [
        plannerExtrasRepositoryProvider.overrideWithValue(
          FakePlannerExtrasRepository(),
        ),
      ]),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Not connected'), findsOneWidget);
    expect(find.textContaining('Settings → Apps & Connectors'), findsOneWidget);
    expect(find.text('Open ChatGPT'), findsOneWidget);
    expect(find.text('Disconnect'), findsNothing);
  });

  test('the allowance line reads the week, only from the live table', () {
    const Allowance posts = Allowance(
      key: 'ai_generate_post',
      label: 'Posts',
      limit: 14,
      period: AllowancePeriod.week,
      used: 11,
      remaining: 3,
    );
    expect(
      postAllowanceLine(const AllowanceTable(rows: [posts], live: true)),
      '3 of 14 posts left this week',
    );
    expect(postAllowanceLine(AllowanceTable.fallback), isNull);
    expect(postAllowanceLine(null), isNull);
  });
}
