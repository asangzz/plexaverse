import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

// The Profile boards' own small parts that the Landing kit does not draw:
// the board sheet (a grabber and a 26px Manrope title), the red-ring alert,
// the underlined quiet action and the plan card's pills. Each is the board's
// measure; everything else on these screens is the kit.

/// LandingProfileStopAutopay / LandingProfilePdf's sheet: an ink card rising
/// from the foot with 32px top corners, a grabber, a Manrope 26px title, an
/// optional line under it, then [children] 14px apart.
///
/// Shown with [LandingSheet.show]; dismissed by the barrier, a drag, or the
/// system back — the board draws no close button.
class ProfileSheet extends StatelessWidget {
  const ProfileSheet({
    required this.title,
    required this.children,
    this.description,
    super.key,
  });

  final String title;
  final String? description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height - 24),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LandingSurfaces.ink,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(top: BorderSide(color: LandingColors.glassLine)),
          ),
          child: SafeArea(
            top: false,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: title,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                child: DefaultTextStyle(
                  style: LandingType.body(15, color: LandingColors.white),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: LandingColors.tickOff,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: LandingType.display(
                            26,
                            weight: FontWeight.w800,
                            em: -0.04,
                            height: 1.08,
                          ),
                        ),
                      ),
                      if (description != null) ...<Widget>[
                        const SizedBox(height: 14),
                        Text(
                          description!,
                          style: LandingType.body(
                            15,
                            height: 1.6,
                            color: LandingColors.ink62,
                          ),
                        ),
                      ],
                      for (final Widget child in children) ...<Widget>[
                        const SizedBox(height: 14),
                        child,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The boards' alert: a red ring with a mark, a bold line and a quiet one.
/// Read out when it appears.
class ProfileAlert extends StatelessWidget {
  const ProfileAlert({required this.title, required this.detail, super.key});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: LandingIcon(
              LandingIcons.alert,
              size: 20,
              color: LandingColors.error,
            ),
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
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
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
    ),
  );
}

/// A mono section label: "What visitors see", "About you".
class ProfileMonoLabel extends StatelessWidget {
  const ProfileMonoLabel(
    this.text, {
    this.size = 13,
    this.header = false,
    super.key,
  });

  final String text;
  final double size;
  final bool header;

  @override
  Widget build(BuildContext context) => Semantics(
    header: header,
    child: Text(
      text,
      style: LandingType.mono(size, height: 1.45, color: LandingColors.ink62),
    ),
  );
}

/// The boards' underlined quiet action: "Take my page offline", "Dismiss",
/// "Type my role instead". 44px tall.
class UnderlinedAction extends StatelessWidget {
  const UnderlinedAction({
    required this.label,
    required this.onPressed,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    return LandingPressable(
      onTap: enabled ? onPressed : null,
      enabled: enabled,
      builder: (BuildContext context, bool pressed) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style:
                  LandingType.body(
                    15,
                    weight: FontWeight.w600,
                    color: pressed || busy
                        ? LandingColors.white
                        : enabled
                        ? LandingColors.ink88
                        : LandingColors.ink45,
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

/// A pill on the lavender plan card: the ink pill ("Plan & billing") or its
/// outlined twin ("Stop autopay"). 44px, 15px bold.
class InkPill extends StatelessWidget {
  const InkPill({
    required this.label,
    required this.onPressed,
    this.outlined = false,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onPressed,
    builder: (BuildContext context, bool pressed) => Container(
      constraints: const BoxConstraints(minHeight: LandingSize.hit),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: outlined
            ? (pressed ? const Color(0x140B0830) : const Color(0x000B0830))
            : (pressed ? const Color(0xFF1A1650) : LandingColors.lavenderInk),
        borderRadius: BorderRadius.circular(999),
        border: outlined ? Border.all(color: LandingColors.lavenderInk) : null,
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: LandingType.body(
          15,
          weight: FontWeight.w700,
          height: 1.2,
          color: outlined ? LandingColors.lavenderInk : LandingColors.white,
        ),
      ),
    ),
  );
}

/// The dark plan card's pill: glass, a ghost line, 44px, full width.
class GlassPill extends StatelessWidget {
  const GlassPill({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onPressed,
    builder: (BuildContext context, bool pressed) => Container(
      constraints: const BoxConstraints(minHeight: LandingSize.hit),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pressed ? LandingColors.ghostHover : LandingColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: LandingColors.ghostLine),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: LandingType.body(15, weight: FontWeight.w700, height: 1.2),
      ),
    ),
  );
}

/// The settled outcome of a write, said in white under the form.
class SavedLine extends StatelessWidget {
  const SavedLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      style: LandingType.body(15, weight: FontWeight.w600, height: 1.5),
    ),
  );
}

/// The boards' dashed card ("Only you see this", Edit my page's Experience):
/// a 1px dashed ghost line, 20px corners, 16px inside.
class DashedBox extends StatelessWidget {
  const DashedBox({required this.child, this.radius = 20, super.key});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedPainter(radius),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = LandingColors.ghostLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final Path outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(0.5),
      );
    for (final PathMetric metric in outline.computeMetrics()) {
      double at = 0;
      while (at < metric.length) {
        canvas.drawPath(metric.extractPath(at, at + 4), paint);
        at += 7;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) => old.radius != radius;
}
