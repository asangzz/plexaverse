import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../application/lesson_controllers.dart';
import 'lesson_ui.dart';

/// One multiple-choice question's options — the web's
/// `components/contest/player/ChoiceView.tsx`, on the LandingLesson boards.
///
/// ## The verdict is a prop, and only the server's
///
/// No answer key reaches the app before an answer — `PublicQuizItem` carries
/// none — so the option to paint lavender arrives with the verdict, as the
/// server's `correctOption`, and this view never works one out. Before the
/// verdict every option looks the same but the picked one, which is the
/// point. `test/features/contest/no_client_grading_test.dart` holds this
/// file to that, and names the one line where the reveal compares.
class ChoiceView extends StatelessWidget {
  const ChoiceView({
    required this.options,
    required this.picked,
    required this.verdict,
    required this.onPick,
    this.keptOnly = false,
    super.key,
  });

  /// In THIS learner's order. A pick travels back as the option's text.
  final List<String> options;

  /// The pick before Check. Ignored once [verdict] is in, which carries the
  /// answer the server recorded.
  final String? picked;

  /// The server's verdict, once there is one. Locks every option.
  final LessonAnswer? verdict;

  /// Null while nothing can be picked — an answer in flight, or the
  /// question already answered.
  final ValueChanged<String>? onPick;

  /// The answer did not go through: only the kept pick is drawn, under "Your
  /// choice is kept", until it is sent again.
  final bool keptOnly;

  @override
  Widget build(BuildContext context) {
    final LessonAnswer? answer = verdict;
    final bool locked = answer != null;
    // The server's right option, and the answer it recorded — on a replay,
    // the first attempt's rather than this device's pick.
    final String? rightOption = answer?.correctOption;
    final String? shown = answer?.value ?? picked;

    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < options.length; i++) {
      final String option = options[i];
      final bool isPicked = option == shown;
      if (keptOnly && !isPicked) continue;
      // The reveal: the server's right option, painted once its verdict is
      // in. The one comparison with it in the slice.
      final bool isRight = locked && option == rightOption;
      rows.add(
        _OptionRow(
          text: option,
          selected: isPicked,
          look: !locked
              ? (isPicked ? _Look.picked : _Look.open)
              : isRight
              ? _Look.right
              : isPicked
              ? _Look.wrongPick
              : _Look.quiet,
          answered: locked,
          onTap: locked || keptOnly || onPick == null
              ? null
              : () => onPick!(option),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (keptOnly) ...<Widget>[
          Text(
            'Your choice is kept',
            style: LandingType.body(14, color: LandingColors.ink62),
          ),
          const SizedBox(height: 10),
        ],
        for (int i = 0; i < rows.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 10),
          rows[i],
        ],
      ],
    );
  }
}

/// How one option looks: open, picked, or — after the verdict — the right
/// one (always lavender, even when the learner picked another: the sheet
/// says they were wrong, this says which one was right), their wrong pick,
/// or the rest, quiet.
enum _Look { open, picked, right, wrongPick, quiet }

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.text,
    required this.selected,
    required this.look,
    required this.answered,
    required this.onTap,
  });

  final String text;

  /// The learner's pick — or, once answered, the answer on record.
  final bool selected;
  final _Look look;
  final bool answered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool lavender = look == _Look.picked || look == _Look.right;
    final Color ink = switch (look) {
      _Look.picked || _Look.right => LandingColors.lavenderInk,
      _Look.wrongPick => LandingColors.ink88,
      _Look.quiet => LandingColors.ink55,
      _Look.open => LandingColors.white,
    };
    final List<String> chips = <String>[
      if (answered && selected) 'Your answer',
      if (look == _Look.right) 'Right answer',
      if (look == _Look.wrongPick) 'Not right',
    ];

    return MergeSemantics(
      child: Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        checked: selected,
        enabled: onTap != null,
        value: switch (look) {
          _Look.right => 'Right answer',
          _Look.wrongPick => 'Your answer',
          _ => null,
        },
        child: LandingPressable(
          onTap: onTap,
          isButton: false,
          builder: (BuildContext context, bool pressed) => AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: double.infinity,
            constraints: BoxConstraints(minHeight: answered ? 50 : 56),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              gradient: lavender ? LandingSurfaces.lavender : null,
              color: switch (look) {
                _Look.open =>
                  pressed ? LandingColors.ghostHover : LandingColors.glass,
                _Look.wrongPick => LandingColors.glass,
                _ => null,
              },
              borderRadius: BorderRadius.circular(20),
              border: switch (look) {
                _Look.open => Border.all(color: LandingColors.glassLine),
                _Look.wrongPick => Border.all(color: LandingColors.ghostLine),
                _Look.quiet => Border.all(color: LandingColors.hairline),
                _ => null,
              },
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        text,
                        style: LandingType.body(
                          16,
                          height: 1.5,
                          weight: lavender ? FontWeight.w700 : FontWeight.w400,
                          color: ink,
                        ),
                      ),
                      if (chips.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            for (final String c in chips)
                              LessonChip(c, onLavender: lavender),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (lavender) ...<Widget>[
                  const SizedBox(width: 12),
                  const LandingIcon(
                    LandingIcons.check,
                    size: 20,
                    color: LandingColors.lavenderInk,
                  ),
                ] else if (look == _Look.wrongPick) ...<Widget>[
                  const SizedBox(width: 12),
                  const LandingIcon(
                    kLessonCross,
                    size: 19,
                    color: LandingColors.red,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
