import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../domain/contest_words.dart';
import 'lesson_ui.dart';

/// The player's frame around one question — the web's `QuizShell.tsx`,
/// `VerdictSheet.tsx` and `LessonPlayerSkeleton.tsx` (the LandingLesson,
/// LandingLessonRight and LandingLessonNotQuite boards).
///
/// The header (✕, where the learner is, what this part has paid so far and
/// the part's segments), the foot that checks a pick, the verdict sheet
/// pinned to the foot once the server has answered, and the outline shown
/// while the lesson is opened.

/// One segment of the header's bar: a question of this part.
enum LessonSegment {
  /// Answered.
  done,

  /// On screen.
  current,

  /// Still to come.
  todo,
}

/// The header of a question, a part's start and a checkpoint.
class LessonQuizHeader extends StatelessWidget {
  const LessonQuizHeader({
    required this.label,
    required this.onClose,
    this.segments,
    this.progress = 0,
    this.progressLabel,
    this.xp,
    this.trailing,
    this.streak = 0,
    super.key,
  });

  /// "Lesson · part 2 of 3", or "Lesson".
  final String label;
  final VoidCallback onClose;

  /// This part's questions, one segment each. Null: one plain bar at
  /// [progress].
  final List<LessonSegment>? segments;
  final double progress;

  /// What the bar says to a screen reader: "Question 3 of 5".
  final String? progressLabel;

  /// What this part has paid so far; drawn only above zero.
  final int? xp;

  /// Drawn in place of the XP: "Skip this part".
  final Widget? trailing;

  /// Right answers in a row, as the run counts them.
  final int streak;

  @override
  Widget build(BuildContext context) {
    final int? paid = xp;
    final Widget right =
        trailing ??
        (paid != null && paid > 0
            ? Semantics(
                label: 'This part so far: ${contestXp(paid)}',
                excludeSemantics: true,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: LandingSize.hit),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      contestXp(paid),
                      style: LandingType.body(
                        15,
                        weight: FontWeight.w700,
                        color: LandingColors.xp,
                      ),
                    ),
                  ),
                ),
              )
            : const SizedBox(width: LandingSize.hit));
    final List<LessonSegment>? segs = segments;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              LessonCloseButton(onPressed: onClose),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: LandingType.mono(14, color: LandingColors.ink62),
                ),
              ),
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: LandingSize.hit),
                child: Align(
                  alignment: Alignment.centerRight,
                  widthFactor: 1,
                  child: right,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            label: progressLabel ?? 'Lesson progress',
            value: segs == null ? '${(progress * 100).round()}%' : null,
            child: ExcludeSemantics(
              child: segs == null
                  ? _PlainBar(progress: progress)
                  : _Segments(segs),
            ),
          ),
          if (streak >= 2) ...<Widget>[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                '$streak in a row',
                style: LandingType.body(
                  12,
                  weight: FontWeight.w800,
                  color: LandingColors.live,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments(this.segments);

  final List<LessonSegment> segments;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (int i = 0; i < segments.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: switch (segments[i]) {
                  LessonSegment.current => LandingColors.lavender,
                  LessonSegment.done => LandingColors.white,
                  LessonSegment.todo => LandingColors.dockTile,
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PlainBar extends StatelessWidget {
  const _PlainBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 6,
        child: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: ColoredBox(color: LandingColors.dockTile),
            ),
            FractionallySizedBox(
              widthFactor: progress.clamp(0, 1).toDouble(),
              child: const ColoredBox(color: LandingColors.white),
            ),
          ],
        ),
      ),
    );
  }
}

/// The server's verdict, as the sheet shows it.
class LessonVerdict {
  const LessonVerdict({
    required this.correct,
    required this.explain,
    required this.solution,
  });

  final bool correct;
  final String explain;

  /// The server's right option.
  final String solution;
}

/// Under a question still to answer: when the part closes, and "Check".
class LessonAnswerFoot extends StatelessWidget {
  const LessonAnswerFoot({
    required this.helper,
    required this.canCheck,
    required this.checking,
    required this.onCheck,
    super.key,
  });

