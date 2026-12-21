import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../domain/contest_words.dart';
import '../../../domain/lesson_rules.dart';
import 'checkpoint_view.dart';
import 'lesson_shell.dart';
import 'lesson_ui.dart';

/// A lesson part's start screen — the web's `PartIntro.tsx` on the
/// LandingLessonStart board: where the part sits on today's path, how many
/// questions it holds, how it works, and Start.
///
/// The round's figures ("A right answer: +12 XP", the day's end in the
/// round's zone) come from its rules ([LessonRules]); a figure the rules do
/// not carry is left out, as the web leaves it.
class PartIntro extends StatelessWidget {
  const PartIntro({
    required this.part,
    required this.parts,
    required this.size,
    required this.total,
    required this.level,
    required this.done,
    required this.paused,
    required this.setOnly,
    required this.ownInPart,
    required this.streak,
    required this.onStart,
    required this.onQuit,
    required this.onSkip,
    required this.skipping,
    this.right,
    this.wrongSet,
    this.wrongOwn,
    this.timezone,
    super.key,
  });

  /// What a right answer pays at today's band, when the round's rules are in.
  final int? right;

  /// A wrong first try on a set question (≤ 0).
  final int? wrongSet;

  /// A wrong first try on a question written for the learner (≤ 0).
  final int? wrongOwn;

  /// The round's timezone: the clock line names its midnight.
  final String? timezone;

  /// 1-based.
  final int part;
  final int parts;

  /// This part's questions.
  final int size;

  /// The day's questions.
  final int total;

  /// The part's place on today's path, when the path is in.
  final ({int n, int of})? level;

  /// The parts already answered in full.
  final List<CheckpointPart> done;
  final bool paused;

  /// The day was opened and none of the learner's own questions could be
  /// written.
  final bool setOnly;
  final int ownInPart;

  /// Days in a row, when the overview is in.
  final int? streak;
  final VoidCallback onStart;
  final VoidCallback onQuit;

  /// Null: this part cannot be skipped from here.
  final VoidCallback? onSkip;
  final bool skipping;

