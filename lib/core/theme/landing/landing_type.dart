import 'package:flutter/painting.dart';
import 'package:google_fonts/google_fonts.dart';

import 'landing_tokens.dart';

/// The Landing style's three faces, as the boards set them:
///
/// - **Manrope** (`display`) for headlines and big numbers.
/// - **Urbanist** (`body`) for everything a person reads.
/// - **JetBrains Mono** (`mono`) for card titles and section labels —
///   sentence case, never uppercase-tracked.
///
/// CSS letter-spacing is in `em`; Flutter's is in logical pixels, so every
/// helper takes the board's em value and multiplies it by the size. Line
/// height is the board's px value divided by the size (`lineHeight`), or a
/// unitless ratio (`height`).
class LandingType {
  const LandingType._();

  static double? _h(double size, double? lineHeight, double? height) =>
      lineHeight != null ? lineHeight / size : height;

  /// Manrope at the board's size.
  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w800,
    double em = 0,
    double? lineHeight,
    double? height,
    Color color = LandingColors.white,
  }) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: weight,
    letterSpacing: em * size,
    height: _h(size, lineHeight, height),
    color: color,
  );

  /// Urbanist at the board's size.
  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    double em = 0,
    double? lineHeight,
    double? height,
    Color color = LandingColors.white,
  }) => GoogleFonts.urbanist(
    fontSize: size,
    fontWeight: weight,
    letterSpacing: em * size,
    height: _h(size, lineHeight, height),
    color: color,
  );

  /// JetBrains Mono at the board's size.
  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w400,
    double em = 0,
    double? lineHeight,
    double? height,
    Color color = LandingColors.white,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: size,
    fontWeight: weight,
    letterSpacing: em * size,
    height: _h(size, lineHeight, height),
    color: color,
  );

  // ── Presets the phone boards repeat ──────────────────────────────────────

  /// A page's title (LandingMain "Just 15 minutes every day.").
  static TextStyle get pageTitle =>
      display(35.5, weight: FontWeight.w700, em: -0.03, lineHeight: 37);

  /// The kit's H2 at phone size.
  static TextStyle get h2 =>
      display(32, weight: FontWeight.w800, em: -0.04, height: 1.08);

  /// The kit's H3.
  static TextStyle get h3 =>
      display(20, weight: FontWeight.w800, em: -0.02, height: 1.2);

  /// The kit's LEAD at phone size: 17px, 1.7, white/62.
  static TextStyle get lead =>
      body(17, height: 1.7, color: LandingColors.ink62);

  /// The kit's BODY at phone size: 15px, 1.75, white/62.
  static TextStyle get bodyText =>
      body(15, height: 1.75, color: LandingColors.ink62);

  /// The kit's SMALL: 13px, 1.65, white/55.
  static TextStyle get small =>
      body(13, height: 1.65, color: LandingColors.ink55);

  /// A section label: mono 14px, white/50.
  static TextStyle get monoLabel => mono(14, color: LandingColors.ink50);

  /// A card title: mono 22px / 500 / -0.01em / 1.15.
  static TextStyle get cardTitle =>
      mono(22, weight: FontWeight.w500, em: -0.01, height: 1.15);

  /// The header's wordmark: Urbanist 600, 17.5px, line-height 1, -0.01em.
  static TextStyle get wordmark =>
      body(17.5, weight: FontWeight.w600, em: -0.01, height: 1);

  /// A pill's label: 16px bold.
  static TextStyle get button => body(16, weight: FontWeight.w700, height: 1);

  /// A field's text.
  static TextStyle get field => body(16, height: 1.25);

  /// A field's label as the boards set it: 14px / 20px, white/62 (regular —
  /// the boards' `<label>` sets no weight).
  static TextStyle get fieldLabel =>
      body(14, lineHeight: 20, color: LandingColors.ink62);
}
