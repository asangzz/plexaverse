import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

// The Profile boards' own small parts that the Landing kit does not draw:
// the red-ring alert, the underlined quiet action and the plan card's pills.
// Each is the board's measure; everything else on these screens is the kit.

/// The Profile page's sheets (Stop autopay, the LinkedIn PDF, Take your page
/// offline) — the web's kit `Dialog` (components/landing/kit/dialog.tsx, as
/// PlanCard.tsx, EditProfileDialog.tsx and PublicPageCard.tsx use it): the
/// [LandingSheet] header (the 22px title, the line under it, the 44px close
/// X), then [children] 14px apart.
///
/// Shown with [LandingSheet.show]; the X, the barrier, a drag and the system
/// back close it. [showClose] false hides the X while something must not be
/// interrupted (the web's `dismissible={false}`).
class ProfileSheet extends StatelessWidget {
  const ProfileSheet({
    required this.title,
    required this.children,
    this.description,
    this.showClose = true,
    super.key,
  });

  final String title;
  final String? description;
  final List<Widget> children;
  final bool showClose;

  @override
  Widget build(BuildContext context) => LandingSheet(
    title: title,
    description: description,
    showClose: showClose,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < children.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 14),
          children[i],
        ],
      ],
    ),
  );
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
