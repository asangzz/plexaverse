import 'package:flutter/material.dart';

import '../../../../../core/plan/plan_limit_sheet.dart';
import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../domain/contest_failures.dart';
import '../../../domain/contest_path.dart';
import '../../../domain/habit_level_words.dart';
import '../../../domain/habit_levels.dart';
import '../level_sheet/level_sheet.dart';

/// "Not open" and why — every paid habit level's unavailable state.
class HabitUnavailable extends StatelessWidget {
  const HabitUnavailable({required this.view, super.key});

  final HabitLevelView view;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: LevelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LevelDot(tone: LevelTone.idle, label: 'Not open'),
          const SizedBox(height: 8),
          Text(habitUnavailableLine(view), style: LevelType.body),
        ],
      ),
    ),
  );
}

/// The level is done: what it is, what it paid, and where next.
class HabitDone extends StatelessWidget {
  const HabitDone({
    required this.label,
    required this.view,
    required this.from,
    this.paid,
    super.key,
  });

  final String label;
  final HabitLevelView view;
  final PathNodeKind from;
  final int? paid;

  @override
  Widget build(BuildContext context) {
    final int? p = paid;
    final String? line = habitPointsLine(view);
    return Semantics(
      liveRegion: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                LevelDot(tone: LevelTone.live, label: label),
                if (p != null && p > 0)
                  LevelXp(points: p)
                else if (line != null)
                  Text(line, style: LevelType.meta),
              ],
            ),
            const SizedBox(height: 16),
            LevelNext(from: from),
          ],
        ),
      ),
    );
  }
}

/// A refusal, with "See plans" when it was the plan gate.
class HabitRefusal extends StatelessWidget {
  const HabitRefusal({required this.message, this.plan, super.key});

  final String message;
  final ContestPlanRefused? plan;

  @override
  Widget build(BuildContext context) {
    final ContestPlanRefused? p = plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LevelAlert(message: message),
        if (p != null)
          LevelTextLink(
            label: 'See plans',
            onTap: () => PlanLimitSheet.show(context, p.refusal),
          ),
      ],
    );
  }
}

/// A numbered list, as the web's steps draw: a round figure, then the line.
class HabitSteps extends StatelessWidget {
  const HabitSteps({required this.steps, super.key});

  final List<String> steps;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      for (int i = 0; i < steps.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: LandingColors.glass,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${i + 1}',
                  style: LandingType.body(13, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(steps[i], style: LevelType.body)),
            ],
          ),
        ),
    ],
  );
}

/// The skeleton a habit page shows while its level loads.
class HabitLoading extends StatelessWidget {
  const HabitLoading({super.key});

  @override
  Widget build(BuildContext context) => const LevelSheetSkeleton(
    shape: LevelSkeletonShape.claim,
    label: 'Loading the level',
  );
}
