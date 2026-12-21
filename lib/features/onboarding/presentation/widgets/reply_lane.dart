import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import 'chat_lane.dart';
import 'onboarding_glyphs.dart';

/// A reply — **the answer IS the user's own message.**
///
/// As the boards draw it (30 Nov 2026): a white pill in the user's lane,
/// 52px, the step's icon, the words, and the paper plane. White is not the
/// lavender of a sent bubble, so an option not yet sent never looks sent; on
/// a tap the pill unmounts and the bubble with the same words mounts in the
/// same lane. Pressing lifts the pill's glow, as the web's hover does.
class ReplyChip extends StatelessWidget {
  const ReplyChip({
    required this.label,
    required this.onTap,
    this.icon,
    super.key,
  });

  /// Also the text of the bubble this becomes. The two must never diverge.
  final String label;

  final VoidCallback? onTap;

  /// The board's icon before the words ("I'm ready" has the rocket).
  final LandingGlyph? icon;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return LandingPressable(
      onTap: onTap,
      enabled: enabled,
      builder: (BuildContext context, bool pressed) => Opacity(
        opacity: enabled ? 1 : 0.5,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: LandingSize.hitLarge),
          padding: const EdgeInsets.fromLTRB(20, 8, 18, 8),
          decoration: BoxDecoration(
            color: LandingColors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: <BoxShadow>[
              if (pressed)
                const BoxShadow(
                  color: Color(0xBFB8B0FF),
                  offset: Offset(0, 18),
                  blurRadius: 50,
                  spreadRadius: -16,
                ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                LandingIcon(icon!, size: 18, color: LandingColors.lavenderInk),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  label,
                  style: LandingType.body(
                    16,
                    weight: FontWeight.w700,
                    height: 1.4,
                    color: LandingColors.lavenderInk,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const LandingIcon(
                OnboardingGlyphs.send,
                size: 16,
                color: LandingColors.lavenderInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A skip, or any other answer that is not a message, in the reply lane:
/// the boards' ghost pill — glass, its line, 44px, and **no** paper plane:
/// "a skip is a refusal to send, not a message."
class ReplySkipChip extends StatelessWidget {
  const ReplySkipChip({
    required this.label,
    required this.onTap,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final LandingGlyph? icon;

  @override
  Widget build(BuildContext context) =>
      GhostButton(label: label, onPressed: onTap, icon: icon);
}

/// Puts a step's replies in the user's lane — the web's `UserTurnRow`:
/// right-aligned, at most 78% of the column, "Tap to send" over them until
/// the user has sent anything, and the user's face beside them when the line
/// above is not already theirs (a 32px gap keeps the column when it is).
class ReplyLane extends StatelessWidget {
  const ReplyLane({required this.chips, this.hint, this.face, super.key});

  final List<Widget> chips;

  /// "Tap to send", only until the gesture has been learned.
  final String? hint;

  /// The user's face; null keeps its column empty.
  final Widget? face;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: ChatLaneMetrics.userWidth(context),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                if (hint != null) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Text(
                      hint!,
                      style: LandingType.mono(
                        13,
                        lineHeight: 20,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: chips,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        face ??
            const SizedBox(
              width: ChatLaneMetrics.userFace,
              height: ChatLaneMetrics.userFace,
            ),
      ],
    );
  }
}
