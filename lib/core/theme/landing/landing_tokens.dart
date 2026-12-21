import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// The "Landing style" tokens — the signed-in app drawn to the owner's phone
/// boards (canvas "Plexaverse App Screens", page "Landing style"), the same
/// system the web's signed-in app has used since 30 Nov 2026.
///
/// Ported 1:1 from the design system's `tokens.css` and the web kit
/// (`components/landing/kit/kit.module.css`, `ui.tsx`). If a value changes,
/// change it on both sides.
///
/// The rules the boards keep, repeated because they are easy to break:
/// - A true black ground. Surfaces are white at a low opacity over it.
/// - One white pill per view: the primary action.
/// - Colour only where it means something: the meter's red→green, XP amber,
///   live green, the indigo glow of a card, lavender for "you are here".
class LandingColors {
  const LandingColors._();

  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  /// `--ink-88` … `--ink-50`: white text at falling emphasis.
  static const Color ink88 = Color(0xE0FFFFFF);
  static const Color ink62 = Color(0x9EFFFFFF);
  static const Color ink55 = Color(0x8CFFFFFF);
  static const Color ink50 = Color(0x80FFFFFF);
  static const Color ink45 = Color(0x73FFFFFF);

  /// `--glass`: the fill of a chip, a row, a secondary control.
  static const Color glass = Color(0x0FFFFFFF);

  /// `--glass-line`: the decorative edge of a glass surface.
  static const Color glassLine = Color(0x1AFFFFFF);

  /// `--hairline`: a card's edge, the dock's top rule.
  static const Color hairline = Color(0x14FFFFFF);

  /// `--ghost-line`: a ghost pill's edge.
  static const Color ghostLine = Color(0x29FFFFFF);

  /// `--ghost-hover`: a ghost pill pressed.
  static const Color ghostHover = Color(0x1FFFFFFF);

  /// `--dock-tile`: an idle dock tile.
  static const Color dockTile = Color(0x17FFFFFF);

  /// `--tick-off`: an unlit meter tick.
  static const Color tickOff = Color(0x52FFFFFF);

  /// A field's edge — white/40, the ≥ 3:1 boundary a user has to find
  /// (WCAG 1.4.11). Never the glass line, which is for decoration.
  static const Color fieldLine = Color(0x66FFFFFF);

  /// A field's edge when focused (white/70).
  static const Color fieldFocus = Color(0xB3FFFFFF);

  /// The boards' text field at rest (LandingSignIn, LandingAuthStates and
  /// every board with an `<input>`): the glass line on glass. The kit's
  /// [LandingField] draws it; a field focused or in error takes a stronger
  /// edge so it is still found.
  static const Color fieldEdge = glassLine;

  /// A focused board field: white/40 (the web's `focus-within:border-white/40`
  /// on the boards' 52px fields).
  static const Color fieldEdgeFocus = fieldLine;

  /// The skeleton block (white/7).
  static const Color skeleton = Color(0x12FFFFFF);

  static const Color inkCardTop = Color(0xFF0B0B10);
  static const Color inkCardBottom = Color(0xFF050507);

  // ── Signal ────────────────────────────────────────────────────────────────

  /// Done, live, on.
  static const Color live = Color(0xFF00DC82);

  /// XP, a new notification's dot.
  static const Color xp = Color(0xFFFFD166);

  /// The boards' amber — the same `--xp` gold, used where something needs
  /// attention but is not an error (a limit nearly used, a link waiting for
  /// review, "past the fold"). [amberTint] / [amberLine] are the boards'
  /// `rgba(255,209,102,0.1)` fill and `0.4` edge around such a note.
  static const Color amber = xp;
  static const Color amberTint = Color(0x1AFFD166);
  static const Color amberLine = Color(0x66FFD166);

  /// The boards' red / green notes: `rgba(255,90,95,0.12)` fill, `0.5` edge;
  /// `rgba(0,220,130,0.1)` fill, `0.4` edge.
  static const Color redTint = Color(0x1FFF5A5F);
  static const Color redLine = Color(0x80FF5A5F);
  static const Color liveTint = Color(0x1A00DC82);
  static const Color liveLine = Color(0x6600DC82);

  static const Color violet = Color(0xFF6D4AFF);
  static const Color indigo = Color(0xFF3B2BD9);
  static const Color periwinkle = Color(0xFF8F86FF);

