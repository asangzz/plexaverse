import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../domain/contest_words.dart';
import '../../../domain/lesson_rules.dart';
import 'lesson_shell.dart';
import 'lesson_ui.dart';

/// One finished part, as the checkpoint lists it.
class CheckpointPart {
  const CheckpointPart({
    required this.part,
    required this.right,
    required this.size,
    required this.xp,
  });

  /// 1-based.
  final int part;
  final int right;
  final int size;
  final int xp;
}

/// Between two parts of the lesson — the web's `Checkpoint.tsx` on the
/// LandingLessonPartDone board: this part's result, the day so far, what is
/// next, and Keep going.
class CheckpointView extends StatelessWidget {
  const CheckpointView({
    required this.part,
    required this.parts,
    required this.right,
    required this.size,
    required this.xp,
    required this.soFar,
    required this.nextLeft,
    required this.nextLevel,
    required this.streak,
    required this.onContinue,
    required this.onQuit,
    required this.onSkipNext,
    required this.skipping,
    this.nextUpTo,
    this.finishUpTo,
    this.timezone,
    super.key,
  });

  /// The most the next part can pay ("· up to 60 XP"), when the round's
  /// rules are in and scoring runs.
  final int? nextUpTo;

  /// The most finishing the lesson can still add, when the rules are in.
  final int? finishUpTo;

  /// The round's timezone: "by 12:00 am IST".
  final String? timezone;

  /// The part just finished, 1-based.
  final int part;
  final int parts;
  final int right;
  final int size;

  /// What this part paid.
  final int xp;

  /// Every part answered in full so far, this one included.
  final List<CheckpointPart> soFar;

  /// Questions still to answer in the next part.
  final int nextLeft;

  /// The next part's level number on today's path, when the path is in.
  final int? nextLevel;

  /// Days in a row, when the overview is in.
  final int? streak;
  final VoidCallback onContinue;
  final VoidCallback onQuit;

  /// Null: the next part cannot be skipped from here.
  final VoidCallback? onSkipNext;
  final bool skipping;

