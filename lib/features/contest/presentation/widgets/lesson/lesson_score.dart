import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../../plexa/presentation/widgets/plexa_moment.dart';
import '../../../../plexa/presentation/widgets/quiz_plexa.dart';
import '../../../application/contest_controllers.dart';
import '../../../application/lesson_controllers.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import '../../../domain/lesson_rules.dart';
import 'lesson_summary.dart';
import 'lesson_ui.dart';

/// Today's lesson, finished — the web's `LessonDone.tsx` on the
/// LandingLessonDone board.
///
/// ## What was paid is the ledger's, not the pause's
///
/// Each answer carries what the ledger paid it. "Not counted" is said only of
/// a day whose answers the ledger holds nothing for — never read off whether
/// scoring is paused NOW: a lesson paid at 09:00 and reread after the free
/// days ran out at 15:00 still shows its XP.
///
/// ## The figures are the lesson read's
///
/// "Answers" adds what the read's own answers paid; "Total today" is the
/// read's `score.points` (the answers and the finishing bonus); the bonus is
/// the difference. Until the read after the last answer lands, the total
/// waits ("Adding it up…").
///
/// ## The streak is the overview's
///
/// Finishing the lesson is what keeps the streak, and the last answer
/// re-read the overview. Until that read is in, nothing is said: a stale 0
/// would read as a broken streak at the moment the learner kept it.
class LessonScore extends ConsumerWidget {
  const LessonScore({
    required this.quiz,
    required this.total,
    required this.rightCount,
    required this.answers,
    required this.learnt,
    required this.steps,
    required this.onQuit,
    super.key,
  });

  final TodayQuiz quiz;
  final int total;

  /// Right answers, by the server's verdicts.
  final int rightCount;

  /// Every answer, in lesson order.
  final List<LessonAnswer> answers;
  final List<LessonLearnt> learnt;

  /// The day's questions, each one a tap from its answer again.
  final Widget steps;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int? streak = ref.watch(contestOverviewProvider).value?.entry?.streak;
    final ContestPath? todayPath = ref.watch(contestPathProvider).value;
    final WeekReward? weekReward = todayPath?.weekReward;
    // The day's chest, when the path carries one still to collect.
    final PathNode? chest = todayPath?.dayChest;
    // The round's rules, only for this lesson's own round.
    final LessonRules? fetched = ref.watch(lessonRulesProvider).value;
    final LessonRules? rules =
        fetched != null && fetched.contestId == quiz.contestId ? fetched : null;
    final int? ruleChest = (rules?.dayReward ?? 0) > 0
        ? rules!.dayReward
        : null;
    final int? chestXp = chest != null && chest.points > 0
        ? chest.points
        : ruleChest;
    final bool showChest =
        chest != null &&
        chestXp != null &&
        chest.state != PathNodeState.done &&
        chest.state != PathNodeState.unavailable;

    final QuizScore? score = quiz.score;
    final int? points = quiz.completed && score != null ? score.points : null;
    // The day credit ("Lesson finished") is its own event, kept out of the
    // quiz's points; the total adds it back, as the web's does.
    final int? dayCredit = points == null ? null : (quiz.dayCredit ?? 0);
    final String? tomorrow = tomorrowLine(quiz);
    final FinishBonus? finish = quiz.finishBonus;
    final int unscored = answers
        .where((LessonAnswer a) => a.pointsApplied == null)
        .length;
    final bool noneScored = answers.isNotEmpty && unscored == answers.length;
    final int wrong = answers.where((LessonAnswer a) => !a.correct).length;
    final int answersXp = quiz.answered.fold(
      0,
      (int sum, QuizAnswerView a) => sum + (a.pointsApplied ?? 0),
    );
    // The week's bonus: this visit's reply when the last answer completed
    // the week; on a reload, the path's word for the week.
    int? replyWeek;
    for (final LessonAnswer a in answers) {
      if (a.weekBonus != null) {
        replyWeek = a.weekBonus;
        break;
      }
    }
    final bool weekDone =
        replyWeek != null || (quiz.completed && (weekReward?.earned ?? false));
    final int? weekPaid = replyWeek ?? weekReward?.paid;
    // Plexa cheers a finish that cleared the bonus bar (3 right when the
    // round sets none).
    final bool cheer = rightCount >= (finish?.minCorrect ?? 3);
    final String daysLine = noneScored
        ? '.'
        : quiz.completed && streak != null && streak > 0
        ? ' · ${formatCount(streak)} ${streak == 1 ? 'day' : 'days'} in a row'
        : '';

    final TextStyle note = LandingType.body(
      13,
      height: 1.6,
      color: LandingColors.ink62,
    );

