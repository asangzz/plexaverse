import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';

/// The player's top line: the 44px glass ✕ back to the levels, the level's
/// name in mono, and how many blanks are filled as a 6px white bar. The
/// web's `QuizHeader` (components/contest/player/QuizShell.tsx), as the
/// comment level uses it — no "in a row", since there is one comment, not a
/// run of questions.
class CommentPlayerHeader extends StatelessWidget {
  const CommentPlayerHeader({
    required this.progress,
    required this.onQuit,
    this.label = 'Comment on a top voice',
    super.key,
  });

  /// 0–1.
  final double progress;
  final VoidCallback onQuit;

  /// The mono line between the ✕ and the right edge.
  final String label;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final double p = progress.clamp(0, 1).toDouble();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              LandingIconButton(
                glyph: LandingIcons.close,
                label: 'Leave the comment level',
                iconSize: 18,
                onPressed: onQuit,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LandingType.mono(
                    14,
                    height: 1.3,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // The web's XP slot: empty here, kept so the name stays
              // centred.
              const SizedBox(width: LandingSize.hit),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            label: 'Blanks filled',
            value: '${(p * 100).round()}%',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 6,
                color: const Color(0x17FFFFFF),
                alignment: Alignment.centerLeft,
                child: AnimatedFractionallySizedBox(
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 350),
                  curve: const Cubic(0.22, 1, 0.36, 1),
                  widthFactor: p,
                  heightFactor: 1,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: LandingColors.white,
                      borderRadius: BorderRadius.all(Radius.circular(999)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The bar that answers back, at the foot of the player. The web's
/// `ResultBar`, as the comment level uses it: a 2px top edge, the one white
/// 54px pill — Check, and after a miss the red ground, "Not quite." with its
/// line, and Try again. A right answer never shows here — it lands as the
/// finished comment.
class CommentResultBar extends StatelessWidget {
  const CommentResultBar({
    required this.missLine,
    required this.busy,
    required this.canCheck,
    required this.onCheck,
    required this.onTryAgain,
    super.key,
  });

  /// The line under "Not quite." while a miss is up; null before a check.
  final String? missLine;
  final bool busy;

  /// Every blank is filled.
  final bool canCheck;
  final VoidCallback onCheck;
  final VoidCallback onTryAgain;

  static const Color _wrongGround = Color(0xFF220A0D);
  static const Color _wrongEdge = Color(0x66FF5A5F);
  static const Color _wrongDisc = Color(0xFFFF4B4B);

  @override
  Widget build(BuildContext context) {
    final String? miss = missLine;
    final bool still = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: still ? Duration.zero : const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: miss != null ? _wrongGround : LandingColors.black,
        border: Border(
          top: BorderSide(
            color: miss != null ? _wrongEdge : LandingColors.hairline,
            width: 2,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // Present before the verdict arrives, so it is announced.
                  Semantics(
                    liveRegion: true,
                    child: miss == null
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _Miss(line: miss),
                          ),
                  ),
                  _FootButton(
                    label: miss != null ? 'Try again' : 'Check',
                    busy: busy && miss == null,
                    onPressed: miss != null
                        ? onTryAgain
                        : (canCheck && !busy ? onCheck : null),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The one white pill at the foot of a player: 54px, full width, 16 bold
/// ink; white/9 with white/50 words while it cannot be pressed. The web's
/// `FootButton`.
class _FootButton extends StatelessWidget {
  const _FootButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final Color ink = enabled ? LandingColors.lavenderInk : LandingColors.ink50;
    return LandingPressable(
      onTap: onPressed,
      enabled: enabled,
      semanticLabel: label,
      builder: (BuildContext context, bool pressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 40),
        decoration: BoxDecoration(
          color: enabled ? LandingColors.white : const Color(0x17FFFFFF),
          borderRadius: BorderRadius.circular(999),
          boxShadow: enabled && pressed ? LandingSurfaces.primaryGlow : null,
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (busy) ...<Widget>[
                SizedBox.square(
                  dimension: 15,
                  child: CircularProgressIndicator(strokeWidth: 2, color: ink),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: LandingType.body(
                  16,
                  weight: FontWeight.w700,
                  height: 1.2,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Not quite." — a red disc with a cross (a shape as well as a colour), the
/// verdict and its line. The web's `VerdictBody` for a miss.
class _Miss extends StatelessWidget {
  const _Miss({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: CommentResultBar._wrongDisc,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const LandingIcon(LandingIcons.close, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Not quite.',
                style: LandingType.body(
                  17,
                  weight: FontWeight.w800,
                  height: 1.25,
                  color: const Color(0xFFFF8A8A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                line,
                style: LandingType.body(
                  14,
                  height: 1.625,
                  color: const Color(0xFFFFB3B3),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The post the comment answers: its author in mono and its first line, on
/// the boards' night-corner card. The web's `PostCard`.
class CommentPostCard extends StatelessWidget {
  const CommentPostCard({
    required this.author,
    required this.firstLine,
    super.key,
  });

  final String author;
  final String firstLine;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'The post',
      container: true,
      child: LandingPanel(
        tone: PanelTone.nightCorner,
        radius: 28,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                author,
                style: LandingType.mono(14, color: LandingColors.ink62),
              ),
              const SizedBox(height: 8),
              Text(firstLine, style: LandingType.body(17, height: 1.6)),
            ],
          ),
        ),
      ),
    );
  }
}
