import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../theme/landing/landing_tokens.dart';
import '../../theme/landing/landing_type.dart';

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
      Text(title, style: LandingType.cardTitle),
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
class LandingLabel extends StatelessWidget {
  const LandingLabel(this.text, {this.size = 14, this.color, super.key});

  final String text;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: LandingType.mono(size, color: color ?? LandingColors.ink50),
  );
}

/// A static glass chip with an optional status dot.
class LandingChip extends StatelessWidget {
  const LandingChip({required this.label, this.dot, super.key});

  final String label;
  final Color? dot;

  @override
  Widget build(BuildContext context) => Container(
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
        Text(
          label,
          style: LandingType.body(
            13,
            weight: FontWeight.w600,
            color: LandingColors.ink88,
          ),
        ),
      ],
    ),
  );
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
