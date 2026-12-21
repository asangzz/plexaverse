import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import 'onboarding_progress.dart';

/// The onboarding screen's top bar, as the phone boards draw it (LandingOnb*,
/// the web's `OnboardingChat` header under 640px): Plexa at the start, the
/// step's name and percent over seven parts in the middle, and the way out
/// at the end — 12px apart, 12px from the top, no hairline under it.
class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({
    required this.progress,
    required this.onLogout,
    this.lead,
    super.key,
  });

  final OnboardingProgressPart progress;
  final VoidCallback onLogout;

  /// Where Plexa stands: the journey page flies the mascot into this box.
  final Widget? lead;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        LandingSize.gutter,
        MediaQuery.paddingOf(context).top + 12,
        LandingSize.gutter,
        0,
      ),
      child: Row(
        children: <Widget>[
          if (lead != null) ...<Widget>[lead!, const SizedBox(width: 12)],
          Expanded(child: OnboardingProgress(progress: progress)),
          const SizedBox(width: 12),
          // On a phone the icon alone, named for a screen reader, as the
          // boards draw it.
          LandingIconButton(
            glyph: LandingIcons.menuSignOut,
            label: 'Log out',
            iconSize: 18,
            onPressed: onLogout,
          ),
        ],
      ),
    );
  }
}

/// The step's name and its percent, then the seven parts: the parts behind
/// white, the current one lavender, the rest dim. The words carry it, so the
/// colours are never the only sign — and a screen reader hears one
/// "Onboarding progress" with the name and the percent.
class OnboardingProgress extends StatelessWidget {
  const OnboardingProgress({required this.progress, super.key});

  final OnboardingProgressPart progress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Onboarding progress',
      value: '${progress.label}, ${progress.percent}%',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: <Widget>[
                Text(
                  progress.label,
                  style: LandingType.mono(
                    14,
                    lineHeight: 20,
                    color: LandingColors.ink62,
                  ),
                ),
                Text(
                  '${progress.percent}%',
                  style: LandingType.mono(
                    14,
                    lineHeight: 20,
                    color: LandingColors.ink50,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                for (
                  int part = 1;
                  part <= kOnboardingParts;
                  part++
                ) ...<Widget>[
                  if (part > 1) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: part < progress.part
                            ? LandingColors.white
                            : part == progress.part
                            ? LandingColors.lavender
                            : LandingColors.dockTile,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The bottom band a panel step's control sits in: 16px in on every side,
/// no hairline over it (the phone boards), capped so a tall form scrolls
/// inside it rather than pushing the question off the top.
///
/// The cap is the web's: `min(60vh, 560px)`, and the plan step — the tall
/// one — gets all of the screen but the ~280px its question needs, never
/// under 60%.
class OnboardingBand extends StatelessWidget {
  const OnboardingBand({
    required this.child,
    required this.screenHeight,
    this.tall = false,
    super.key,
  });

  final Widget child;

  /// The height the chat has, so the cap shrinks with the keyboard.
  final double screenHeight;

  /// The plan step.
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final double h = screenHeight;
    final double cap = tall
        ? math.max(math.min(h - 280, 920), 0.6 * h)
        : math.min(0.6 * h, 560);
    return ColoredBox(
      color: LandingColors.black,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          LandingSize.gutter,
          LandingSize.gutter,
          LandingSize.gutter,
          LandingSize.gutter + MediaQuery.paddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          // At least 72: no jitter when a row wraps.
          constraints: BoxConstraints(minHeight: 72, maxHeight: cap),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }
}

/// The centred "Plexa is typing…" / "Setting things up…" line, said as it
/// changes: the lavender ring and the mono words.
///
/// On a panel step this replaces the control while Plexa is speaking, which
/// holds the band's height and stops anyone typing into a half-asked
/// question.
class DockHint extends StatelessWidget {
  const DockHint({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: text,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const OnboardingRing(),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: LandingType.mono(
                    14,
                    lineHeight: 20,
                    color: LandingColors.ink62,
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

/// The boards' working ring: 16px, a 2px lavender ring open at the top,
/// turning. Still under reduced motion; [spinning] false draws the quiet
/// white ring of a row that has not started.
class OnboardingRing extends StatefulWidget {
  const OnboardingRing({this.size = 16, this.spinning = true, super.key});

  final double size;
  final bool spinning;

  @override
  State<OnboardingRing> createState() => _OnboardingRingState();
}

class _OnboardingRingState extends State<OnboardingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(OnboardingRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.spinning && !still) {
      if (!_turn.isAnimating) _turn.repeat();
    } else {
      _turn.stop();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget ring = SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(painter: _RingPainter(open: widget.spinning)),
    );
    if (!widget.spinning) return ring;
    return RotationTransition(turns: _turn, child: ring);
  }
}

/// The ring itself. Open: lavender with its top quarter clear (the web's
/// `border-t-transparent`); closed: the quiet white/50 ring.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.open});

  final bool open;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = open ? LandingColors.lavender : LandingColors.ink50;
    final Rect r = (Offset.zero & size).deflate(1);
    if (open) {
      // From the top-right corner round to the top-left: three quarters.
      canvas.drawArc(r, -math.pi / 4, 1.5 * math.pi, false, paint);
    } else {
      canvas.drawOval(r, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.open != open;
}

/// A night panel at the phone boards' insets (20 / 18 / 30 unless a board
/// says otherwise), its rows [gap] apart.
class OnboardingPanel extends StatelessWidget {
  const OnboardingPanel({
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(18, 20, 18, 30),
    this.gap = 14,
    super.key,
  });

  final List<Widget> children;
  final EdgeInsets padding;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// The step's one white pill under its panel: full width, 54px, 24px in
/// (the web's `min-h-[54px] w-full px-6`), the board's icon before the words.
class OnboardingWidePill extends StatelessWidget {
  const OnboardingWidePill({
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final LandingGlyph? icon;
  final bool busy;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: PrimaryButton(
        label: label,
        onPressed: onPressed,
        icon: icon,
        busy: busy,
        expand: true,
        semanticLabel: semanticLabel,
      ),
    );
  }
}

/// A row of the boards' panels: the 36px tile with its icon, then the title
/// and why under it.
class OnboardingNoteRow extends StatelessWidget {
  const OnboardingNoteRow({
    required this.glyph,
    required this.title,
    required this.why,
    this.tileBorder = true,
    super.key,
  });

  final LandingGlyph glyph;
  final String title;
  final String why;

  /// The glass tile with its line (the LinkedIn and profile boards).
  final bool tileBorder;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LandingColors.glass,
              borderRadius: BorderRadius.circular(12),
              border: tileBorder
                  ? Border.all(color: LandingColors.glassLine)
                  : null,
            ),
            child: LandingIcon(glyph, size: 18, color: LandingColors.lavender),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: LandingType.body(
                    15,
                    weight: FontWeight.w700,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  why,
                  style: LandingType.body(
                    14,
                    height: 1.5,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The mono heading over a panel's rows ("LinkedIn will ask you to allow").
class OnboardingPanelLabel extends StatelessWidget {
  const OnboardingPanelLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: LandingType.mono(14, lineHeight: 20, color: LandingColors.ink62),
    ),
  );
}

/// A note under a hairline at the foot of a panel.
class OnboardingPanelFoot extends StatelessWidget {
  const OnboardingPanelFoot({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: LandingColors.hairline)),
      ),
      child: child,
    );
  }
}
