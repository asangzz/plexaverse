import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/features/planner/application/planner_setup.dart';
import 'package:plexaverse/features/planner/data/planner_repositories.dart';
import 'package:plexaverse/features/planner/domain/plan_slot.dart';
import 'package:plexaverse/features/planner/domain/planner_repository.dart';
import 'package:plexaverse/features/planner/presentation/pages/planner_setup_page.dart';
import 'package:plexaverse/features/pricing/application/pricing_controller.dart';
import 'package:plexaverse/features/pricing/domain/allowance.dart';

/// "Set up your week" (the web's DaySetup): the steps, when each is done,
/// where a link lands, and the page walking one day's post.
class _Repo extends FakePlannerRepository {
  final Map<int, String> written = <int, String>{};

  @override
  Future<PlannerState> fetchWeek({int? week, int? season}) async {
    final PlannerState s = await super.fetchWeek(week: week, season: season);
    final WeekPlan plan = s.plan!;
    return s.copyWith(
      plan: plan.copyWith(
        posts: <PlanSlot>[
          for (int i = 0; i < plan.posts.length; i++)
            // Nothing written yet but what this test writes.
            plan.posts[i].copyWith(
              postId: written[i],
              status: written[i] == null
                  ? SlotStatus.planned
                  : SlotStatus.generated,
              fullImageUrl: null,
              previewImageUrl: null,
              textOnly: false,
            ),
        ],
      ),
    );
  }

  @override
  Future<GeneratedSlot> generateSlotPost({
    required String planId,
    required int slotIndex,
    bool force = false,
  }) async {
    written[slotIndex] = 'new-$slotIndex';
    return GeneratedSlot(postId: 'new-$slotIndex', content: 'Body');
  }
}

PlanSlot _post(String day, {String? postId, bool textOnly = false}) => PlanSlot(
  day: day,
  rawKind: 'post',
  format: 'text_image',
  title: 'A post',
  postId: postId,
  textOnly: textOnly,
);

const PlanSlot _rest = PlanSlot(day: 'Tue', rawKind: 'rest', restDay: true);