  final String helper;
  final bool canCheck;
  final bool checking;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: <double>[0, 0.12],
          colors: <Color>[Color(0x00000000), LandingColors.black],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              helper,
              style: LandingType.body(
                13,
                height: 1.65,
                color: LandingColors.ink55,
              ),
            ),
            const SizedBox(height: 12),
            LessonWhitePill(
              label: 'Check',
              busy: checking,
              onPressed: canCheck ? onCheck : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// The verdict, pinned to the foot: "Right" on the night card, "Not quite"
/// on the ink one; the figure; the right option or what a first try costs;
/// why; and Continue.
///
/// Large text (LandingLessonLargeText; the web's `VerdictSheet`): when the
/// card would take more than 60% of the screen it offers "Show the
/// question", which folds it down to "Show the answer" and Continue, so the
/// question above can be read again. The fold is this card's own UI state.
class LessonVerdictSheet extends StatefulWidget {
  const LessonVerdictSheet({
    required this.verdict,
    required this.figure,
    required this.note,
    required this.last,
    required this.onContinue,
    this.costLine = 'Only your first try counts.',
    super.key,
  });

  final LessonVerdict verdict;

  /// Under a wrong verdict's title: what a wrong first try costs.
  final String? costLine;

  /// "+12 XP", "Not scored", or null for nothing to say.
  final String? figure;

  /// The finishing bonus's line, on the answer that finished the day.
  final String? note;

  /// The next stop is the score: "See your score".
  final bool last;
  final VoidCallback onContinue;

  @override
  State<LessonVerdictSheet> createState() => _LessonVerdictSheetState();
}

class _LessonVerdictSheetState extends State<LessonVerdictSheet> {
  final ScrollController _scroll = ScrollController();

  /// The card is taller than 60% of the screen (it scrolls under its cap).
  bool _tall = false;
  bool _folded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _measure() {
    if (!mounted || _folded || !_scroll.hasClients) return;
    final bool tall = _scroll.position.maxScrollExtent > 0;
    if (tall != _tall) setState(() => _tall = tall);
  }

  @override
  Widget build(BuildContext context) {
    final bool right = widget.verdict.correct;
    final String continueLabel = widget.last ? 'See your score' : 'Continue';
    if (_folded) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: LandingPanel(
          tone: right ? PanelTone.night : PanelTone.ink,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: LessonQuietLink(
                  label: 'Show the answer',
                  size: 14,
                  onTap: () => setState(() => _folded = false),
                ),
              ),
              const SizedBox(height: 8),
              LessonWhitePill(
                label: continueLabel,
                onPressed: widget.onContinue,
              ),
            ],
          ),
        ),
      );
    }
    final double cap = MediaQuery.sizeOf(context).height * 0.6;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: LandingPanel(
        tone: right ? PanelTone.night : PanelTone.ink,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (_tall) ...<Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: LessonQuietLink(
                  label: 'Show the question',
                  size: 14,
                  onTap: () => setState(() => _folded = true),
                ),
              ),
              const SizedBox(height: 8),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: cap),
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: (_) {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _measure(),
                  );
                  return false;
                },
                child: SingleChildScrollView(
                  controller: _scroll,
                  child: _VerdictBody(
                    verdict: widget.verdict,
                    figure: widget.figure,
                    note: widget.note,
                    costLine: widget.costLine,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            LessonWhitePill(label: continueLabel, onPressed: widget.onContinue),
          ],
        ),
      ),
    );
  }
}

class _VerdictBody extends StatelessWidget {
  const _VerdictBody({
    required this.verdict,
    required this.figure,
    required this.note,
    required this.costLine,
  });

  final LessonVerdict verdict;
  final String? figure;
  final String? note;
  final String? costLine;