    return LessonFrame(
      header: LessonPlainHeader(label: 'Today’s lesson', onClose: onQuit),
      padding: const EdgeInsets.fromLTRB(16, 26, 16, 24),
      gap: 16,
      content: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'Today’s lesson is done',
            style: LandingType.display(34, em: -0.045, height: 1.04),
          ),
        ),
        Text(
          '${formatCount(rightCount)} of ${formatCount(total)} right$daysLine',
          style: LandingType.body(17, height: 1.5, color: LandingColors.ink88),
        ),
        if (noneScored)
          LessonPausedCard(kPausedAfter, plans: quiz.scoringPaused)
        else
          Semantics(
            label: 'XP from today’s lesson',
            container: true,
            child: LandingPanel(
              tone: PanelTone.night,
              radius: 24,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
              child: points == null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          'Adding it up…',
                          style: LandingType.body(
                            15,
                            color: LandingColors.ink62,
                          ),
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _XpRow(
                          title: 'Answers',
                          line:
                              '${formatCount(rightCount)} right, ${formatCount(wrong)} wrong first ${wrong == 1 ? 'try' : 'tries'}',
                          figure: contestXp(answersXp),
                        ),
                        if (finish != null && finish.points > 0)
                          () {
                            final int bonus = math.max(0, points - answersXp);
                            return _XpRow(
                              title: 'Finishing bonus',
                              line: bonus > 0
                                  ? '${formatCount(finish.minCorrect)} or more right'
                                  : 'It needs ${formatCount(finish.minCorrect)} or more right',
                              figure: bonus > 0 ? contestXp(bonus) : 'No bonus',
                              quiet: bonus == 0,
                            );
                          }(),
                        if (dayCredit != null && dayCredit > 0)
                          _XpRow(
                            title: 'Lesson finished',
                            line: dayCreditLine(rules, dayCredit, streak),
                            figure: contestXp(dayCredit),
                          ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Total today',
                                style: LandingType.display(20, em: -0.03),
                              ),
                            ),
                            Text(
                              contestXp(points + (dayCredit ?? 0)),
                              style: LandingType.display(
                                30,
                                em: -0.04,
                                color: LandingColors.xp,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
        if (!noneScored && unscored > 0)
          Text(
            '${formatCount(unscored)} of these answers came while your scoring was paused and earned nothing.',
            style: note,
          ),
        if (weekDone)
          Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(
                  text:
                      'Week complete!${weekPaid == null || weekPaid == 0 ? '' : ' ${contestXp(weekPaid)}'}',
                  style: const TextStyle(
                    color: LandingColors.xp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text:
                      (weekPaid == null || weekPaid == 0) && quiz.scoringPaused
                      ? ' You finished every day’s lesson this week. It came while your scoring was paused, so it earned nothing.'
                      : ' You finished every day’s lesson this week.',
                ),
              ],
            ),
            style: note,
          ),
        if (!weekDone)
          if (weekLeftLine(weekReward, quiz.dayKey) case final String line)
            Text(line, style: note),
        if (showChest)
          Text.rich(
            TextSpan(
              children: <InlineSpan>[
                const TextSpan(text: 'Day complete chest: '),
                TextSpan(
                  text: contestXp(chestXp),
                  style: const TextStyle(
                    color: LandingColors.xp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: chest.state == PathNodeState.today
                      ? ' is ready to collect on today’s levels.'
                      : ' to collect once every level of today is done.',
                ),
              ],
            ),
            style: note,
          ),
        if (tomorrow != null) Text(tomorrow, style: note),
        if (learnt.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          LessonSummary(learnt: learnt),
        ],
        // Live extras the board does not draw: Plexa's reaction to the day,
        // and every question a tap from its answer again.
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            if (cheer) const PlexaMoment(PlexaMomentClip.quizScore, width: 120),
            QuizPlexa(
              take: 'score',
              mood: total > 0 && rightCount * 2 >= total
                  ? QuizMood.correct
                  : QuizMood.wrong,
              react: true,
              height: 112,
            ),
          ],
        ),
        steps,
        Text('Pick a question above to read its answer again.', style: note),
      ],
      end: const <Widget>[LessonNextFoot()],
    );
  }
}

/// "Week bonus: +500 XP once every day’s lesson to Sat 26 Dec is done. 2
/// days to go." — the web's LessonDone line, while the week is still
/// winnable. Null once it is won, missed or pays nothing.
String? weekLeftLine(WeekReward? reward, String? dayKey) {
  if (reward == null || reward.earned || reward.missedDay) return null;
  final WeekRewardDays? days = reward.days;
  if (reward.points <= 0 || days == null) return null;
  final int left = math.max(0, days.required - days.done);
  if (left == 0) return null;
  final String? end = weekEndLabel(dayKey);
  return 'Week bonus: ${contestXp(reward.points)} once every day’s lesson '
      '${end == null ? 'this week' : 'to $end'} is done. '
      '${formatCount(left)} ${left == 1 ? 'day' : 'days'} to go.';
}

/// The week's Saturday from a day key, as "Sat 26 Dec" — the web's
/// `weekEndLabel`.
String? weekEndLabel(String? dayKey) {
  if (dayKey == null) return null;
  final DateTime? d = DateTime.tryParse('${dayKey}T00:00:00Z');
  if (d == null) return null;
  final DateTime sat = d.add(Duration(days: 6 - d.weekday % 7));
  const List<String> wd = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  const List<String> mo = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${wd[sat.weekday - 1]} ${sat.day} ${mo[sat.month - 1]}';
}

class _XpRow extends StatelessWidget {
  const _XpRow({
    required this.title,
    required this.line,
    required this.figure,
    this.quiet = false,
  });

  final String title;
  final String line;
  final String figure;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: LandingColors.hairline)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: LandingType.body(15, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  line,
                  style: LandingType.body(
                    13,
                    height: 1.5,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            figure,
            style: LandingType.body(
              16,
              weight: FontWeight.w700,
              color: quiet ? LandingColors.ink62 : LandingColors.xp,
            ),
          ),
        ],
      ),
    );
  }
}
