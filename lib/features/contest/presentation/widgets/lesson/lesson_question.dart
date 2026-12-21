import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../../plexa/presentation/widgets/quiz_plexa.dart';
import '../../../application/lesson_controllers.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import '../../../domain/lesson_parts.dart';
import '../../../domain/lesson_rules.dart';
import 'choice_view.dart';
import 'lesson_shell.dart';
import 'lesson_ui.dart';

/// One question of today's lesson — the web's `ContestQuizQuestion.tsx` on
/// the LandingLesson, LandingLessonRight, LandingLessonNotQuite and
/// LandingLessonLargeText boards.
///
/// A question written for the learner's own work (an `ai-` id) carries a
/// small "For your work" chip and nothing louder: it is the same kind of
/// question, scored the same way, and the chip only says why it mentions
/// their field.
///
/// ## Not rebuilt per question
///
/// The page must not key this by question: Plexa, under the answers, plays
/// the whole lesson as one take (`QuizPlexa`), and a new key would start her
/// over on every question. What does change per question is the scroll —
/// each one opens at the top — and the question block, which slides in.
class LessonQuestion extends StatefulWidget {
  const LessonQuestion({
    required this.run,
    required this.index,
    required this.onPick,
    required this.onCheck,
    required this.onNext,
    required this.onQuit,
    this.onSkipPart,
    this.rules,
    super.key,
  });

  /// The round's rules, when they are in and are this lesson's round's: the
  /// helper's "A right answer earns 12 XP." and a wrong answer's cost line.
  final LessonRules? rules;

  final LessonRunState run;

  /// The question on screen, 0-based.
  final int index;
  final ValueChanged<String> onPick;
  final ValueChanged<String> onCheck;
  final VoidCallback onNext;
  final VoidCallback onQuit;

  /// "Skip this part", in the header — only on the open part's question
  /// still to answer, with nothing in flight (the page decides). Null: no
  /// link.
  final VoidCallback? onSkipPart;

  @override
  State<LessonQuestion> createState() => _LessonQuestionState();
}

class _LessonQuestionState extends State<LessonQuestion> {
  final ScrollController _scroll = ScrollController();

  /// Under a wrong verdict: only the first try counts — and, when the
  /// ledger's figure IS the rule (a penalty clamped at a zero total paid 0,
  /// and an answer that finished the day carries its finishing pay), why a
  /// question written for their work cost what it did.
  String _costLine(LessonAnswer answer, PublicQuizItem item) {
    const String first = 'Only your first try counts.';
    final LessonRules? r = widget.rules;
    final int? own = r?.wrongOwn;
    final int? set = r?.wrongSet;
    if (answer.pointsApplied == null || r == null) return first;
    if (item.isOwn &&
        own != null &&
        set != null &&
        own != set &&
        answer.pointsApplied == own) {
      return '$first This one was written for your work, so it costs '
          '${formatCount(own.abs())}, not ${formatCount(set.abs())}.';
    }
    return first;
  }

