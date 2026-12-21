import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/week/week_shape.dart';
import '../../../planner/presentation/widgets/planner_extras_panels.dart'
    show ChatGptPanel;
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
        // A playbook week (post days planned with a format) is set up step
        // by step — the web's WeekPlanGuide `stepwise`.
        if (plan.value?.setup.isNotEmpty ?? false)
          const LevelHeader(
            kicker: 'This week · set up',
            title: 'Set up this week',
            lead:
                'Write each post and add its image in the Planner, one step '
                'at a time — each step below opens the Planner on its day. '
                'Nothing to share here: the article’s link is asked for on '
                'the day it goes out.',
          )
        else
          const LevelHeader(
            kicker: 'Sunday · plan this week',
            title: 'Plan this week',
            // No counts or weekdays here: the week's shape is the server's,
            // and the day-by-day list below is read off it.
            lead:
                'Get this week ready in the Planner, day by day below — '
                'today’s levels then write each post and add its image. '
                'Nothing to share today: the article’s link is asked for on '
                'the day it goes out.',
          ),
        plan.when(
          data: (PlanWeekView view) => _ThisWeek(view: view),
          error: (Object error, StackTrace _) =>
              Text(contestMessage(error), style: LevelType.meta),
          loading: () =>
              const LevelSheetSkeleton(shape: LevelSkeletonShape.plan),
        ),
        // The Planner's ChatGPT connector panel, under the list as on the
        // web — optional, on every state of the page.
        const SizedBox(height: 28),
        LandingPanel(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  'Fill this week with ChatGPT (optional)',
                  style: LevelType.sectionTitle,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Connect Plexaverse to ChatGPT and it writes straight into '
                'your planner in your voice and your week’s shape. Generate '
                'in the planner does the same without it.',
                style: LevelType.meta,
              ),
              const SizedBox(height: 14),
              const ChatGptPanel(),
            ],
          ),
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
    final bool stepwise = view.setup.isNotEmpty;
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
            'generate it, or ask ChatGPT to plan it through the connector '
            'below.',
            style: LevelType.body,
          ),
        ],
        if (stepwise) ...<Widget>[
          const SizedBox(height: 20),
          _SetupSteps(view: view),
        ],
        const SizedBox(height: 16),
        for (final PlanWeekDay day in view.days) ...<Widget>[
          _DayRow(day: day),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),
        if (!stepwise)
          _Completion(view: view)
        else if (view.status == PlanWeekStatus.done)
          const LevelNext(from: PathNodeKind.planWeek),
      ],
    );
  }
}

/// "Set up the week": each step opens the Planner's stepper on its day and
/// step. The web's `SetupSteps`.
class _SetupSteps extends StatelessWidget {
  const _SetupSteps({required this.view});

  final PlanWeekView view;

  @override
  Widget build(BuildContext context) {
    final List<PlanWeekSetupStep> steps = view.setup;
    final int done = steps.where((PlanWeekSetupStep s) => s.done).length;
    final bool all = steps.every((PlanWeekSetupStep s) => s.done || s.missed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Set up the week', style: LevelType.sectionTitle),
              ),
            ),
            Text('$done of ${steps.length} done', style: LevelType.meta),
          ],
        ),
        const SizedBox(height: 12),
        for (final PlanWeekSetupStep st in steps) ...<Widget>[
          _SetupStepRow(weekNumber: view.weekNumber, step: st),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(
            all
                ? 'This week is set up. Approve each post in the Planner: it '
                      'goes out at your posting time on its day — if that '
                      'time has already passed, publish it from the Planner.'
                : 'Each step opens the Planner on that day. Write the post, '
                      'then add its image, then approve it: it goes out at '
                      'your posting time on its day — if that time has '
                      'already passed, publish it from the Planner.',
            style: LevelType.body,
          ),
        ),
      ],
    );
  }
}

class _SetupStepRow extends StatelessWidget {
  const _SetupStepRow({required this.weekNumber, required this.step});

  final int weekNumber;
  final PlanWeekSetupStep step;

  @override
  Widget build(BuildContext context) {
    final bool open = !step.missed;
    final String state = step.done
        ? 'Done'
        : step.missed
        ? 'Missed'
        : 'To do';
    return LandingPressable(
      enabled: open,
      onTap: open
          ? () => context.push(
              ZaveRoutes.plannerSetupFor(
                week: weekNumber,
                day: step.dayIndex,
                step: step.step,
                fromLevels: true,
              ),
            )
          : null,
      semanticLabel: '${step.title}. $state',
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          border: Border.all(color: LandingColors.glassLine),
          borderRadius: BorderRadius.circular(20),
        ),
        child: ExcludeSemantics(
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  step.title,
                  style: LandingType.body(
                    16,
                    weight: FontWeight.w600,
                    color: open ? LandingColors.white : LandingColors.ink55,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: step.done ? LandingColors.live : LandingColors.ink45,
                ),
              ),
              const SizedBox(width: 6),
              Text(state, style: LevelType.meta),
            ],
          ),
        ),
      ),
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
