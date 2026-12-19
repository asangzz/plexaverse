import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../plexa/presentation/widgets/plexa_moment.dart';
import '../../domain/placement_repository.dart';
import '../../domain/placement_words.dart';
import 'placement_parts.dart';

/// One question, one screen. A port of the web's `PlacementQuestion.tsx`.
///
/// ## No feedback, by construction
///
/// The item has no answer key — the server strips it — so this screen could
/// not mark an answer if it tried. Next sends the option's TEXT and the next
/// screen is simply the next question: no tick, no colour, no "nice". A
/// placement test that teaches mid-way measures the teaching.
/// `test/features/placement/placement_no_verdict_test.dart` holds this file
/// to that.
///
/// ## The picked row takes the 12% step, not white and not a colour
///
/// Next is the screen's one white pill. A white row beside it would be two,
/// and green or amber is exactly what a marked answer looks like — the wrong
/// thing to suggest about an answer nobody has marked. Nor the lesson's
/// lavender pick: the web's placement rows are the glass tile and the 12%
/// step (`tile` / `nowFill` in components/contest/ui.tsx), and so are these.
///
/// ## Mounted once per question
///
/// The page keys this by attempt and handle, so a new question starts with
/// nothing picked rather than inheriting the last pick by position.
///
/// ## The leave line follows the clock, the server decides
///
/// Under Next it says the rules for leaving while the close is far off, the
/// time once it is near, and — past `closesAt` by this device's clock — that
/// the time may have run out. Next stays live through all three: a device
/// clock that runs fast would otherwise freeze a learner out of answers the
/// server still takes. A late answer is refused, and the page goes back to
/// the intro on a fresh read.
class PlacementQuestion extends StatefulWidget {
  const PlacementQuestion({
    required this.step,
    required this.item,
    required this.skill,
    required this.answering,
    required this.onAnswer,
    this.error,
    this.notice,
    super.key,
  });

  final PlacementStep step;
  final PublicPlacementItem item;
  final ObjectiveSkill skill;

  /// The answer is in flight. The pick is already sent, so it is frozen.
  final bool answering;

  /// Why the last answer did not go through.
  final String? error;

  /// One line above the question, when the learner needs telling why it is a
  /// new test.
  final String? notice;
  final ValueChanged<String> onAnswer;

  @override
  State<PlacementQuestion> createState() => _PlacementQuestionState();
}

class _PlacementQuestionState extends State<PlacementQuestion> {
  String? _picked;

  /// Wakes the leave line when its wording is due to change.
  Timer? _turn;

  @override
  void initState() {
    super.initState();
    _armTurn();
  }

  @override
  void didUpdateWidget(PlacementQuestion old) {
    super.didUpdateWidget(old);
    if (old.step.closesAt != widget.step.closesAt) _armTurn();
  }

  void _armTurn() {
    _turn?.cancel();
    _turn = null;
    final DateTime now = DateTime.now();
    final List<DateTime> turns = leaveLineTurns(widget.step.closesAt, now);
    if (turns.isEmpty) return;
    _turn = Timer(turns.first.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _armTurn();
    });
  }

  @override
  void dispose() {
    _turn?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PlacementStep step = widget.step;
    final PublicPlacementItem item = widget.item;
    final String? picked = _picked;
    final String? passage = item.passage;
    final String? notice = widget.notice;
    final String? error = widget.error;

    return PlacementStack(
      children: <Widget>[
        if (PlacementNotice.shows(notice)) PlacementNotice(notice!),
        Row(
          children: <Widget>[
            Expanded(
              child: PlacementStack(
                gap: 16,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          widget.skill.label,
                          style: PlacementLook.kicker,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        widget.skill.partOf,
                        style: PlacementLook.meta.copyWith(
                          fontFeatures: PlacementLook.tabular,
                        ),
                      ),
                    ],
                  ),
                  _Progress(
                    value: progressOf(step.answered, step.estimatedTotal),
                  ),
                  Text(
                    questionCount(step.answered, step.estimatedTotal),
                    style: PlacementLook.meta.copyWith(
                      fontFeatures: PlacementLook.tabular,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            const PlexaMoment(PlexaMomentClip.placementStudying, width: 104),
          ],
        ),
        if (passage != null && passage.isNotEmpty)
          Semantics(
            label: 'Passage',
            container: true,
            child: PlacementPanel(
              child: Text(
                passage,
                style: LandingType.body(
                  17,
                  height: 1.7,
                  color: LandingColors.ink88,
                ),
              ),
            ),
          ),
        Semantics(
          header: true,
          child: Text(
            item.prompt,
            style: LandingType.display(
              22,
              weight: FontWeight.w700,
              em: -0.02,
              height: 1.3,
            ),
          ),
        ),
        PlacementStack(
          gap: 12,
          children: <Widget>[
            for (int i = 0; i < item.options.length; i++)
              _Option(
                number: i + 1,
                text: item.options[i],
                picked: item.options[i] == picked,
                onTap: widget.answering
                    ? null
                    : () => setState(() => _picked = item.options[i]),
              ),
          ],
        ),
        PlacementStack(
          gap: 16,
          children: <Widget>[
            PrimaryButton(
              label: 'Next',
              trailingIcon: widget.answering ? null : LandingIcons.arrowRight,
              expand: true,
              busy: widget.answering,
              onPressed: picked == null || widget.answering
                  ? null
                  : () => widget.onAnswer(picked),
            ),
            Text(
              leaveLine(
                closesAt: step.closesAt,
                answered: step.answered,
                now: DateTime.now(),
              ),
              style: PlacementLook.meta.copyWith(
                fontFeatures: PlacementLook.tabular,
              ),
            ),
          ],
        ),
        if (error != null)
          PlacementErrorLine(title: 'Not sent yet', message: error),
      ],
    );
  }
}

/// Solid white behind you, 14% ahead — the journey's spine, laid flat.
class _Progress extends StatelessWidget {
  const _Progress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Test progress',
    value: '${(value * 100).round()}%',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 6,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(color: LandingColors.white.withValues(alpha: 0.14)),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: const ColoredBox(color: LandingColors.white),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One option row: its number, then its words. Numbers rather than A–D, as on
/// the web, where they are the keys that pick.
///
/// Picked or not, the same glass — only its step moves: the tile at rest,
/// the 12% step and a white/28 edge when picked. See the class doc on
/// [PlacementQuestion].
class _Option extends StatelessWidget {
  const _Option({
    required this.number,
    required this.text,
    required this.picked,
    required this.onTap,
  });

  final int number;
  final String text;
  final bool picked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: picked,
      button: true,
      enabled: onTap != null,
      child: LandingPressable(
        isButton: false,
        onTap: onTap,
        builder: (BuildContext context, bool pressed) {
          final Color fill = picked || pressed
              ? LandingColors.ghostHover
              : LandingColors.glass;
          final Color edge = picked
              ? LandingColors.white.withValues(alpha: 0.28)
              : pressed
              ? LandingColors.ghostLine
              : LandingColors.glassLine;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: LandingSize.hit),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: edge),
            ),
            child: Row(
              children: <Widget>[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: picked
                          ? LandingColors.white
                          : LandingColors.glassLine,
                    ),
                  ),
                  child: Text(
                    '$number',
                    style: LandingType.display(
                      14,
                      weight: FontWeight.w700,
                      height: 1,
                      color: picked ? LandingColors.white : LandingColors.ink55,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    text,
                    style: LandingType.body(
                      17,
                      height: 1.5,
                      color: picked ? LandingColors.white : LandingColors.ink88,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