  /// "You are here": the current level's label, a lit step.
  static const Color lavender = Color(0xFFB8B0FF);
  static const Color magenta = Color(0xFFC84BFF);
  static const Color sky = Color(0xFF4FC3FF);
  static const Color blue = Color(0xFF3AA0FF);
  static const Color red = Color(0xFFFF5A5F);

  /// An error said in words (the field error line, a refusal).
  static const Color error = Color(0xFFFF8A8E);

  // ── The lavender tab ─────────────────────────────────────────────────────

  static const Color lavenderTabTop = Color(0xF2BEB8FF);
  static const Color lavenderTabBottom = Color(0xF28C80F8);

  /// The text on a lavender surface and on the white primary pill.
  static const Color lavenderInk = Color(0xFF0B0830);

  // ── Night glow (the phone card's lower edge) ─────────────────────────────

  static const Color nightGlow1 = Color(0xFFA59DF8);
  static const Color nightGlow2 = Color(0xFF6C61EE);
  static const Color nightGlow3 = Color(0xFF3A2FD0);
  static const Color nightGlow4 = Color(0xFF140F5A);

  static const Color cornerGlow1 = Color(0xFF5A4FE6);
  static const Color cornerGlow2 = Color(0xFF2B22A6);
  static const Color cornerGlow3 = Color(0xFF120D4A);

  static const Color blueGlowTop = Color(0xFF0B1A33);
  static const Color blueGlowBottom = Color(0xFF070D1A);
  static const Color blueGlowLine = Color(0x3878C8FF);

  // ── The conic accent (the dock's Write disc, an initials avatar) ─────────

  static const Color conic1 = Color(0xFFFF7A59);
  static const Color conic2 = Color(0xFFFF4FB5);
  static const Color conic3 = Color(0xFF8B5CF6);
  static const Color conic4 = Color(0xFF60A5FA);
}

/// Sizes the boards repeat.
class LandingSize {
  const LandingSize._();

  /// The phone gutter.
  static const double gutter = 16;

  /// A panel's corner on a phone (40 from 640px up on the web).
  static const double panelRadius = 32;

  /// A field's corner.
  static const double fieldRadius = 20;

  /// A field's height — the boards' 52px `<input>` (it was 54, the web
  /// kit's `TextField`, until the kit audit of 21 Dec 2026).
  static const double fieldHeight = 52;

  /// The smallest hit area of any control.
  static const double hit = 44;

  /// The page's main call to action.
  static const double hitLarge = 52;

  /// The pinned bar's call to action on most boards (LandingSignIn
  /// "Continue", LandingAuthStates): 54px.
  static const double hitBar = 54;

  /// The dock tile.
  static const double dockTile = 44;

  /// A meter tick's width.
  static const double tickWidth = 3;
}

/// The surfaces. Backgrounds are gradients, never blurred layers — a blur on a
/// large layer re-rasterises every scroll frame.
class LandingSurfaces {
  const LandingSurfaces._();

  static const Border hairlineBorder = Border.fromBorderSide(
    BorderSide(color: LandingColors.hairline),
  );

  static const Border glassBorder = Border.fromBorderSide(
    BorderSide(color: LandingColors.glassLine),
  );

  /// The phone card: black, the lower edge lit indigo → periwinkle.
  /// CSS: radial-gradient(130% 62% at 50% 118%, …) over #000.
  static const RadialGradient night = RadialGradient(
    center: Alignment(0, 1.36),
    radius: 1.0,
    colors: <Color>[
      LandingColors.nightGlow1,
      LandingColors.nightGlow2,
      LandingColors.nightGlow3,
      LandingColors.nightGlow4,
      Color(0x00000000),
    ],
    stops: <double>[0, 0.22, 0.42, 0.62, 0.82],
  );

  /// The same light from the bottom-left corner.
  static const RadialGradient nightCorner = RadialGradient(
    center: Alignment(-1, 1.2),
    radius: 1.1,
    colors: <Color>[
      LandingColors.cornerGlow1,
      LandingColors.cornerGlow2,
      LandingColors.cornerGlow3,
      Color(0x00000000),
    ],
    stops: <double>[0, 0.30, 0.55, 0.78],
  );

