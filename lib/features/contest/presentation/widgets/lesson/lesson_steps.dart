import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../application/lesson_controllers.dart';
import '../../../domain/contest_repository.dart';
import 'lesson_ui.dart';

/// The day's questions as a row of numbered circles — the web's `Steps`.
///
/// Answered ones show ✓ or ✕ and open again, revealed, with their verdict and
/// explanation: on a resume, or from the score. Questions not reached yet
/// cannot be opened — one at a time within a part is the format, and a
/// skipped part stays open beside the next — so only the answered ones and
/// each playable part's next to answer take a tap ([isReachable]).
///
/// A shape as well as a colour, so right and wrong part for anyone who
/// cannot tell the two colours apart.
class LessonSteps extends StatelessWidget {
  const LessonSteps({
    required this.questions,
    required this.answers,
    required this.at,
    required this.isReachable,
    required this.locked,
    required this.onGo,
    super.key,
  });

  final List<PublicQuizItem> questions;
  final Map<String, LessonAnswer> answers;
  final LessonAt at;

  /// Can question i be opened: answered, or the next to answer in a part
  /// that is open or skipped.
  final bool Function(int) isReachable;

  /// While an answer is being sent: the screen must stay on the question it
  /// belongs to.
  final bool locked;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Questions',
      child: Wrap(
        children: <Widget>[
          for (int i = 0; i < questions.length; i++)
            _Step(
              number: i + 1,
              answer: answers[questions[i].id],
              here: at == AtQuestion(i),
              reachable: answers.containsKey(questions[i].id) || isReachable(i),
              onTap: locked ? null : () => onGo(i),
            ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.answer,
    required this.here,
    required this.reachable,
    required this.onTap,
  });

  final int number;
  final LessonAnswer? answer;
  final bool here;
  final bool reachable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final LessonAnswer? a = answer;
    final (Color fill, Color border, Color ink) = here
        ? (
            LandingColors.lavender,
            LandingColors.lavender,
            LandingColors.lavenderInk,
          )
        : a == null
        ? (
            Colors.transparent,
            reachable ? LandingColors.ghostLine : LandingColors.hairline,
            reachable ? LandingColors.white : LandingColors.ink45,
          )
        : a.correct
        ? (LandingColors.glass, LandingColors.live, LandingColors.live)
        : (LandingColors.glass, LandingColors.red, LandingColors.red);
    final String word = a == null
        ? (reachable ? 'to answer' : 'not reached yet')
        : (a.correct ? 'right' : 'wrong');
    final bool enabled = reachable && onTap != null;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: here,
      label: 'Question $number, $word',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: SizedBox.square(
          dimension: LandingSize.hit,
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                border: Border.all(color: border),
              ),
              child: a != null && !here
                  ? LandingIcon(
                      a.correct ? LandingIcons.check : kLessonCross,
                      size: 15,
                      color: ink,
                    )
                  : Text(
                      '$number',
                      style: LandingType.mono(
                        13,
                        weight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
