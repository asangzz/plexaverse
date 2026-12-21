import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../theme/landing/landing_tokens.dart';
import '../../theme/landing/landing_type.dart';
import 'landing_icon.dart';

/// The boards' card tones (web: `Panel` in components/landing/kit/ui.tsx).
enum PanelTone { night, nightCorner, ink, blueGlow, glass, lavender, plain }

/// A rounded card in one of the boards' tones. 32px corners on a phone.
///
/// `plain` is the boards' most common phone row — `#0f0f0f`-ish glass on
/// black with the glass line — drawn as [PanelTone.glass]; use [radius] for
/// the boards' 20px / 24px rows.
class LandingPanel extends StatelessWidget {
  const LandingPanel({
    required this.child,
    this.tone = PanelTone.night,
    this.radius = LandingSize.panelRadius,
    this.padding,
    this.border = true,
    super.key,
  });

  final Widget child;
  final PanelTone tone;
  final double radius;
  final EdgeInsetsGeometry? padding;

  /// Draw the tone's edge (hairline, glass line or blue line).
  final bool border;

  @override
  Widget build(BuildContext context) {
    final BorderRadius r = BorderRadius.circular(radius);
    final BoxBorder? edge = !border
        ? null
        : switch (tone) {
            PanelTone.lavender => null,
            PanelTone.glass ||
            PanelTone.plain => Border.all(color: LandingColors.glassLine),
            PanelTone.blueGlow => Border.all(color: LandingColors.blueGlowLine),
            _ => Border.all(color: LandingColors.hairline),
          };

    Widget body = Padding(padding: padding ?? EdgeInsets.zero, child: child);

    final Decoration deco = switch (tone) {
      PanelTone.night => BoxDecoration(
        color: LandingColors.black,
        gradient: LandingSurfaces.night,
        borderRadius: r,
        border: edge,
      ),
      PanelTone.nightCorner => BoxDecoration(
        color: LandingColors.black,
        gradient: LandingSurfaces.nightCorner,
        borderRadius: r,
        border: edge,
      ),
      PanelTone.ink => BoxDecoration(
        gradient: LandingSurfaces.ink,
        borderRadius: r,
        border: edge,
      ),
      PanelTone.lavender => BoxDecoration(
        gradient: LandingSurfaces.lavender,
        borderRadius: r,
      ),
      PanelTone.glass || PanelTone.plain => BoxDecoration(
        color: LandingColors.glass,
        borderRadius: r,
        border: edge,
      ),
      PanelTone.blueGlow => BoxDecoration(
        gradient: LandingSurfaces.blueGlowBase,
        borderRadius: r,
        border: edge,
        boxShadow: LandingSurfaces.blueGlowShadow,
      ),
    };

    if (tone == PanelTone.blueGlow) {
      body = Stack(
        children: <Widget>[
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LandingSurfaces.blueGlowLight,
              ),
            ),
          ),
          body,
        ],
      );
    }

    if (tone == PanelTone.lavender) {
      body = DefaultTextStyle.merge(
        style: const TextStyle(color: LandingColors.lavenderInk),
        child: body,
      );
    }

    return DecoratedBox(
      decoration: deco,
      child: ClipRRect(borderRadius: r, child: body),
    );
  }
}

/// A mono card title with an optional quiet subtitle.
class LandingCardTitle extends StatelessWidget {
  const LandingCardTitle({required this.title, this.subtitle, super.key});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Semantics(header: true, child: Text(title, style: LandingType.cardTitle)),
      if (subtitle != null) ...<Widget>[
        const SizedBox(height: 6),
        Text(
          subtitle!,
          style: LandingType.body(15, color: LandingColors.ink50),
        ),
      ],
    ],
  );
}

/// A section label: mono, sentence case, white/50 — never uppercase-tracked.
///
/// The boards' mono lines, most used first: [LandingLabel.small] (12 / 16,
/// white/50 — a level's "Level 3", a card's eyebrow), [LandingLabel.meta]
/// (13 / 18, white/62 — "Day 17 of 1000", a row's detail), and the plain
/// constructor (14, white/50 — a section's name).
class LandingLabel extends StatelessWidget {
  const LandingLabel(
    this.text, {
    this.size = 14,
    this.color,
    this.lineHeight,
    this.weight = FontWeight.w400,
    this.header = false,
    super.key,
  });