  /// A plain black card.
  static const LinearGradient ink = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[LandingColors.inkCardTop, LandingColors.inkCardBottom],
  );

  /// Frosted lavender — the selected tab, a pressed chip, the 100% price.
  static const LinearGradient lavender = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[
      LandingColors.lavenderTabTop,
      LandingColors.lavenderTabBottom,
    ],
  );

  /// The blue-glow card's light (painted over [blueGlowBase]).
  static const RadialGradient blueGlowLight = RadialGradient(
    center: Alignment(0, -1.16),
    radius: 0.9,
    colors: <Color>[Color(0x8C4FC3FF), Color(0x2E2078DC), Color(0x00000000)],
    stops: <double>[0, 0.45, 0.75],
  );

  static const LinearGradient blueGlowBase = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[LandingColors.blueGlowTop, LandingColors.blueGlowBottom],
  );

  /// The one accent mark: the dock's Write disc, an initials avatar.
  /// CSS: conic-gradient(from 200deg, #ff7a59, #ff4fb5, #8b5cf6, #60a5fa, #ff7a59).
  static const SweepGradient conic = SweepGradient(
    // CSS conic angles start at 12 o'clock; Flutter's sweep at 3 o'clock.
    // 200deg from 12 o'clock is 110deg from 3 o'clock.
    transform: GradientRotation(110 * math.pi / 180),
    colors: <Color>[
      LandingColors.conic1,
      LandingColors.conic2,
      LandingColors.conic3,
      LandingColors.conic4,
      LandingColors.conic1,
    ],
  );

  /// The white pill's lift when pressed.
  static const List<BoxShadow> primaryGlow = <BoxShadow>[
    BoxShadow(
      color: Color(0xBFB8B0FF),
      offset: Offset(0, 18),
      blurRadius: 50,
      spreadRadius: -16,
    ),
  ];

  /// The current level node's glow.
  static const List<BoxShadow> lavenderGlow = <BoxShadow>[
    BoxShadow(
      color: Color(0xE6B8B0FF),
      offset: Offset(0, 10),
      blurRadius: 26,
      spreadRadius: -10,
    ),
  ];

  static const List<BoxShadow> blueGlowShadow = <BoxShadow>[
    BoxShadow(color: Color(0x66000000), spreadRadius: 1),
    BoxShadow(
      color: Color(0x8C3AA0FF),
      offset: Offset(0, 40),
      blurRadius: 120,
      spreadRadius: -40,
    ),
  ];

  /// The violet / magenta / indigo field behind a section (never a blur).
  static const List<RadialGradient> aurora = <RadialGradient>[
    RadialGradient(
      center: Alignment(-0.64, -0.4),
      radius: 0.6,
      colors: <Color>[Color(0x576D4AFF), Color(0x006D4AFF)],
      stops: <double>[0, 0.7],
    ),
    RadialGradient(
      center: Alignment(0.56, -0.64),
      radius: 0.5,
      colors: <Color>[Color(0x42C84BFF), Color(0x00C84BFF)],
      stops: <double>[0, 0.7],
    ),
    RadialGradient(
      center: Alignment(0.2, 0.84),
      radius: 0.65,
      colors: <Color>[Color(0x523B2BD9), Color(0x003B2BD9)],
      stops: <double>[0, 0.72],
    ),
  ];
}

/// Red → orange → yellow → green across the meter's width — the web kit's
/// `tickColor`, stop for stop.
Color landingTickColor(int i, int count) {
  final double t = count <= 1 ? 1 : i / (count - 1);
  const List<(double, List<int>)> stops = <(double, List<int>)>[
    (0, <int>[255, 90, 95]),
    (0.3, <int>[255, 159, 67]),
    (0.55, <int>[255, 209, 102]),
    (0.78, <int>[134, 214, 130]),
    (1, <int>[34, 197, 94]),
  ];
  (double, List<int>) a = stops.first;
  (double, List<int>) b = stops.last;
  for (int k = 0; k < stops.length - 1; k++) {
    if (t >= stops[k].$1 && t <= stops[k + 1].$1) {
      a = stops[k];
      b = stops[k + 1];
      break;
    }
  }
  final double f = b.$1 == a.$1 ? 0 : (t - a.$1) / (b.$1 - a.$1);
  int ch(int j) => (a.$2[j] + (b.$2[j] - a.$2[j]) * f).round();
  return Color.fromARGB(255, ch(0), ch(1), ch(2));
}
