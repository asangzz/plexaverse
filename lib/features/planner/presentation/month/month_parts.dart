import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// The month cards' own pieces (LandingPlanner, the web's
/// `components/planner/month/MonthCards.tsx` and `icons.tsx`): the board's
/// glyphs the kit does not carry, its three card buttons, the prev / next
/// pair, the heading and the dashed note.

/// The board's icons the kit does not carry, drawn from its own paths.
abstract final class MonthGlyphs {
  static const LandingGlyph chevronLeft = LandingGlyph(
    '<path d="M14.5 6l-6 6 6 6"/>',
  );
  static const LandingGlyph chevronRight = LandingGlyph(
    '<path d="M9.5 6l6 6-6 6"/>',
  );
  static const LandingGlyph pencil = LandingGlyph(
    '<path d="M4.5 19.5h4l10-10-4-4-10 10z"/><path d="M13 7l4 4"/>',
  );
  static const LandingGlyph check = LandingGlyph(
    '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    stroke: 2.4,
  );
  static const LandingGlyph book = LandingGlyph(
    '<path d="M4 5.5h5.5A2.5 2.5 0 0 1 12 8v11a2 2 0 0 0-2-2H4z"/>'
    '<path d="M20 5.5h-5.5A2.5 2.5 0 0 0 12 8v11a2 2 0 0 1 2-2h6z"/>',
  );
  static const LandingGlyph copy = LandingGlyph(
    '<rect x="8.5" y="8.5" width="11" height="11" rx="2"/>'
    '<path d="M15.5 8.5V6a1.5 1.5 0 0 0-1.5-1.5H6A1.5 1.5 0 0 0 4.5 6v8'
    'A1.5 1.5 0 0 0 6 15.5h2.5"/>',
  );
  static const LandingGlyph rewrite = LandingGlyph(
    '<path d="M19.5 12a7.5 7.5 0 1 1-2.2-5.3"/><path d="M19.5 4.5v4h-4"/>',
  );
  static const LandingGlyph imageWait = LandingGlyph(
    '<rect x="3.5" y="4.5" width="17" height="15" rx="2.5"/>'
    '<circle cx="9" cy="10" r="1.8"/><path d="M20.5 16l-5-5-8.5 8.5"/>',
    stroke: 1.8,
  );
  static const LandingGlyph spark = LandingGlyph(
    '<path d="M12 3.5l1.9 5.6 5.6 1.9-5.6 1.9L12 18.5l-1.9-5.6L4.5 11'
    'l5.6-1.9z"/>',
  );
  static const LandingGlyph calendar = LandingGlyph(
    '<rect x="3.5" y="5" width="17" height="15.5" rx="2.5"/>'
    '<path d="M3.5 10h17M8 3v4M16 3v4"/>',
    stroke: 1.8,
  );
  static const LandingGlyph link = LandingGlyph(
    '<path d="M10 13a5 5 0 0 0 7.5.5l3-3a5 5 0 0 0-7-7l-1.7 1.7"/>'
    '<path d="M14 11a5 5 0 0 0-7.5-.5l-3 3a5 5 0 0 0 7 7l1.7-1.7"/>',
  );
  static const LandingGlyph info = LandingGlyph(
    '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5v5.5"/>'
    '<path d="M12 16.5h.01"/>',
  );
  static const LandingGlyph refresh = LandingGlyph(
    '<path d="M19.5 12a7.5 7.5 0 1 1-2.2-5.3"/><path d="M19.5 4.5v4h-4"/>',
  );
}

/// The board's one-line card button: `GHOST` (glass, ghost line), `GHOST_OFF`
/// (a hairline, no fill — a button that waits), or `QUIET` (no edge).
enum CardButtonLook { ghost, ghostOff, quiet }