  @override
  Widget build(BuildContext context) {
    final bool right = verdict.correct;
    final String title = right ? 'Right' : 'Not quite';
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              _VerdictDisc(right: right),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: LandingType.display(28, em: -0.04, height: 1.05),
                  ),
                ),
              ),
              if (figure != null) ...<Widget>[
                const SizedBox(width: 12),
                Text(
                  figure!,
                  style: LandingType.body(
                    18,
                    weight: FontWeight.w700,
                    color: figure == 'Not scored'
                        ? LandingColors.ink62
                        : LandingColors.xp,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          if (right)
            Text(
              '“${verdict.solution}”',
              style: LandingType.body(16, height: 1.55),
            )
          else ...<Widget>[
            if (costLine case final String cost) ...<Widget>[
              Text(
                cost,
                style: LandingType.body(
                  13,
                  height: 1.6,
                  color: LandingColors.ink62,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              'Right answer: “${verdict.solution}”',
              style: LandingType.body(16, height: 1.5),
            ),
          ],
          if (verdict.explain.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            Text(
              'Why',
              style: LandingType.mono(13, color: LandingColors.ink62),
            ),
            const SizedBox(height: 6),
            Text(
              verdict.explain,
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink88,
              ),
            ),
          ],
          if (note != null) ...<Widget>[
            const SizedBox(height: 14),
            Text(
              note!,
              style: LandingType.body(
                13,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VerdictDisc extends StatelessWidget {
  const _VerdictDisc({required this.right});

  final bool right;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: right ? LandingColors.live : LandingColors.glass,
        border: right ? null : Border.all(color: LandingColors.ghostLine),
      ),
      child: LandingIcon(
        right ? LandingIcons.check : kLessonCross,
        size: 22,
        color: right ? LandingColors.lavenderInk : LandingColors.white,
      ),
    );
  }
}

/// The question's outline while the lesson is opened or read — the web's
/// `LessonPlayerSkeleton`.
class LessonSkeleton extends StatelessWidget {
  const LessonSkeleton({
    required this.label,
    required this.onQuit,
    this.writing = false,
    super.key,
  });

  /// One line for a screen reader: "Getting today’s lesson ready".
  final String label;
  final VoidCallback onQuit;

  /// The day's own questions are being written: say it can take a moment.
  final bool writing;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: LandingColors.black,
      child: SafeArea(
        child: Semantics(
          container: true,
          liveRegion: true,
          label: label,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Semantics(
                          container: true,
                          child: LessonCloseButton(onPressed: onQuit),
                        ),
                        const Spacer(),
                        const ExcludeSemantics(
                          child: LandingSkeleton(
                            width: 150,
                            height: 14,
                            radius: 6,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: LandingSize.hit),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const _Segments(<LessonSegment>[
                      LessonSegment.todo,
                      LessonSegment.todo,
                      LessonSegment.todo,
                      LessonSegment.todo,
                      LessonSegment.todo,
                    ]),
                  ],
                ),
              ),
              Expanded(
                child: ExcludeSemantics(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints box) {
                        final double w = box.maxWidth;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            LandingSkeleton(width: w, height: 26, radius: 8),
                            const SizedBox(height: 10),
                            LandingSkeleton(
                              width: w * 0.64,
                              height: 26,
                              radius: 8,
                            ),
                            const SizedBox(height: 18),
                            for (final double f in const <double>[
                              0.62,
                              0.48,
                              0.70,
                              0.54,
                            ]) ...<Widget>[
                              Container(
                                width: w,
                                constraints: const BoxConstraints(
                                  minHeight: 56,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                alignment: Alignment.centerLeft,
                                decoration: BoxDecoration(
                                  color: LandingColors.glass,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: LandingColors.glassLine,
                                  ),
                                ),
                                child: LandingSkeleton(
                                  width: (w - 38) * f,
                                  height: 14,
                                  radius: 6,
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (writing) ...<Widget>[
                              const SizedBox(height: 8),
                              const LessonClockLine(
                                'Writing today’s questions for your work. This can take a few seconds.',
                                size: 14,
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const LandingSkeleton(height: 13, radius: 6),
                      const SizedBox(height: 12),
                      LessonWhitePill(label: 'Check', onPressed: null),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
