import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// Small pieces the composer's panels share, drawn as the Landing boards
/// draw them. Kept in the feature: the kit has no text link and no mono
/// label at the boards' ink-62.

/// The boards' mono label ("Your notes", "Goes out", "Image").
class ComposeMonoLabel extends StatelessWidget {
  const ComposeMonoLabel(
    this.text, {
    this.size = 14,
    this.color = LandingColors.ink62,
    super.key,
  });

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: LandingType.mono(size, height: 1.45, color: color));
}

/// The web's `TEXT_LINK`: 15px / 600, ink-88, a faint underline, 44px tall.
class ComposeTextLink extends StatelessWidget {
  const ComposeTextLink({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onPressed,
      enabled: onPressed != null,
      semanticLabel: label,
      builder: (BuildContext context, bool pressed) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        child: Align(
          widthFactor: 1,
          child: Opacity(
            opacity: onPressed == null ? 0.5 : 1,
            child: Text(
              label,
              style:
                  LandingType.body(
                    15,
                    weight: FontWeight.w600,
                    color: pressed ? LandingColors.white : LandingColors.ink88,
                  ).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: LandingColors.ghostLine,
                    decorationThickness: 1.5,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A dot in the boards' status colours (lavender, xp, live).
class ComposeDot extends StatelessWidget {
  const ComposeDot(this.color, {super.key});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A small round spinner in the ink of the text beside it.
class ComposeSpinner extends StatelessWidget {
  const ComposeSpinner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 16,
    height: 16,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      color: LandingColors.ink62,
    ),
  );
}

/// The boards' glass row: radius 24, a glass line, 14×16 inside.
class ComposeGlassRow extends StatelessWidget {
  const ComposeGlassRow({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: LandingColors.glass,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: LandingColors.glassLine),
    ),
    child: Padding(padding: padding, child: child),
  );
}
