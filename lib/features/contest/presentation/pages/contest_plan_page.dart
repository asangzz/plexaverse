import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/week/week_shape.dart';
import '../../../planner/presentation/widgets/planner_extras_panels.dart'
    show showChatGptSheet;
import '../../application/plan_week_controllers.dart';
import '../../domain/contest_repository.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/sheet/contest_sheet.dart' show weekdayDate;
import '../widgets/skip_level.dart';

/// `/contest/plan` — Sunday's level: plan this week, day by day. The web's
/// `WeekPlanGuide`.
///
/// No links are asked for here: the article's link is asked for on the day
/// it goes out, as that day's own level. The day list is the Planner's own
/// data with the server's words; the page draws it — each post day with its
/// role and format, and whether its image is in.
///
/// ## Since 25 Nov 2026 the path sets up the week step by step
///
/// Once the week is planned, Sunday's levels are "Write Monday's post", "Add
/// Monday's image", … — the open-all-week Sunday levels, done in the Planner.
/// This page is where "Plan this week" opens while the week is not planned
/// yet. A week planned before then keeps its own shape, so a legacy video
/// day still reads as one ("Video"); no link is asked for it.
///
/// ## Set up step by step, and ChatGPT
///
/// As the web's `WeekPlanGuide`: a planned week offers "Set it up step by
/// step" — the Planner's set-up stepper on this week, from the first step
/// not done — and every week offers the optional ChatGPT panel ("Fill this
/// week with ChatGPT"), the Planner's own connector sheet.
class ContestPlanPage extends ConsumerWidget {
  const ContestPlanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PlanWeekView> plan = ref.watch(contestPlanWeekProvider);

    return LevelSheet(
      onRefresh: () async {
        ref.invalidate(contestPlanWeekProvider);
        try {
          await ref.read(contestPlanWeekProvider.future);
        } on Object {
          // The sheet shows the failure itself.
        }
      },
      children: <Widget>[
        const LevelBack(),
        const LevelHeader(
          kicker: 'Sunday · plan this week',
          title: 'Plan this week',
          // No counts or weekdays here: the week's shape is the server's, and
          // the day-by-day list below is read off it.
          lead:
              'Get this week ready in the Planner, day by day below — today’s '
              'levels then write each post and add its image. Nothing to '
              'share today: the article’s link is asked for on the day it '
              'goes out.',
        ),
        plan.when(
          data: (PlanWeekView view) => _ThisWeek(view: view),
          error: (Object error, StackTrace _) =>
              Text(contestMessage(error), style: LevelType.meta),
          loading: () =>
              const LevelSheetSkeleton(shape: LevelSkeletonShape.plan),
        ),
      ],
    );
  }
}

/// "Teach · Numbered steps · image in" — what a post day is, when its slot
/// says. Null for any other day, or a post day whose slot says nothing (a
/// week planned before roles and formats). The web's `postLine`.
String? planPostLine(PlanWeekDay day) {
  if (day.kind != DayKind.post) return null;
  final String? role = day.role;
  final List<String> parts = <String>[
    if (role != null && role.isNotEmpty)
      '${role[0].toUpperCase()}${role.substring(1)}',
    if (day.formatName case final String name when name.isNotEmpty) name,
    if (day.imageReady) 'image in',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// "This week": the topic, the way to the Planner, the days, and marking it
/// planned.
class _ThisWeek extends StatelessWidget {
  const _ThisWeek({required this.view});

  final PlanWeekView view;

  @override
  Widget build(BuildContext context) {
    final String? topic = view.topic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text('This week', style: LevelType.sectionTitle),
                ),
                if (topic != null && topic.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(topic, style: LevelType.meta),
                ],
              ],
            ),
            // The app's own Planner — `plannerHref` is the web's address.
            GhostButton(
              label: 'Open the Planner',
              onPressed: () => context.go(ZaveRoutes.planner),
            ),
          ],
        ),
        if (!view.planned) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            'This week is not in the Planner yet. Open the Planner to '
            'generate it, or fill it from ChatGPT below.',
            style: LevelType.body,
          ),
        ] else ...<Widget>[
          const SizedBox(height: 16),
          // The web's set-up mode: each post day's post, then its image.
          PrimaryButton(
            label: 'Set it up step by step',
            icon: LandingIcons.sparkle,
            onPressed: () => context.push(
              ZaveRoutes.plannerSetupFor(
                week: view.weekNumber,
                fromLevels: true,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        for (final PlanWeekDay day in view.days) ...<Widget>[
          _DayRow(day: day),
          const SizedBox(height: 12),
        ],
        // The Planner's ChatGPT connector panel, as on the web (optional).
        Align(
          alignment: Alignment.centerLeft,
          child: QuietButton(
            label: 'Fill this week with ChatGPT (optional)',
            onPressed: () => showChatGptSheet(context),
          ),
        ),
        const SizedBox(height: 20),
        _Completion(view: view),
      ],
    );
  }
}

