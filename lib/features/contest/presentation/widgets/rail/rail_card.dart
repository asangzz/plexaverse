import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';

/// One card of the levels page's aside, as the Landing-style boards draw
/// them (the web's `path/RailCard.tsx`): a glass panel, 32px corners, 22px
/// in, its title in the kit's small mono over the body, with an optional
/// aside at the title's right ("View all", "Top 10 finalists").
class RailCard extends StatelessWidget {
  const RailCard({required this.child, this.title, this.aside, super.key});

  final Widget child;
  final String? title;

  /// A short line at the title's right; [RailAside] for the usual one.
  final Widget? aside;

  @override
  Widget build(BuildContext context) {
    final String? heading = title;
    return SizedBox(
      width: double.infinity,
      child: LandingPanel(
        tone: PanelTone.glass,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (heading != null) ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(heading, style: railTitle),
                    ),
                  ),
                  if (aside case final Widget side) ...<Widget>[
                    const SizedBox(width: 12),
                    side,
                  ],
                ],
              ),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// A rail card's title: the kit's small mono, quiet.
TextStyle get railTitle =>
    LandingType.mono(14, height: 1.4, color: LandingColors.ink62);

/// A rail card's quiet line.
TextStyle get railMuted =>
    LandingType.body(14, height: 1.6, color: LandingColors.ink62);

/// The aside's words at a card title's right.
TextStyle get railAsideStyle => LandingType.mono(
  13,
  weight: FontWeight.w500,
  color: LandingColors.ink62,
).copyWith(fontFeatures: const <FontFeature>[FontFeature.tabularFigures()]);

/// The usual aside: a short line, or a link with a full 44px target.
class RailAside extends StatelessWidget {
  const RailAside(this.text, {this.onTap, super.key});

  final String text;

  /// Makes it a link ("View all").
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? tap = onTap;
    if (tap == null) return Text(text, style: railAsideStyle);
    return Semantics(
      link: true,
      label: text,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: tap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                text,
                style: railAsideStyle.copyWith(
                  color: LandingColors.white,
                  decoration: TextDecoration.underline,
                  decorationColor: const Color(0x66FFFFFF),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
