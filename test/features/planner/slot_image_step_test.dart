import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/planner/application/planner_controller.dart';
import 'package:plexaverse/features/planner/data/planner_repositories.dart';
import 'package:plexaverse/features/planner/domain/plan_slot.dart';
import 'package:plexaverse/features/planner/domain/post_formats.dart';
import 'package:plexaverse/features/planner/presentation/widgets/playbook_panels.dart';
import 'package:plexaverse/features/settings/data/settings_repositories.dart';

/// The day sheet's image step against the web's SlotImageStep: AI posters
/// are for company pages only (CLAUDE.md §6a), and with the admin switch
/// `company_auto_ai_poster` off a company page's card leads and its poster
/// is asked for by name.
class _Repo extends FakePlannerRepository {
  _Repo({required this.companyPage, required this.aiPosterByDefault});

  final bool companyPage;
  final bool aiPosterByDefault;
  final List<String> calls = <String>[];

  /// Monday (an AI-poster day), written, with no image; Tuesday a legacy
  /// image day, written.
  @override
  Future<PlannerState> fetchWeek({int? week, int? season}) async {
    final PlannerState s = await super.fetchWeek(week: week, season: season);
    final WeekPlan plan = s.plan!;
    return s.copyWith(
      rawImageDefaults: <String, dynamic>{
        'companyPage': companyPage,
        'aiPosterByDefault': aiPosterByDefault,
        'defaultPosterStyle': 'professional',
      },
      plan: plan.copyWith(
        posts: <PlanSlot>[
          for (int i = 0; i < plan.posts.length; i++)
            i == 0
                ? plan.posts[i].copyWith(
                    postId: 'p0',
                    status: SlotStatus.generated,
                    fullImageUrl: null,
                    previewImageUrl: null,
                    textOnly: false,
                  )
                : i == 1
                ? const PlanSlot(
                    day: 'Tuesday',
                    rawKind: 'post',
                    format: 'text_image',
                    title: 'A SLAY post',
                    postId: 'p1',
                    status: SlotStatus.generated,
                  )
                : plan.posts[i],
        ],
      ),
    );
  }

  @override
  Future<void> setSlotPosterStyle({
    required String planId,
    required int slotIndex,
    required String? posterStyle,
  }) async => calls.add('style:$slotIndex:$posterStyle');

  @override
  Future<SlotImageMade> makeSlotImage({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required SlotImageMode mode,
    bool consent = false,
    int? variant,
    String? posterStyle,
  }) async {
    calls.add('${mode.wire}:$dayIndex');
    return const SlotImageMade(imageUrl: 'https://example.test/i.jpg');
  }
}

Future<_Repo> _pump(
  WidgetTester tester, {
  required int day,
  bool companyPage = false,
  bool aiPosterByDefault = false,
  VoidCallback? onCreated,
}) async {
  tester.view.physicalSize = const Size(400, 1600) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final _Repo repo = _Repo(
    companyPage: companyPage,
    aiPosterByDefault: aiPosterByDefault,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        plannerRepositoryProvider.overrideWithValue(repo),
        settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SlotImageStep(slotIndex: day, onCreated: onCreated),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('a personal account\'s poster day: the designed card, no '
      'poster in sight', (WidgetTester tester) async {
    final _Repo repo = await _pump(tester, day: 0);
    expect(find.text('IMAGE · DESIGNED CARD'), findsOneWidget);
    expect(
      find.text('A card designed from this post. Free, not counted.'),
      findsOneWidget,
    );
    expect(find.text('Create card'), findsOneWidget);
    expect(find.textContaining('poster'), findsNothing);
    expect(find.text('Poster style'), findsNothing);
    expect(find.text('Use a photo of mine instead'), findsOneWidget);
    expect(find.text('An AI poster made from the post.'), findsNothing);
    await tester.tap(find.text('Create card'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(repo.calls, <String>['card:0']);
  });

  testWidgets('a company page leads with its AI poster, in its style', (
    WidgetTester tester,
  ) async {
    final _Repo repo = await _pump(
      tester,
      day: 0,
      companyPage: true,
      aiPosterByDefault: true,
    );
    expect(find.text('IMAGE · AI POSTER'), findsOneWidget);
    expect(
      find.text(
        'A portrait poster drawn from this post, in your page’s style.',
      ),
      findsOneWidget,
    );
    expect(find.text('Poster style'), findsOneWidget);
    expect(find.text('Create poster'), findsOneWidget);
    expect(find.text('Create an AI poster'), findsNothing);
    await tester.tap(find.text('Create poster'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(repo.calls, <String>['poster:0']);
  });

  testWidgets('a company page with the admin switch off: the card leads, '
      'the poster is the second button', (WidgetTester tester) async {
    await _pump(tester, day: 0, companyPage: true);
    expect(find.text('IMAGE · DESIGNED CARD'), findsOneWidget);
    expect(
      find.text(
        'A card designed from this post. Free, not counted. Or an AI poster '
        'in your page’s style, counted as one image.',
      ),
      findsOneWidget,
    );
    expect(find.text('Create card'), findsOneWidget);
    expect(find.text('Create an AI poster'), findsOneWidget);
    // Let the fakes' latency timers run out.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a SLAY / legacy image day: one button through the planner '
      'route (the web\'s FormatlessImageStep)', (WidgetTester tester) async {
    final _Repo repo = await _pump(tester, day: 1);
    expect(
      find.text('A card designed from this post. Free, not counted.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Create card'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(repo.calls, <String>['card:1']);
  });

  testWidgets('a made image tells the sheet, which closes the step (the '
      'web\'s onCreated)', (WidgetTester tester) async {
    int created = 0;
    await _pump(tester, day: 0, onCreated: () => created++);
    await tester.tap(find.text('Create card'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(created, 1);
  });

  test('a day\'s poster style is saved on the slot, and null is the page\'s '
      'default (the web\'s DayPlanControls)', () async {
    final _Repo repo = _Repo(companyPage: true, aiPosterByDefault: true);
    final ProviderContainer c = ProviderContainer(
      overrides: [plannerRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    c.listen(plannerControllerProvider, (_, _) {});
    await c.read(plannerControllerProvider.future);
    final PlannerController planner = c.read(
      plannerControllerProvider.notifier,
    );
    expect(await planner.setPosterStyle(0, 'bold'), isNull);
    expect(await planner.setPosterStyle(0, null), isNull);
    expect(repo.calls, <String>['style:0:bold', 'style:0:null']);
  });
}
