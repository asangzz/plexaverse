import '../../../../core/ui/landing/landing_kit.dart';

/// The onboarding boards' own icons, line for line from the web's
/// `components/onboarding/board-icons.tsx` and the chat kit's reply icons.
///
/// Kept here rather than in the kit: only the onboarding screens draw them.
/// The ones the kit already has (sign out, alert, clock, check, chevrons)
/// are used from [LandingIcons].
class OnboardingGlyphs {
  const OnboardingGlyphs._();

  /// The paper plane at the end of a reply pill (`SendIcon`).
  static const LandingGlyph send = LandingGlyph(
    '<path d="M22 2 11 13"/><path d="M22 2 15 22 11 13 2 9z"/>',
  );

  /// "I'm ready" (`BoardRocketIcon`).
  static const LandingGlyph rocket = LandingGlyph(
    '<path d="M4.5 16.5c-1.5 1.26-2 5-2 5s3.74-.5 5-2c.71-.84.7-2.13-.09-2.91'
    'a2.18 2.18 0 0 0-2.91-.09z"/>'
    '<path d="M12 15l-3-3a22 22 0 0 1 2-3.95A12.88 12.88 0 0 1 22 2c0 2.72-.78 '
    '7.5-6 11a22.35 22.35 0 0 1-4 2z"/>'
    '<path d="M9 12H4s.55-3.03 2-4c1.62-1.08 5 0 5 0"/>'
    '<path d="M12 15v5s3.03-.55 4-2c1.08-1.62 0-5 0-5"/>',
  );

  /// LinkedIn's mark as a line drawing, on the Connect pill
  /// (`BoardLinkedInIcon`).
  static const LandingGlyph linkedin = LandingGlyph(
    '<path d="M16 8a6 6 0 0 1 6 6v7h-4v-7a2 2 0 0 0-4 0v7h-4v-7a6 6 0 0 1 '
    '6-6z"/><path d="M2 9h4v12H2z"/><circle cx="4" cy="4" r="2"/>',
  );

  /// A person (`BoardUserIcon`; the brand chip's `PersonIcon` at stroke 2).
  static const LandingGlyph user = LandingGlyph(
    '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/>'
    '<circle cx="12" cy="7" r="4"/>',
    stroke: 1.8,
  );

  /// The company brand chip (`BuildingIcon`).
  static const LandingGlyph building = LandingGlyph(
    '<rect x="2" y="3" width="20" height="18" rx="2"/>'
    '<path d="M8 3v18M16 3v18M2 9h20M2 15h20"/>',
  );

  /// `BoardMailIcon`.
  static const LandingGlyph mail = LandingGlyph(
    '<path d="M4 4h16a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V6a2 2 0 '
    '0 1 2-2z"/><path d="M22 6l-10 7L2 6"/>',
    stroke: 1.8,
  );

  /// `BoardPenIcon`.
  static const LandingGlyph pen = LandingGlyph(
    '<path d="M12 20h9"/><path d="M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 '
    '1-4z"/>',
    stroke: 1.8,
  );

  /// `BoardDocIcon`.
  static const LandingGlyph doc = LandingGlyph(
    '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/>'
    '<path d="M14 2v6h6"/><path d="M16 13H8"/><path d="M16 17H8"/>'
    '<path d="M10 9H8"/>',
    stroke: 1.8,
  );

  /// `BoardPhoneIcon`.
  static const LandingGlyph phone = LandingGlyph(
    '<rect x="6" y="2" width="12" height="20" rx="2.5"/><path d="M11 18h2"/>',
    stroke: 1.8,
  );

  /// `BoardBriefcaseIcon`.
  static const LandingGlyph briefcase = LandingGlyph(
    '<rect x="3" y="7" width="18" height="13" rx="2"/>'
    '<path d="M8 7V5a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/><path d="M3 13h18"/>',
  );

  /// "Skip for now" (`BoardSkipIcon`).
  static const LandingGlyph skip = LandingGlyph(
    '<path d="M5 4l10 8-10 8z"/><path d="M19 5v14"/>',
  );

  /// `BoardImageIcon`.
  static const LandingGlyph image = LandingGlyph(
    '<rect x="3" y="3" width="18" height="18" rx="2"/>'
    '<circle cx="8.5" cy="8.5" r="1.5"/><path d="M21 15l-5-5L5 21"/>',
    stroke: 1.8,
  );
}