class CardButton extends StatelessWidget {
  const CardButton({
    required this.label,
    required this.onPressed,
    this.look = CardButtonLook.ghost,
    this.glyph,
    this.glyphSize = 16,
    this.glyphColor,
    this.textColor,
    this.semanticLabel,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final CardButtonLook look;
  final LandingGlyph? glyph;
  final double glyphSize;
  final Color? glyphColor;
  final Color? textColor;

  /// The button's accessible name when its words are not enough.
  final String? semanticLabel;

  /// `aria-busy`: the action runs; the button takes no second tap.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bool off = look == CardButtonLook.ghostOff;
    final bool quiet = look == CardButtonLook.quiet;
    final bool live = onPressed != null && !busy && !off;
    final Color ink =
        textColor ??
        (off
            ? LandingColors.ink50
            : quiet
            ? LandingColors.ink88
            : LandingColors.white);
    return LandingPressable(
      onTap: live ? onPressed : null,
      enabled: live,
      semanticLabel: semanticLabel,
      builder: (BuildContext context, bool pressed) {
        final Widget row = Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (glyph != null) ...<Widget>[
              LandingIcon(glyph!, size: glyphSize, color: glyphColor ?? ink),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: LandingType.body(
                15,
                weight: quiet ? FontWeight.w600 : FontWeight.w700,
                color: quiet && pressed ? LandingColors.white : ink,
              ),
            ),
          ],
        );
        final Widget face = Container(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: quiet
              ? const EdgeInsets.only(left: 2, right: 6)
              : const EdgeInsets.symmetric(horizontal: 15),
          alignment: Alignment.center,
          decoration: quiet
              ? null
              : BoxDecoration(
                  color: off
                      ? Colors.transparent
                      : pressed
                      ? LandingColors.ghostHover
                      : LandingColors.glass,
                  border: Border.all(
                    color: off
                        ? LandingColors.hairline
                        : LandingColors.ghostLine,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
          child: row,
        );
        return semanticLabel == null ? face : ExcludeSemantics(child: face);
      },
    );
  }
}

/// The newsletter card's ink pill (`INK_PILL`): lavender ink on lavender.
class InkPill extends StatelessWidget {
  const InkPill({
    required this.label,
    required this.onPressed,
    this.glyph,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final LandingGlyph? glyph;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bool live = onPressed != null;
    return Opacity(
      opacity: live ? 1 : 0.5,
      child: LandingPressable(
        onTap: onPressed,
        enabled: live,
        semanticLabel: semanticLabel,
        builder: (BuildContext context, bool pressed) => Container(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: pressed ? const Color(0x0F0B0830) : Colors.transparent,
            border: Border.all(color: LandingColors.lavenderInk),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (glyph != null) ...<Widget>[
                LandingIcon(glyph!, size: 16, color: LandingColors.lavenderInk),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: LandingType.body(
                  15,
                  weight: FontWeight.w700,
                  color: LandingColors.lavenderInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card's previous / next pair: two 44px circles.
class CardNavButtons extends StatelessWidget {
  const CardNavButtons({
    required this.prevLabel,
    required this.nextLabel,
    required this.onStep,
    this.onLavender = false,
    super.key,
  });

  /// "Thu 3 Dec" — the card before, or null on the first.
  final String? prevLabel;
  final String? nextLabel;
  final ValueChanged<int> onStep;
  final bool onLavender;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      _one(
        glyph: MonthGlyphs.chevronLeft,
        to: prevLabel,
        label: prevLabel == null ? 'Previous' : 'Previous: $prevLabel',
        dir: -1,
      ),
      const SizedBox(width: 6),
      _one(
        glyph: MonthGlyphs.chevronRight,
        to: nextLabel,
        label: nextLabel == null ? 'Next' : 'Next: $nextLabel',
        dir: 1,
      ),
    ],
  );

  Widget _one({
    required LandingGlyph glyph,
    required String? to,
    required String label,
    required int dir,
  }) {
    final bool on = to != null;
    final Color edge = onLavender
        ? (on ? LandingColors.lavenderInk : const Color(0x400B0830))
        : (on ? LandingColors.glassLine : LandingColors.hairline);
    final Color ink = onLavender
        ? (on ? LandingColors.lavenderInk : const Color(0x730B0830))
        : (on ? LandingColors.white : LandingColors.ink50);
    return LandingPressable(
      onTap: on ? () => onStep(dir) : null,
      enabled: on,
      semanticLabel: label,
      builder: (BuildContext context, bool pressed) => Container(
        width: LandingSize.hit,
        height: LandingSize.hit,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: edge),
          color: !on || onLavender
              ? (pressed ? const Color(0x0F0B0830) : Colors.transparent)
              : pressed
              ? LandingColors.ghostHover
              : LandingColors.glass,
        ),
        child: LandingIcon(glyph, size: 20, color: ink),
      ),
    );
  }
}

/// "Week 3 of 5 · 13–19 Dec", the day as the card's title, "9 of 18".
class CardHeading extends StatelessWidget {
  const CardHeading({
    required this.weekLine,
    required this.title,
    required this.ordinal,
    this.onLavender = false,
    this.children = const <Widget>[],
    super.key,
  });

  final String weekLine;
  final String title;

  /// "9 of 18".
  final String ordinal;
  final bool onLavender;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final Color quiet = onLavender
        ? LandingColors.lavenderInk
        : LandingColors.ink50;
    final Color ink = onLavender
        ? LandingColors.lavenderInk
        : LandingColors.white;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            weekLine,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.fade,
            style: LandingType.mono(12, lineHeight: 17, color: quiet),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: LandingType.display(
                      22,
                      em: -0.03,
                      lineHeight: 26,
                      color: ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(ordinal, style: LandingType.mono(12, color: quiet)),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

/// The board's dashed note: a sky icon, a Manrope title, the body.
class DashedNote extends StatelessWidget {
  const DashedNote({
    required this.glyph,
    required this.title,
    required this.body,
    super.key,
  });

  final LandingGlyph glyph;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: DashedBox(
      radius: 22,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                LandingIcon(glyph, size: 22, color: LandingColors.sky),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: LandingType.display(18, em: -0.02, height: 1.2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: LandingType.body(
                14.5,
                height: 1.55,
                color: LandingColors.ink88,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A box with a dashed ghost-line edge (`border: 1px dashed`).
class DashedBox extends StatelessWidget {
  const DashedBox({
    required this.child,
    this.radius = 22,
    this.color = LandingColors.ghostLine,
    super.key,
  });

  final Widget child;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _DashedEdge(radius: radius, color: color),
    child: child,
  );
}

class _DashedEdge extends CustomPainter {
  _DashedEdge({required this.radius, required this.color});

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final Path edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(0.5),
      );
    const double dash = 4;
    const double gap = 4;
    for (final PathMetric m in edge.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedEdge old) =>
      old.radius != radius || old.color != color;
}
