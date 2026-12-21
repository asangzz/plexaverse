import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../application/lesson_controllers.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import 'lesson_ui.dart';

/// One answered question, for the summary.
class LessonLearnt {
  const LessonLearnt(this.item, this.answer, {this.number, this.part});

  final PublicQuizItem item;
  final LessonAnswer answer;

  /// Its place in the day, 1-based.
  final int? number;

  /// Its part, 1-based — only when the day has more than one.
  final int? part;
}

/// What today's lesson taught — the web's `LessonDone` "What you learnt
/// today" (the LandingLessonDone board).
///
/// Built from what the learner already saw — each question's right answer
/// and its explanation, revealed as they answered — so it costs nothing and
/// can say nothing new: the ones missed first, then, a tap away, the ones
/// they got right.
class LessonSummary extends StatefulWidget {
  const LessonSummary({required this.learnt, super.key});

  final List<LessonLearnt> learnt;

  @override
  State<LessonSummary> createState() => _LessonSummaryState();
}

class _LessonSummaryState extends State<LessonSummary> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final List<LessonLearnt> learnt = widget.learnt;
    if (learnt.isEmpty) return const SizedBox.shrink();
    final List<LessonLearnt> missed = learnt
        .where((LessonLearnt l) => !l.answer.correct)
        .toList();
    final List<LessonLearnt> gotRight = learnt
        .where((LessonLearnt l) => l.answer.correct)
        .toList();
    final int n = gotRight.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'What you learnt today',
            style: LandingType.mono(
              14,
              weight: FontWeight.w500,
              color: LandingColors.ink62,
            ),
          ),
        ),
        if (missed.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Semantics(
            label: 'To review',
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < missed.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 10),
                  _Card(learnt: missed[i]),
                ],
              ],
            ),
          ),
        ],
        if (n > 0) ...<Widget>[
          const SizedBox(height: 12),
          Semantics(
            expanded: _open,
            child: LandingPressable(
              onTap: () => setState(() => _open = !_open),
              builder: (BuildContext context, bool pressed) => Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: pressed ? LandingColors.ghostHover : null,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: LandingColors.ghostLine),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        '${_open ? 'Hide' : 'Show'} the ${formatCount(n)} you got right',
                        style: LandingType.body(15, weight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      child: const LandingIcon(
                        LandingIcons.chevronDown,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_open) ...<Widget>[
            const SizedBox(height: 12),
            Semantics(
              label: 'You got these right',
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int i = 0; i < gotRight.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(height: 10),
                    _Card(learnt: gotRight[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.learnt});

  final LessonLearnt learnt;

  @override
  Widget build(BuildContext context) {
    final LessonAnswer a = learnt.answer;
    final int? number = learnt.number;
    final int? part = learnt.part;
    final String where = number == null
        ? ''
        : part == null
        ? 'Question $number'
        : 'Part $part · Question $number';
    final TextStyle line = LandingType.body(
      14,
      height: 1.6,
      color: LandingColors.ink88,
    );
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (!a.correct) const LessonChip('Missed'),
              if (learnt.item.isOwn) const LessonChip('For your work'),
              if (where.isNotEmpty)
                Text(
                  where,
                  style: LandingType.mono(12, color: LandingColors.ink62),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            learnt.item.prompt,
            style: LandingType.body(17, weight: FontWeight.w700, height: 1.4),
          ),
          if (a.explain.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(a.explain, style: line),
          ],
          const SizedBox(height: 8),
          Text('Right answer: “${a.correctOption}”', style: line),
          if (!a.correct) ...<Widget>[
            const SizedBox(height: 4),
            Text('Your answer: “${a.value}”', style: line),
          ],
        ],
      ),
    );
  }
}