void main() {
  group('the steps', () {
    test('each post day: its post, then its image, in week order', () {
      final List<SetupStep> steps = setupSteps(<PlanSlot>[
        _post('Mon'),
        _rest,
        _post('Wed'),
      ]);
      expect(steps.map((SetupStep s) => s.label), <String>[
        'Write Monday’s post',
        'Add Monday’s image',
        'Write Wednesday’s post',
        'Add Wednesday’s image',
      ]);
      expect(steps[2].dayIndex, 2);
    });

    test('done from the planner alone; text only finishes the image', () {
      const SetupStep post = SetupStep(
        dayIndex: 0,
        kind: SetupStepKind.post,
        weekday: 'Monday',
      );
      const SetupStep image = SetupStep(
        dayIndex: 0,
        kind: SetupStepKind.image,
        weekday: 'Monday',
      );
      expect(isSetupStepDone(post, _post('Mon')), isFalse);
      expect(isSetupStepDone(post, _post('Mon', postId: 'p')), isTrue);
      expect(isSetupStepDone(image, _post('Mon', postId: 'p')), isFalse);
      expect(
        isSetupStepDone(image, _post('Mon', postId: 'p', textOnly: true)),
        isTrue,
      );
      expect(
        isSetupStepDone(
          image,
          _post('Mon', postId: 'p').copyWith(fullImageUrl: 'https://x/y.png'),
        ),
        isTrue,
      );
    });

    test('a link lands on its step, else the first not done', () {
      final List<SetupStep> steps = setupSteps(<PlanSlot>[
        _post('Mon'),
        _rest,
        _post('Wed'),
      ]);
      expect(
        initialSetupIndex(
          steps,
          <bool>[true, false, false, false],
          day: 2,
          kind: SetupStepKind.image,
        ),
        3,
      );
      expect(initialSetupIndex(steps, <bool>[true, false, false, false]), 1);
      expect(initialSetupIndex(steps, <bool>[true, true, true, true]), 3);
    });

    test('a day opens on its first open step; an asked-for done step shows '
        'the day as set up', () {
      final List<SetupStep> steps = setupSteps(<PlanSlot>[
        _post('Mon'),
        _rest,
        _post('Wed'),
      ]);
      final List<SetupStep> mon = steps.sublist(0, 2);
      expect(setupViewFor(mon, <bool>[false, false]), SetupView.post);
      expect(setupViewFor(mon, <bool>[true, false]), SetupView.image);
      expect(setupViewFor(mon, <bool>[true, true]), SetupView.done);
      // A text-only day asked for its image: the way to add one.
      expect(
        setupViewFor(
          mon,
          <bool>[true, true],
          ask: SetupStepKind.image,
          textOnly: true,
        ),
        SetupView.image,
      );
      expect(initialSetupDay(steps, <bool>[true, true, false, false]), 2);
      expect(initialSetupDay(steps, <bool>[true, true, true, true]), 0);
      expect(
        initialSetupDay(steps, <bool>[true, true, false, false], day: 0),
        0,
      );
      expect(initialSetupDay(const <SetupStep>[], const <bool>[]), isNull);
    });

    test('the route carries the week, day, step and where it came from', () {
      expect(
        ZaveRoutes.plannerSetupFor(
          week: 6,
          day: 2,
          step: 'image',
          fromLevels: true,
        ),
        '/planner/setup?week=6&day=2&step=image&from=levels',
      );
      expect(ZaveRoutes.plannerSetupFor(week: 3), '/planner/setup?week=3');
    });
  });

  testWidgets('the post step writes the day, then moves to its image', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1400) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final _Repo repo = _Repo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          plannerRepositoryProvider.overrideWithValue(repo),
          planAllowancesProvider.overrideWith(
            (Ref ref) async => AllowanceTable.fallback,
          ),
        ],
        child: const MaterialApp(
          home: PlannerSetupPage(day: 0, step: SetupStepKind.post),
        ),
      ),
    );
    // The fake answers after 350 ms.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // The day's own steps: its post, then its image.
    expect(find.text('Set up · step 1 of 2'), findsOneWidget);
    expect(find.text('Write Monday’s post'), findsWidgets);
    expect(find.text('Write it with Plexa'), findsOneWidget);

    await tester.tap(find.text('Write it for me'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(repo.written[0], 'new-0');
    // Written: straight on to the day's image, as on the web.
    expect(find.text('Set up · step 2 of 2'), findsOneWidget);
    expect(find.text('Add Monday’s image'), findsWidgets);
    expect(find.text('Use this image'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    expect(find.textContaining('Designed card'), findsWidgets);
  });

  testWidgets('a SLAY day with no story: Plexa asks its question, answered '
      'in Write', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1400) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final _NoIdeaRepo repo = _NoIdeaRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          plannerRepositoryProvider.overrideWithValue(repo),
          planAllowancesProvider.overrideWith(
            (Ref ref) async => AllowanceTable.fallback,
          ),
        ],
        child: const MaterialApp(
          home: PlannerSetupPage(day: 0, step: SetupStepKind.post),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // Monday is not the story day: it is written for the reader.
    expect(find.text('From your field'), findsOneWidget);
    expect(find.text('No story this week'), findsNothing);
    expect(find.textContaining('SLAY post'), findsNothing);
    await tester.tap(find.text('Write it for me'));
    await tester.pumpAndSettle();

    expect(find.text('Plexa needs a story first'), findsOneWidget);
    expect(find.text('What went wrong this week?'), findsOneWidget);
    expect(find.text('Answer in Write'), findsOneWidget);
    expect(find.text('Write it for me'), findsNothing);
    // The failed write re-reads the week (the fake answers after 350 ms).
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });
}

class _NoIdeaRepo extends _Repo {
  @override
  Future<PlannerState> fetchWeek({int? week, int? season}) async {
    final PlannerState s = await super.fetchWeek(week: week, season: season);
    final WeekPlan plan = s.plan!;
    return s.copyWith(
      plan: plan.copyWith(
        posts: <PlanSlot>[
          for (int i = 0; i < plan.posts.length; i++)
            i == 0
                ? plan.posts[i].copyWith(writtenAs: 'slay', rawIdea: null)
                : plan.posts[i],
        ],
      ),
    );
  }

  @override
  Future<GeneratedSlot> generateSlotPost({
    required String planId,
    required int slotIndex,
    bool force = false,
  }) async => throw const PlannerGenerateFailure(
    kind: PlannerGenerateFailureKind.failed,
    code: 'NO_IDEA',
    message: 'What went wrong this week?',
  );
}