  /// Mono 12 / 16, white/50.
  const LandingLabel.small(
    this.text, {
    this.color = LandingColors.ink50,
    this.header = false,
    super.key,
  }) : size = 12,
       lineHeight = 16,
       weight = FontWeight.w400;

  /// Mono 13 / 18, white/62.
  const LandingLabel.meta(
    this.text, {
    this.color = LandingColors.ink62,
    this.header = false,
    super.key,
  }) : size = 13,
       lineHeight = 18,
       weight = FontWeight.w400;

  final String text;
  final double size;
  final Color? color;

  /// The board's line height in px (null: the font's own).
  final double? lineHeight;
  final FontWeight weight;

  /// Read as a heading (a section's name).
  final bool header;

  @override
  Widget build(BuildContext context) {
    final Widget t = Text(
      text,
      style: LandingType.mono(
        size,
        weight: weight,
        lineHeight: lineHeight,
        color: color ?? LandingColors.ink50,
      ),
    );
    return header ? Semantics(header: true, child: t) : t;
  }
}

/// The boards' note (LandingAuthStates "Cannot reach Plexaverse.",
/// LandingAuthSignInError, LandingAuthReset): a glass box, 20px corners,
/// 14px / 16px in, a 20px line icon at the left, a bold 15px line and a
/// quieter 14px one under it. A live region: it is read out when it
/// appears.
class LandingNote extends StatelessWidget {
  const LandingNote({
    required this.title,
    this.body,
    this.glyph,
    this.glyphColor = LandingColors.ink88,
    this.tone = LandingNoteTone.glass,
    this.child,
    this.announce = true,
    super.key,
  });

  final String title;
  final String? body;
  final LandingGlyph? glyph;

  /// Read out when it appears (the boards' `role="alert"` / `status` notes).
  /// False for a note that is simply part of the page, so a screen reader is
  /// not interrupted each time the page is drawn.
  final bool announce;

  /// The icon's colour: white/88 for news, [LandingColors.red] for an error,
  /// [LandingColors.amber] for a warning.
  final Color glyphColor;
  final LandingNoteTone tone;

  /// Anything under the words (a button row).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color line) = switch (tone) {
      LandingNoteTone.glass => (LandingColors.glass, LandingColors.glassLine),
      LandingNoteTone.amber => (
        LandingColors.amberTint,
        LandingColors.amberLine,
      ),
      LandingNoteTone.red => (LandingColors.redTint, LandingColors.redLine),
      LandingNoteTone.live => (LandingColors.liveTint, LandingColors.liveLine),
    };
    return Semantics(
      liveRegion: announce,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (glyph != null) ...<Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: LandingIcon(glyph!, color: glyphColor),
              ),
              const SizedBox(width: 12),
            ],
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
                  if (body != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      body!,
                      style: LandingType.body(
                        14,
                        height: 1.5,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                  if (child != null) ...<Widget>[
                    const SizedBox(height: 12),
                    child!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A [LandingNote]'s fill and edge.
enum LandingNoteTone { glass, amber, red, live }

/// The boards' dashed box (an empty slot, "Add a photo", a step still to
/// come): `1px dashed var(--ghost-line)` by default, rounded [radius].
class LandingDashedBox extends StatelessWidget {
  const LandingDashedBox({
    required this.child,
    this.radius = 20,
    this.color = LandingColors.ghostLine,
    this.strokeWidth = 1,
    this.dash = 4,
    this.gap = 4,
    this.padding,
    this.fill,
    super.key,
  });

  final Widget child;
  final double radius;
  final Color color;
  final double strokeWidth;
  final double dash;
  final double gap;
  final EdgeInsetsGeometry? padding;
  final Color? fill;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedRRectPainter(
      radius: radius,
      color: color,
      strokeWidth: strokeWidth,
      dash: dash,
      gap: gap,
      fill: fill,
    ),
    child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
  );
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.radius,
    required this.color,
    required this.strokeWidth,
    required this.dash,
    required this.gap,
    this.fill,
  });

  final double radius;
  final Color color;
  final double strokeWidth;
  final double dash;
  final double gap;
  final Color? fill;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect r = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    if (fill != null) canvas.drawRRect(r, Paint()..color = fill!);
    final Paint p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final Path path = Path()..addRRect(r);
    for (final ui.PathMetric m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + dash), p);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) =>
      old.radius != radius ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.dash != dash ||
      old.gap != gap ||
      old.fill != fill;
}

/// A static glass chip with an optional status dot.
class LandingChip extends StatelessWidget {
  const LandingChip({required this.label, this.dot, super.key});