  @override
  Widget build(BuildContext context) {
    final int next = part + 1;
    final int? s = streak;
    final String keepLine =
        '${s != null && s > 0 ? 'Your ${formatCount(s)} ${s == 1 ? 'day' : 'days'} in a row need every part ${byDayEnd(timezone)}.' : 'A day in a row needs every part ${byDayEnd(timezone)}.'}'
        ' Part $next stays open ${dayEndLabel(timezone) != null ? 'until then' : 'until the day ends'}.';
    final int? upTo = nextUpTo;
    final int? finish = finishUpTo;
    final int? streakAfter = s == null ? null : s + 1;
    final int totalRight = soFar.fold(
      0,
      (int a, CheckpointPart p) => a + p.right,
    );
    final int totalSize = soFar.fold(
      0,
      (int a, CheckpointPart p) => a + p.size,
    );
    final int totalXp = soFar.fold(0, (int a, CheckpointPart p) => a + p.xp);

    return LessonFrame(
      header: LessonQuizHeader(
        label: 'Lesson · part $part of $parts done',
        onClose: onQuit,
        segments: List<LessonSegment>.filled(size, LessonSegment.done),
        progressLabel: 'Questions answered in this part',
      ),
      // The board's main: 24 over the heading block, whose three lines sit
      // 8 apart.
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      content: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Checkpoint · part $part of $parts', style: _kicker),
            const SizedBox(height: 8),
            Semantics(
              header: true,
              child: Text(
                'Part $part done',
                style: LandingType.display(30, em: -0.04, height: 1.08),
              ),
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: '${formatCount(right)} of ${formatCount(size)} right',
                children: <InlineSpan>[
                  if (xp != 0) ...<InlineSpan>[
                    const TextSpan(text: ' · '),
                    TextSpan(
                      text: contestXp(xp),
                      style: const TextStyle(
                        color: LandingColors.xp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
              style: LandingType.body(
                17,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            ),
          ],
        ),
        if (soFar.length > 1)
          Semantics(
            label: 'Today’s lesson so far',
            container: true,
            child: LandingPanel(
              tone: PanelTone.glass,
              radius: 24,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Column(
                children: <Widget>[
                  for (final CheckpointPart p in soFar)
                    _SoFarRow(
                      label:
                          'Part ${p.part} · ${formatCount(p.right)} of ${formatCount(p.size)} right',
                      xp: p.xp,
                      line: true,
                    ),
                  _SoFarRow(
                    label: 'So far today',
                    detail:
                        '${formatCount(totalRight)} of ${formatCount(totalSize)} right',
                    xp: totalXp,
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
        LandingPanel(
          tone: PanelTone.night,
          radius: 24,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                nextLevel == null ? 'Next' : 'Next · Level $nextLevel',
                style: _kicker,
              ),
              const SizedBox(height: 8),
              Text(
                'Part $next of $parts',
                style: LandingType.display(22, em: -0.035, height: 1.1),
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  text:
                      '${formatCount(nextLeft)} ${nextLeft == 1 ? 'question' : 'questions'}',
                  children: <InlineSpan>[
                    if (upTo != null && upTo > 0) ...<InlineSpan>[
                      const TextSpan(text: ' · up to '),
                      TextSpan(
                        text: '${formatCount(upTo)} XP',
                        style: const TextStyle(
                          color: LandingColors.xp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
                style: LandingType.body(
                  15,
                  height: 1.55,
                  color: LandingColors.ink88,
                ),
              ),
              if (finish != null &&
                  finish > 0 &&
                  streakAfter != null) ...<Widget>[
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    text: 'Finishing the lesson adds up to ',
                    children: <InlineSpan>[
                      TextSpan(
                        text: '${formatCount(finish)} XP',
                        style: const TextStyle(
                          color: LandingColors.xp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(
                        text:
                            ' and makes it ${formatCount(streakAfter)} ${streakAfter == 1 ? 'day' : 'days'} in a row.',
                      ),
                    ],
                  ),
                  style: LandingType.body(
                    13,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ],
          ),
        ),
        // The board's dashed row under the panel: what the streak needs, and
        // "Skip part n" beside it.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _DashedRule(),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(
                        keepLine,
                        style: LandingType.body(
                          13,
                          height: 1.55,
                          color: LandingColors.ink62,
                        ),
                      ),
                    ),
                  ),
                  if (onSkipNext != null || skipping) ...<Widget>[
                    const SizedBox(width: 12),
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: LessonQuietLink(
                        label: skipping ? 'Skipping…' : 'Skip part $next',
                        size: 14,
                        onTap: skipping ? null : onSkipNext,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
      end: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LessonWhitePill(
              label: 'Keep going',
              onPressed: skipping ? null : onContinue,
            ),
            const SizedBox(height: 6),
            const LessonBackToToday(),
          ],
        ),
      ],
    );
  }
}

TextStyle get _kicker => LandingType.mono(14, color: LandingColors.ink62);

class _SoFarRow extends StatelessWidget {
  const _SoFarRow({
    required this.label,
    required this.xp,
    this.detail,
    this.bold = false,
    this.line = false,
  });

  final String label;
  final String? detail;
  final int xp;
  final bool bold;
  final bool line;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: line
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: LandingColors.hairline)),
            )
          : null,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              detail == null ? label : '$label · $detail',
              style: LandingType.body(
                15,
                weight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          if (xp != 0)
            Text(
              contestXp(xp),
              style: LandingType.body(
                bold ? 17 : 15,
                weight: FontWeight.w700,
                color: LandingColors.xp,
              ),
            ),
        ],
      ),
    );
  }
}

class _DashedRule extends StatelessWidget {
  const _DashedRule();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final int n = (box.maxWidth / 8).floor();
        return Row(
          children: <Widget>[
            for (int i = 0; i < n; i++)
              Container(
                width: 4,
                height: 1,
                margin: const EdgeInsets.only(right: 4),
                color: LandingColors.ghostLine,
              ),
          ],
        );
      },
    );
  }
}
