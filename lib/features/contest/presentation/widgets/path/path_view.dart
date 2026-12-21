import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';

import '../../../application/contest_home_controllers.dart';
import '../../../domain/contest_repository.dart';
import '../levels_page_words.dart';
import 'level_chain.dart';

/// The levels page's two views of the path, as the Landing-style boards
/// draw them: [PathView] is This week (LandingLevelsWeek) — every day of
/// the week under its divider, the week trophy at the end — and
/// [TodayLevels] is Today (LandingMain) — today's levels alone.
///
/// Both are one [LevelChain]; given a height they scroll inside the page.
class PathView extends StatelessWidget {
  const PathView({required this.path, this.lesson, this.streak, super.key});

  final ContestPath path;

  /// Today's lesson as the quiz read has it, for the current part's ring.
  final LessonProgress? lesson;

  /// The learner's days in a row, for what a skip costs.
  final int? streak;

  @override
  Widget build(BuildContext context) => LevelChain(
    days: path.days,
    week: true,
    label: kWeekLaneLabel,
    lesson: lesson,
    weekReward: path.weekReward,
    streak: streak,
  );
}

/// Today's levels alone (the Today view).
class TodayLevels extends StatelessWidget {
  const TodayLevels({required this.path, this.lesson, this.streak, super.key});

  final ContestPath path;

  /// Today's lesson as the quiz read has it, for the current part's ring.
  final LessonProgress? lesson;

  /// The learner's days in a row, for what a skip costs.
  final int? streak;

  @override
  Widget build(BuildContext context) {
    final PathDay? today = path.today;
    if (today == null || today.nodes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          kNoLevelsToday,
          style: LandingType.body(15, color: LandingColors.ink62),
        ),
      );
    }
    return LevelChain(
      days: <PathDay>[today],
      week: false,
      label: kTodayLaneLabel,
      listLabel: kTodayListLabel,
      lesson: lesson,
      streak: streak,
    );
  }
}