/// One planner day: a rest day as a quiet line, anything else as a panel
/// with its title, its state and what to do with it. The web's `DayRow`.
class _DayRow extends StatelessWidget {
  const _DayRow({required this.day});

  final PlanWeekDay day;

  /// The web's `KIND_LABEL`. "Video" only ever labels a day of a week
  /// planned before the video levels were retired (25 Nov 2026).
  static String _kindLabel(DayKind kind) => switch (kind) {
    DayKind.post => 'Post',
    DayKind.videoScript => 'Video',
    DayKind.article => 'Newsletter article',
    DayKind.rest => 'Rest',
  };

  @override
  Widget build(BuildContext context) {
    final String date = weekdayDate(day.dayKey);
    if (day.kind == DayKind.rest) {
      return Semantics(
        label: '${day.weekday}: rest',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 92,
                child: Text(
                  date,
                  style: LevelType.meta.copyWith(
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(day.instruction, style: LevelType.meta)),
            ],
          ),
        ),
      );
    }
    final String? title = day.title;
    return Semantics(
      label: '${day.weekday}: ${_kindLabel(day.kind)}',
      container: true,
      explicitChildNodes: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '$date · ${_kindLabel(day.kind)}',
                          style: LevelType.meta,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title == null || title.isEmpty
                              ? 'Not planned yet'
                              : title,
                          style: LevelType.cardTitle,
                        ),
                        if (planPostLine(day)
                            case final String line) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(line, style: LevelType.meta),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Never more than half the row: the title keeps its room.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                    child: LevelDot(
                      tone: day.ready ? LevelTone.live : LevelTone.idle,
                      label: day.status,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              day.instruction,
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink88,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Marking the week planned, or why it cannot be marked yet.
class _Completion extends ConsumerWidget {
  const _Completion({required this.view});

  final PlanWeekView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlanWeekMark mark = ref.watch(planWeekActionsProvider);
    final TextStyle line = LandingType.body(
      16,
      height: 1.6,
      color: LandingColors.ink88,
    );

    if (view.status == PlanWeekStatus.done || mark.done) {
      return Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'This week is planned. Today’s next levels write each post and '
              'add its image; the article’s link is a level of its own day.',
              style: line,
            ),
            const SizedBox(height: 20),
            const LevelNext(from: PathNodeKind.planWeek),
          ],
        ),
      );
    }
    if (view.status == PlanWeekStatus.locked) {
      return Text(
        '${view.lockedDetail ?? 'Finish or skip today’s earlier levels first'}. Plan '
        'the week now, and mark it planned once they are done.',
        style: line,
      );
    }
    if (view.status == PlanWeekStatus.unavailable) {
      return Text(
        view.reason == PlanWeekReason.notToday
            ? 'You mark this week planned on Sunday, its first day, as that '
                  'day’s level.'
            : 'Marking the week planned is one of your levels. Open your levels '
                  'page first.',
        style: LevelType.meta,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        PrimaryButton(
          label: 'I’ve planned this week',
          busy: mark.busy,
          // Refused by the server until the week exists in the Planner, so
          // the button waits for it and says why.
          onPressed: view.planned
              ? ref.read(planWeekActionsProvider.notifier).complete
              : null,
        ),
        if (!view.planned) ...<Widget>[
          const SizedBox(height: 8),
          Text(kNoPlanLine, style: LevelType.meta),
        ],
        if (mark.error != null) ...<Widget>[
          const SizedBox(height: 12),
          LevelAlert(message: mark.error!, backToPath: mark.locked),
        ],
        const ContestSkipLevel(kind: PathNodeKind.planWeek),
      ],
    );
  }
}