  final String label;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final Text text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: LandingType.body(
        13,
        weight: FontWeight.w600,
        color: LandingColors.ink88,
      ),
    );
    Widget chip(bool bounded) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (dot != null) ...<Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
          ],
          // In a narrow column a long label is cut with an ellipsis rather
          // than overflowing; in a row with room (or no limit) it is whole.
          if (bounded) Flexible(child: text) else text,
        ],
      ),
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) =>
          chip(c.hasBoundedWidth),
    );
  }
}

/// Vertical ticks; the first [percent]% lit in the red→green ramp, the rest
/// short and grey. Decorative: always give the number beside it in text.
class MeterTicks extends StatelessWidget {
  const MeterTicks({
    required this.percent,
    this.count = 48,
    this.height = 56,
    super.key,
  });

  final double percent;
  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    final int lit = ((percent.clamp(0, 100) / 100) * count).round();
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            for (int i = 0; i < count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                width: LandingSize.tickWidth,
                height: i < lit ? height : (height * 0.42).roundToDouble(),
                decoration: BoxDecoration(
                  color: i < lit
                      ? landingTickColor(i, count)
                      : LandingColors.tickOff,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Up to two initials from a name: "Asha Rao" → "AR".
String landingInitials(String? name) {
  final String letters = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((String w) => w.isNotEmpty)
      .map((String w) => w.characters.first)
      .join()
      .toUpperCase();
  final String two = letters.characters.take(2).toString();
  return two.isEmpty ? 'U' : two;
}

/// A real person's round photo — the signed-in user, a top learner. An https
/// URL is drawn as a photo; anything else, or none, is the person's initials
/// on the conic disc. Never a stock face for a real account.
class AvatarFace extends StatelessWidget {
  const AvatarFace({
    required this.size,
    this.url,
    this.name,
    this.ring,
    this.semanticLabel,
    super.key,
  });

  final double size;
  final String? url;
  final String? name;

  /// A coloured ring: 2px black, then 2px of this.
  final Color? ring;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final Widget initials = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LandingSurfaces.conic,
      ),
      child: Text(
        landingInitials(name),
        style: LandingType.display(
          (size * 0.38).roundToDouble().clamp(12, 200),
          color: LandingColors.black,
        ),
      ),
    );
    final String? u = url;
    Widget face = (u != null && u.startsWith('https://'))
        ? ClipOval(
            child: CachedNetworkImage(
              imageUrl: u,
              width: size,
              height: size,
              fit: BoxFit.cover,
              placeholder: (_, _) => initials,
              errorWidget: (_, _, _) => initials,
            ),
          )
        : initials;
    if (ring != null) {
      face = Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            const BoxShadow(color: LandingColors.black, spreadRadius: 2),
            BoxShadow(color: ring!, spreadRadius: 4),
          ],
        ),
        child: face,
      );
    }
    return Semantics(
      image: semanticLabel != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: face,
    );
  }
}

/// A placeholder block for a loading state. Pulses only when motion is
/// welcome. Wrap a set of them in [LandingSkeletonGroup].
class LandingSkeleton extends StatefulWidget {
  const LandingSkeleton({
    this.width,
    this.height = 16,
    this.radius = 20,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<LandingSkeleton> createState() => _LandingSkeletonState();
}

class _LandingSkeletonState extends State<LandingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin: 0.5, end: 1).animate(_c),
    child: Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: LandingColors.skeleton,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
    ),
  );
}

/// One status around a loading layout, named once for screen readers.
class LandingSkeletonGroup extends StatelessWidget {
  const LandingSkeletonGroup({
    required this.label,
    required this.child,
    super.key,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: label,
    child: ExcludeSemantics(child: child),
  );
}

/// One of the generated Plexa scenes (black-backed art). The web blends them
/// with `mix-blend-screen`; on the boards' true-black ground a screen blend
/// IS the image, so it is drawn plainly. Keep it on black — on any other
/// surface its black box shows.
class PlexaArt extends StatelessWidget {
  const PlexaArt(this.asset, {this.width, this.height, super.key});

  /// `assets/images/landing/plexa-meter.webp` or `…/plexa-shoutout.webp`.
  final String asset;
  final double? width;
  final double? height;

  static const String meter = 'assets/images/landing/plexa-meter.webp';
  static const String shoutout = 'assets/images/landing/plexa-shoutout.webp';

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.contain,
    ),
  );
}