  @override
  Widget build(BuildContext context) {
    final String partWord = parts > 1
        ? 'Lesson part $part of $parts'
        : 'Lesson';
    final ({int n, int of})? l = level;
    final String kicker = l == null
        ? partWord
        : 'Level ${l.n} of ${l.of} · $partWord';
    final bool even = parts > 1 && total % parts == 0;
    final String dayLine = setOnly
        ? parts > 1
              ? even
                    ? '${capitalNumber(parts)} parts of ${formatCount(total ~/ parts)} set questions today.'
                    : '${capitalNumber(parts)} parts, ${formatCount(total)} set questions today.'
              : '${formatCount(total)} set questions today.'
        : parts > 1
        ? 'Today’s lesson has ${formatCount(parts)} parts and ${formatCount(total)} questions.'
        : 'Today’s lesson has ${formatCount(total)} questions.';
    final int doneRight = done.fold(
      0,
      (int a, CheckpointPart p) => a + p.right,
    );
    final int doneSize = done.fold(0, (int a, CheckpointPart p) => a + p.size);
    final int doneXp = done.fold(0, (int a, CheckpointPart p) => a + p.xp);
    final String ownPhrase = ownInPart == size
        ? 'All ${formatCount(size)} of these are'
        : '${formatCount(ownInPart)} of these ${formatCount(size)} ${ownInPart == 1 ? 'is' : 'are'}';
    final String finishWord = parts > 1
        ? 'Finish ${allOf(parts)} parts'
        : 'Finish the lesson';
    final int? s = streak;
    final String clock = s != null && !paused
        ? '$finishWord ${byDayEnd(timezone)} to make it ${formatCount(s + 1)} ${s + 1 == 1 ? 'day' : 'days'} in a row.'
        : '$finishWord ${byDayEnd(timezone)}.';
    final int? r = right;
    final int? ws = wrongSet;
    final int? wo = wrongOwn;
    final bool figures = !paused && r != null && r > 0;
    final bool plainRules = setOnly || ownInPart == 0;

    return LessonFrame(
      header: LessonQuizHeader(
        label: parts > 1 ? 'Lesson · part $part of $parts' : 'Lesson',
        onClose: onQuit,
        segments: List<LessonSegment>.filled(size, LessonSegment.todo),
        progressLabel: 'Questions answered in this part',
        trailing: onSkip != null || skipping
            ? LessonQuietLink(
                label: skipping ? 'Skipping…' : kSkipPartLabel,
                size: 14,
                onTap: skipping ? null : onSkip,
              )
            : null,
      ),
      // The board's main: 28 over the heading block.
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
      gap: 16,
      content: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              kicker,
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
            const SizedBox(height: 10),
            Semantics(
              header: true,
              child: Text(
                '${formatCount(size)} ${size == 1 ? 'question' : 'questions'}',
                style: LandingType.display(30, em: -0.04, height: 1.08),
              ),
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                text: dayLine,
                children: <InlineSpan>[
                  if (done.isNotEmpty) ...<InlineSpan>[
                    TextSpan(
                      text:
                          ' ${done.length == 1 ? 'Part ${done.first.part} is done' : 'Parts ${andList(<Object>[for (final CheckpointPart p in done) p.part])} are done'}: '
                          '${formatCount(doneRight)} of ${formatCount(doneSize)} right',
                    ),
                    if (doneXp != 0) ...<InlineSpan>[
                      const TextSpan(text: ', '),
                      TextSpan(
                        text: contestXp(doneXp),
                        style: const TextStyle(
                          color: LandingColors.xp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const TextSpan(text: '.'),
                  ],
                ],
              ),
              style: LandingType.body(
                16,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
        ),
        if (paused) const LessonPausedCard(kPausedDuring),
        if (setOnly)
          LandingPanel(
            tone: PanelTone.night,
            radius: 24,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Today’s lesson has ${formatCount(total)} questions',
                  style: LandingType.body(
                    17,
                    weight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'The questions for your work couldn’t be written today, so the lesson is the set questions only. Finishing it still counts for your days in a row.',
                  style: LandingType.body(
                    15,
                    height: 1.6,
                    color: LandingColors.ink88,
                  ),
                ),
              ],
            ),
          ),
        LandingPanel(
          tone: PanelTone.glass,
          radius: 24,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  'How it works',
                  style: LandingType.mono(
                    14,
                    weight: FontWeight.w500,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const _Rule(glyph: _one, text: 'Only your first try counts.'),
              if (figures && plainRules) ...<Widget>[
                const SizedBox(height: 12),
                _Rule(
                  glyph: _tick,
                  spans: <InlineSpan>[
                    const TextSpan(text: 'Right: '),
                    _xp(contestXp(r)),
                    const TextSpan(text: '.'),
                    if (ws != null && ws < 0) ...<InlineSpan>[
                      const TextSpan(text: ' Wrong first try: '),
                      _xp(contestXp(ws)),
                      const TextSpan(text: '.'),
                    ],
                  ],
                ),
              ],
              if (figures && !plainRules) ...<Widget>[
                const SizedBox(height: 12),
                _Rule(
                  glyph: _tick,
                  spans: <InlineSpan>[
                    const TextSpan(text: 'A right answer: '),
                    _xp(contestXp(r)),
                    const TextSpan(text: '.'),
                  ],
                ),
                if (ws != null && wo != null && (ws < 0 || wo < 0)) ...<Widget>[
                  const SizedBox(height: 12),
                  _Rule(
                    glyph: _minus,
                    spans: <InlineSpan>[
                      const TextSpan(text: 'A wrong first try: '),
                      _xp(contestXp(ws)),
                      const TextSpan(text: ', or '),
                      _xp(contestXp(wo)),
                      const TextSpan(
                        text: ' on a question marked “For your work”.',
                      ),
                    ],
                  ),
                ],
              ],
              if (!setOnly && ownInPart > 0) ...<Widget>[
                const SizedBox(height: 12),
                _Rule(glyph: _case, text: '$ownPhrase written for your work.'),
              ],
            ],
          ),
        ),
      ],
      end: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LessonClockLine(clock),
            const SizedBox(height: 12),
            LessonWhitePill(
              label: parts > 1 ? 'Start part $part' : 'Start the lesson',
              onPressed: skipping ? null : onStart,
            ),
            const SizedBox(height: 6),
            const LessonBackToToday(),
          ],
        ),
      ],
    );
  }
}

const LandingGlyph _one = LandingGlyph(
  '<path d="M12 5v14M8 9l4-4"/>',
  stroke: 2.2,
);
const LandingGlyph _tick = LandingGlyph(
  '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
  stroke: 2.4,
);
const LandingGlyph _minus = LandingGlyph('<path d="M6 12h12"/>', stroke: 2.2);

/// An XP figure inside a rule, in the XP colour (the web's `Xp`).
TextSpan _xp(String figure) => TextSpan(
  text: figure,
  style: const TextStyle(color: LandingColors.xp, fontWeight: FontWeight.w700),
);
const LandingGlyph _case = LandingGlyph(
  '<rect x="3.5" y="7" width="17" height="12.5" rx="2.5"/>'
  '<path d="M9 7V5.5A1.5 1.5 0 0 1 10.5 4h3A1.5 1.5 0 0 1 15 5.5V7"/>',
  stroke: 1.8,
);

class _Rule extends StatelessWidget {
  const _Rule({required this.glyph, this.text, this.spans});

  final LandingGlyph glyph;
  final String? text;
  final List<InlineSpan>? spans;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: LandingColors.dockTile,
          ),
          child: LandingIcon(glyph, size: 15),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text.rich(
              TextSpan(text: text, children: spans),
              style: LandingType.body(
                15,
                height: 1.55,
                color: LandingColors.ink88,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