  @override
  void didUpdateWidget(LessonQuestion old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && _scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LessonRunState run = widget.run;
    final List<PublicQuizItem> questions = run.questions;
    final int total = questions.length;
    final PublicQuizItem item = questions[widget.index];
    final LessonAnswer? answer = run.answers[item.id];
    final String? picked = run.pickFor(item.id);
    final bool sending = run.work == LessonWork.answering;
    final bool skipping = run.work == LessonWork.skipping;
    final LessonProblem? problem = run.problem;
    // A failed skip is the skip sheet's to say, and an answer that landed
    // after all needs no word.
    final LessonProblem? refusal =
        problem != null &&
            !problem.skip &&
            problem.itemId == item.id &&
            answer == null
        ? problem
        : null;
    final bool retry = refusal != null && refusal.retryable && picked != null;
    final int parts = lessonPartBounds(total).length;
    final LessonPart part =
        partOf(widget.index, total) ??
        LessonPart(index: 0, start: 0, end: total);
    final int inPart = widget.index - part.start + 1;

    int partPaid = 0;
    final List<LessonSegment> segments = <LessonSegment>[
      for (int j = part.start; j < part.end; j++)
        j == widget.index
            ? LessonSegment.current
            : run.answers.containsKey(questions[j].id)
            ? LessonSegment.done
            : LessonSegment.todo,
    ];
    for (int j = part.start; j < part.end; j++) {
      partPaid += run.answers[questions[j].id]?.pointsApplied ?? 0;
    }

    final String? passage = item.passage;
    final bool reduce = MediaQuery.disableAnimationsOf(context);

    final Widget block = Column(
      key: ValueKey<String>(item.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (item.isOwn) const LessonChip('For your work'),
            Text(
              'Question $inPart of ${part.size}'
              '${item.isOwn ? '' : ' · ${item.skill.label}'}',
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(
            item.prompt,
            style: LandingType.display(26, em: -0.04, height: 1.08),
          ),
        ),
        if (passage != null && passage.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          Semantics(
            label: 'Passage',
            container: true,
            child: LandingPanel(
              tone: PanelTone.nightCorner,
              radius: 24,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.skill.label,
                    style: LandingType.mono(14, color: LandingColors.ink62),
                  ),
                  const SizedBox(height: 8),
                  Text(passage, style: LandingType.body(16, height: 1.6)),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        ChoiceView(
          options: item.options,
          picked: picked,
          verdict: answer,
          keptOnly: retry,
          onPick: sending ? null : widget.onPick,
        ),
      ],
    );

    // The board's helper line over Check: what a right answer pays and how
    // long the part stays open. While scoring is paused the paused card says
    // the rest, so no figure is given.
    final String? band = run.quiz?.band;
    final int? perRight = band == null ? null : widget.rules?.byBand[band];
    final bool paused = run.quiz?.scoringPaused ?? false;
    final String helper =
        '${!paused && perRight != null && perRight > 0 ? 'A right answer earns ${formatCount(perRight)} XP. ' : ''}'
        '${parts > 1 ? 'This part stays open $kUntilDayEnd.' : 'This lesson stays open $kUntilDayEnd.'}';

    Widget? foot;
    if (answer != null) {
      final int? paid = answer.pointsApplied;
      final FinishOutcome? bonus = answer.bonus;
      foot = LessonVerdictSheet(
        costLine: answer.correct ? null : _costLine(answer, item),
        // Each question's card starts unfolded.
        key: ValueKey<int>(widget.index),
        verdict: LessonVerdict(
          correct: answer.correct,
          explain: answer.explain,
          solution: answer.correctOption,
        ),
        figure: paid == null
            ? 'Not scored'
            : paid == 0
            ? null
            : contestXp(paid),
        note: answer.completed && bonus != null
            ? (bonus.earned
                  ? 'With the bonus for finishing today’s lesson.'
                  : 'No bonus for finishing: it needs ${formatCount(bonus.minCorrect)} right.')
            : null,
        last: run.nextFrom(widget.index) is AtScore,
        onContinue: widget.onNext,
      );
    } else if (!retry) {
      foot = LessonAnswerFoot(
        helper: helper,
        canCheck: picked != null && !sending,
        checking: sending,
        onCheck: () {
          if (picked != null) widget.onCheck(picked);
        },
      );
    }

    return LessonFrame(
      controller: _scroll,
      header: LessonQuizHeader(
        label: parts > 1
            ? 'Lesson · part ${part.index + 1} of $parts'
            : 'Lesson',
        onClose: widget.onQuit,
        segments: segments,
        progressLabel: 'Question $inPart of ${part.size}',
        xp: partPaid,
        streak: run.rightInARow(widget.index),
        trailing: widget.onSkipPart != null || skipping
            ? LessonQuietLink(
                label: skipping ? 'Skipping…' : kSkipPartLabel,
                size: 14,
                onTap: skipping ? null : widget.onSkipPart,
              )
            : null,
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      content: <Widget>[
        if ((run.quiz?.scoringPaused ?? false) && answer == null)
          const LessonPausedCard(kPausedDuring),
        // A live region that is always there, so the line is announced when
        // it appears.
        Semantics(
          liveRegion: true,
          child: run.redrawn
              ? Text(
                  'Your questions were updated for your level.',
                  style: LandingType.body(
                    14,
                    height: 1.6,
                    color: LandingColors.ink88,
                  ),
                )
              : const SizedBox.shrink(),
        ),
        AnimatedSwitcher(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
          transitionBuilder: (Widget child, Animation<double> a) =>
              FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.06, 0),
                    end: Offset.zero,
                  ).animate(a),
                  child: child,
                ),
              ),
          layoutBuilder: (Widget? current, List<Widget> previous) =>
              current ?? const SizedBox.shrink(),
          child: block,
        ),
        if (refusal != null)
          _Refused(
            message: refusal.message,
            onRetry: retry ? () => widget.onCheck(picked) : null,
            busy: sending,
          ),
        // Plexa watches every question, and reacts to its verdict. Kept in
        // the tree while an answer is being retried so her take carries on.
        Visibility(
          visible: !retry,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: false,
          child: Align(
            alignment: Alignment.centerRight,
            child: KeyedSubtree(
              key: const ValueKey<String>('lesson-plexa'),
              child: QuizPlexa(
                take: item.id,
                mood: answer == null
                    ? QuizMood.inspect
                    : (answer.correct ? QuizMood.correct : QuizMood.wrong),
              ),
            ),
          ),
        ),
      ],
      foot: foot,
    );
  }
}

/// The answer did not go through: with "Try again" when trying again can
/// help, else the server's word on why.
class _Refused extends StatelessWidget {
  const _Refused({
    required this.message,
    required this.onRetry,
    required this.busy,
  });

  final String message;

  /// Null: a refusal that trying again will not change.
  final VoidCallback? onRetry;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bool retryable = onRetry != null;
    return Semantics(
      liveRegion: true,
      container: true,
      child: LandingPanel(
        tone: PanelTone.ink,
        radius: 24,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const LessonAlertGlyph(),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Your answer didn’t go through',
                      style: LandingType.body(
                        17,
                        weight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              retryable
                  ? 'Your choice is still selected. It counts once, whenever it lands.'
                  : message,
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink88,
              ),
            ),
            if (retryable) ...<Widget>[
              const SizedBox(height: 12),
              LessonWhitePill(
                label: 'Try again',
                busy: busy,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
