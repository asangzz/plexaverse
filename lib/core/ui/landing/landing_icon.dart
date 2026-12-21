import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/landing/landing_tokens.dart';

/// One of the boards' line icons, drawn from the board's own SVG.
///
/// The boards draw every icon as a 24-unit line drawing — `fill="none"`,
/// `stroke="currentColor"`, round caps and joins, a stroke of 1.8 to 2.6 —
/// usually at 20px. Copy the board's `<svg>` CHILDREN (the paths, circles,
/// rects) into [LandingGlyph.inner] and its `stroke-width` into
/// [LandingGlyph.stroke], and the icon is the board's, line for line. The
/// common ones are in [LandingIcons].
///
/// Decorative: wrap it in [Semantics] (or give the control a label) when it is
/// the only thing that names a control.
class LandingIcon extends StatelessWidget {
  const LandingIcon(
    this.glyph, {
    this.size = 20,
    this.color = LandingColors.white,
    super.key,
  });

  final LandingGlyph glyph;
  final double size;

  /// The colour of the line (`currentColor`). Ignored when the glyph keeps
  /// its own colours (the Google mark).
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SvgPicture.string(
        glyph.svg,
        width: size,
        height: size,
        colorFilter: glyph.keepColors
            ? null
            : ColorFilter.mode(color, BlendMode.srcIn),
      ),
    );
  }
}

/// A board icon's drawing: the inner SVG of a `viewBox="0 0 24 24"` icon.
@immutable
class LandingGlyph {
  const LandingGlyph(
    this.inner, {
    this.stroke = 2,
    this.filled = false,
    this.keepColors = false,
    this.viewBox = '0 0 24 24',
  });

  /// The `<svg>`'s children, verbatim from the board.
  final String inner;

  /// The board's `stroke-width`.
  final double stroke;

  /// A solid glyph (`fill="currentColor"`, no stroke) — the play triangle,
  /// the LinkedIn mark, the three dots.
  final bool filled;

  /// The drawing carries its own colours (the Google mark); no tint.
  final bool keepColors;

  final String viewBox;

  /// The same drawing at another stroke width (the boards draw the check at
  /// 2, 2.2, 2.4 and 2.6).
  LandingGlyph withStroke(double width) => LandingGlyph(
    inner,
    stroke: width,
    filled: filled,
    keepColors: keepColors,
    viewBox: viewBox,
  );

  String get svg {
    final String paint = keepColors
        ? ''
        : filled
        ? ' fill="#ffffff"'
        : ' fill="none" stroke="#ffffff" stroke-width="$stroke" '
              'stroke-linecap="round" stroke-linejoin="round"';
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$viewBox"$paint>'
        '$inner</svg>';
  }
}

/// The icons the phone boards repeat, as they draw them.
class LandingIcons {
  const LandingIcons._();

  // ── The dock (web: components/automate/AppDock.tsx) ─────────────────────

  static const LandingGlyph levels = LandingGlyph(
    '<path d="M5 21V4h11l-2 3.5L16 11H5"/>',
    stroke: 1.8,
  );
  static const LandingGlyph planner = LandingGlyph(
    '<rect x="3.5" y="5" width="17" height="15.5" rx="2.5"/>'
    '<path d="M3.5 10h17M8 3v4M16 3v4"/>',
    stroke: 1.8,
  );
  static const LandingGlyph plus = LandingGlyph(
    '<path d="M12 5v14M5 12h14"/>',
    stroke: 2.4,
  );
  static const LandingGlyph roadmap = LandingGlyph(
    '<circle cx="6" cy="19" r="3"/>'
    '<path d="M9 19h8.5a3.5 3.5 0 0 0 0-7h-11a3.5 3.5 0 0 1 0-7H15"/>'
    '<circle cx="18" cy="5" r="3"/>',
    stroke: 1.8,
  );
  static const LandingGlyph profile = LandingGlyph(
    '<circle cx="12" cy="8.5" r="4"/><path d="M4.5 20a7.5 7.5 0 0 1 15 0"/>',
    stroke: 1.8,
  );

  // ── Header and navigation ────────────────────────────────────────────────

  static const LandingGlyph bell = LandingGlyph(
    '<path d="M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 1.5h-15z"/>'
    '<path d="M10 20.5h4"/>',
    stroke: 1.8,
  );
  static const LandingGlyph menu = LandingGlyph(
    '<path d="M4 7h16M4 12h16M4 17h16"/>',
    stroke: 1.8,
  );
  static const LandingGlyph close = LandingGlyph(
    '<path d="M6 6l12 12M18 6 6 18"/>',
  );

  /// The back chevron of a page header (`M15 5l-7 7 7 7`).
  static const LandingGlyph back = LandingGlyph('<path d="M15 5l-7 7 7 7"/>');

  /// A row's trailing chevron.
  static const LandingGlyph chevronRight = LandingGlyph(
    '<path d="M9 6l6 6-6 6"/>',
  );
  static const LandingGlyph chevronLeft = LandingGlyph(
    '<path d="M15 6l-6 6 6 6"/>',
  );
  static const LandingGlyph chevronDown = LandingGlyph(
    '<path d="M6 9.5l6 6 6-6"/>',
  );
  static const LandingGlyph arrowRight = LandingGlyph(
    '<path d="M5 12h14"/><path d="M13 6l6 6-6 6"/>',
  );

  /// The board's "opens elsewhere" mark.
  static const LandingGlyph external = LandingGlyph(
    '<path d="M14 4h6v6"/><path d="M20 4l-9 9"/>'
    '<path d="M18 14v4.5A1.5 1.5 0 0 1 16.5 20h-11A1.5 1.5 0 0 1 4 18.5v-11'
    'A1.5 1.5 0 0 1 5.5 6H10"/>',
    stroke: 1.8,
  );
  static const LandingGlyph signOut = LandingGlyph(
    '<path d="M10 20H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h4"/>'
    '<path d="M15 16l4-4-4-4"/><path d="M19 12H9"/>',
    stroke: 1.8,
  );

  // ── States ───────────────────────────────────────────────────────────────

  static const LandingGlyph check = LandingGlyph(
    '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    stroke: 2.4,
  );
  static const LandingGlyph checkThin = LandingGlyph(
    '<path d="M20 6 9 17l-5-5"/>',
    stroke: 2.4,
  );
  static const LandingGlyph alert = LandingGlyph(
    '<circle cx="12" cy="12" r="9"/><path d="M12 7.5v5.5M12 16.5h.01"/>',
  );
  static const LandingGlyph clock = LandingGlyph(
    '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    stroke: 1.8,
  );
  static const LandingGlyph retry = LandingGlyph(
    '<path d="M19.5 12a7.5 7.5 0 1 1-2.2-5.3"/><path d="M19.5 4.5v4h-4"/>',
  );
  static const LandingGlyph lock = LandingGlyph(
    '<rect x="5" y="10.5" width="14" height="9.5" rx="2"/>'
    '<path d="M8 10.5V8a4 4 0 0 1 8 0v2.5"/>',
    stroke: 1.8,
  );

  // ── Levels ───────────────────────────────────────────────────────────────

  /// The lesson's mortarboard.
  static const LandingGlyph lesson = LandingGlyph(
    '<path d="M21.42 10.922a1 1 0 0 0-.019-1.838L12.83 5.18a2 2 0 0 0-1.66 0'
    'L2.6 9.08a1 1 0 0 0 0 1.832l8.57 3.908a2 2 0 0 0 1.66 0z"/>'
    '<path d="M22 10v6"/><path d="M6 12.5V16a6 3 0 0 0 12 0v-3.5"/>',
  );

  /// The lesson chest / day's chest.
  static const LandingGlyph gift = LandingGlyph(
    '<rect x="3" y="8" width="18" height="4" rx="1"/><path d="M12 8v13"/>'
    '<path d="M19 12v7a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-7"/>'
    '<path d="M7.5 8a2.5 2.5 0 0 1 0-5A4.8 8 0 0 1 12 8a4.8 8 0 0 1 4.5-5'
    'a2.5 2.5 0 0 1 0 5"/>',
  );
  static const LandingGlyph pencil = LandingGlyph(
    '<path d="M4.5 19.5h4l10-10-4-4-10 10z"/><path d="M13 7l4 4"/>',
  );
  static const LandingGlyph image = LandingGlyph(
    '<rect width="18" height="18" x="3" y="3" rx="2"/>'
    '<circle cx="9" cy="9" r="2"/>'
    '<path d="m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21"/>',
  );
  static const LandingGlyph comment = LandingGlyph(
    '<path d="M7.9 20A9 9 0 1 0 4 16.1L2 22Z"/>',
  );
  static const LandingGlyph commentPlus = LandingGlyph(
    '<path d="M7.9 20A9 9 0 1 0 4 16.1L2 22Z"/><path d="M12 8.5v7M8.5 12h7"/>',
  );
  static const LandingGlyph chat = LandingGlyph(
    '<path d="M5 5.5h14a1.5 1.5 0 0 1 1.5 1.5v8a1.5 1.5 0 0 1-1.5 1.5H10'
    'l-4.5 3.5v-3.5H5A1.5 1.5 0 0 1 3.5 15V7A1.5 1.5 0 0 1 5 5.5z"/>'
    '<path d="M8 10h8M8 13h5"/>',
  );
  static const LandingGlyph article = LandingGlyph(
    '<path d="M4 5.5h5.5A2.5 2.5 0 0 1 12 8v11a2 2 0 0 0-2-2H4z"/>'
    '<path d="M20 5.5h-5.5A2.5 2.5 0 0 0 12 8v11a2 2 0 0 1 2-2h6z"/>',
  );
  static const LandingGlyph userPlus = LandingGlyph(
    '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/>'
    '<circle cx="9" cy="7" r="4"/><path d="M19 8v6M22 11h-6"/>',
  );
  static const LandingGlyph copy = LandingGlyph(
    '<rect x="8.5" y="8.5" width="11" height="11" rx="2"/>'
    '<path d="M15.5 8.5V6a1.5 1.5 0 0 0-1.5-1.5H6A1.5 1.5 0 0 0 4.5 6v8'
    'A1.5 1.5 0 0 0 6 15.5h2.5"/>',
  );
  static const LandingGlyph trend = LandingGlyph(
    '<path d="M4 17l5.5-5.5 3.5 3.5L20 8"/><path d="M15 8h5v5"/>',
  );
  static const LandingGlyph sparkle = LandingGlyph(
    '<path d="M12 4l1.8 4.2L18 10l-4.2 1.8L12 16l-1.8-4.2L6 10l4.2-1.8z"/>'
    '<path d="M18.5 15.5l.7 1.6 1.6.7-1.6.7-.7 1.6-.7-1.6-1.6-.7 1.6-.7z"/>',
  );
  static const LandingGlyph search = LandingGlyph(
    '<circle cx="11" cy="11" r="6.5"/><path d="M20 20l-4.2-4.2"/>',
  );
  static const LandingGlyph mail = LandingGlyph(
    '<rect x="3.5" y="5.5" width="17" height="13" rx="2.5"/>'
    '<path d="M4.5 7.5l7.5 5.5 7.5-5.5"/>',
    stroke: 1.8,
  );
  static const LandingGlyph eye = LandingGlyph(
    '<path d="M2.5 12s3.5-6.5 9.5-6.5 9.5 6.5 9.5 6.5-3.5 6.5-9.5 6.5'
    'S2.5 12 2.5 12z"/><circle cx="12" cy="12" r="3"/>',
    stroke: 1.8,
  );
  static const LandingGlyph download = LandingGlyph(
    '<path d="M12 4v11"/><path d="M7.5 10.5L12 15l4.5-4.5"/>'
    '<path d="M5 20h14"/>',
  );

  /// Delete (a bin). The boards write "Remove" / "Delete" in words; this
  /// is for the screens whose live control is an icon (a design tile, a
  /// photo in a list) so it stops being a Material glyph.
  static const LandingGlyph bin = LandingGlyph(
    '<path d="M4.5 7h15"/><path d="M9.5 7V5a1.5 1.5 0 0 1 1.5-1.5h2'
    'A1.5 1.5 0 0 1 14.5 5v2"/><path d="M6.5 7l1 12.5a1.5 1.5 0 0 0 1.5 1.5'
    'h6a1.5 1.5 0 0 0 1.5-1.5l1-12.5"/><path d="M10 11v6M14 11v6"/>',
  );

  /// Upload (an arrow up out of a tray) — the twin of [download].
  static const LandingGlyph upload = LandingGlyph(
    '<path d="M12 15V4"/><path d="M7.5 8.5L12 4l4.5 4.5"/>'
    '<path d="M5 20h14"/>',
  );

  /// Move / reorder (a drag handle's four arrows).
  static const LandingGlyph move = LandingGlyph(
    '<path d="M12 3v18M3 12h18"/><path d="M9 6l3-3 3 3M9 18l3 3 3-3"/>'
    '<path d="M6 9l-3 3 3 3M18 9l3 3-3 3"/>',
  );
  static const LandingGlyph document = LandingGlyph(
    '<path d="M7 3.5h7l4 4v13H7z"/><path d="M14 3.5v4h4"/>'
    '<path d="M10 12.5h5M10 16h5"/>',
  );
  static const LandingGlyph grid = LandingGlyph(
    '<rect x="4" y="4" width="7" height="7" rx="1.5"/>'
    '<rect x="13" y="4" width="7" height="7" rx="1.5"/>'
    '<rect x="4" y="13" width="7" height="7" rx="1.5"/>'
    '<rect x="13" y="13" width="7" height="7" rx="1.5"/>',
    stroke: 1.8,
  );
  static const LandingGlyph settings = LandingGlyph(
    '<circle cx="12" cy="12" r="3"/>'
    '<path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1'
    'M16.6 16.6l2.1 2.1M5.3 18.7l2.1-2.1M16.6 7.4l2.1-2.1"/>',
    stroke: 1.8,
  );
  static const LandingGlyph play = LandingGlyph(
    '<path d="M8 5.5v13a1 1 0 0 0 1.5.86l10.5-6.5a1 1 0 0 0 0-1.72L9.5 4.64'
    'A1 1 0 0 0 8 5.5z"/>',
    filled: true,
  );
  static const LandingGlyph dots = LandingGlyph(
    '<circle cx="5.5" cy="12" r="1.6"/><circle cx="12" cy="12" r="1.6"/>'
    '<circle cx="18.5" cy="12" r="1.6"/>',
    filled: true,
  );
  static const LandingGlyph linkedin = LandingGlyph(
    '<path d="M4.98 3.5a2.5 2.5 0 1 1 0 5 2.5 2.5 0 0 1 0-5zM3 9.5h4V21H3z'
    'M9.5 9.5h3.8v1.6h.1c.5-1 1.8-2 3.8-2 4 0 4.8 2.6 4.8 6V21h-4v-5.2'
    'c0-1.3 0-2.9-1.8-2.9s-2 1.4-2 2.8V21h-4z"/>',
    filled: true,
  );
  static const LandingGlyph google = LandingGlyph(
    '<path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92'
    'c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"/>'
    '<path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77'
    'c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84'
    'C3.99 20.53 7.7 23 12 23z"/>'
    '<path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09'
    's.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93'
    'l2.85-2.22.81-.62z"/>'
    '<path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15'
    'C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84'
    'c.87-2.6 3.3-4.53 6.16-4.53z"/>',
    keepColors: true,
  );

  // ── Business English (the live web menu's tile) ───────────────────────────────────────────────────────

  static const LandingGlyph mic = LandingGlyph(
    '<rect x="9" y="2" width="6" height="12" rx="3"/>'
    '<path d="M19 10v1a7 7 0 0 1-14 0v-1"/><path d="M12 18v4"/>',
    stroke: 1.8,
  );

  // ── The live web menu's tiles (components/automate/Sidebar.tsx ICONS) ────

  static const LandingGlyph menuPersona = LandingGlyph(
    '<rect x="3" y="5" width="18" height="14" rx="2.5"/>'
    '<circle cx="9" cy="10.8" r="2.2"/>'
    '<path d="M5.9 16.2a3.4 3.4 0 0 1 6.2 0M14.5 10h4M14.5 13.5h3"/>',
    stroke: 1.8,
  );
  static const LandingGlyph menuCalendar = LandingGlyph(
    '<rect x="3.5" y="5" width="17" height="15.5" rx="2.5"/>'
    '<path d="M3.5 10h17M8 3v4M16 3v4M8 14h.01M12 14h.01M16 14h.01'
    'M8 17.2h.01M12 17.2h.01"/>',
    stroke: 1.8,
  );
  static const LandingGlyph menuSettings = LandingGlyph(
    '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/>'
    '<circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',
    stroke: 1.8,
  );
  static const LandingGlyph analytics = LandingGlyph(
    '<path d="M4 20h16M7 16.5v-5M12 16.5V7M17 16.5v-8"/>',
    stroke: 1.8,
  );
  static const LandingGlyph inbox = LandingGlyph(
    '<path d="M3.5 13.5h5l1.5 2.5h4l1.5-2.5h5"/>'
    '<path d="M6.2 5h11.6l2.7 8.5V18a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 '
    '3.5 18v-4.5z"/>',
    stroke: 1.8,
  );
  static const LandingGlyph studio = LandingGlyph(
    '<path d="m12 3.5 8.5 4.5-8.5 4.5L3.5 8z"/>'
    '<path d="m3.5 12.5 8.5 4.5 8.5-4.5"/>',
    stroke: 1.8,
  );
  static const LandingGlyph reimagine = LandingGlyph(
    '<path d="M11 3.5l1.9 5.1 5.1 1.9-5.1 1.9L11 17.5l-1.9-5.1L4 10.5l5.1-1.9z"/>'
    '<path d="M19 15.5v5M16.5 18h5"/>',
    stroke: 1.8,
  );
  static const LandingGlyph templates = LandingGlyph(
    '<rect x="3.5" y="3.5" width="17" height="17" rx="2.5"/>'
    '<path d="M3.5 9h17M9.5 9v11.5"/>',
    stroke: 1.8,
  );
  static const LandingGlyph festive = LandingGlyph(
    '<rect x="4" y="9" width="16" height="11.5" rx="1.5"/>'
    '<path d="M2.5 9h19M12 9v11.5"/>'
    '<path d="M12 9S10.6 4.5 8.2 4.5a2.25 2.25 0 0 0 0 4.5M12 9s1.4-4.5 '
    '3.8-4.5a2.25 2.25 0 0 1 0 4.5"/>',
    stroke: 1.8,
  );
  static const LandingGlyph advocacy = LandingGlyph(
    '<path d="M3.5 10v4a1 1 0 0 0 1 1H7l6 4.5v-15L7 9H4.5a1 1 0 0 0-1 1z"/>'
    '<path d="M17 9a4 4 0 0 1 0 6"/>',
    stroke: 1.8,
  );
  static const LandingGlyph accounts = LandingGlyph(
    '<circle cx="9" cy="8.5" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0"/>'
    '<path d="M16 5a3.5 3.5 0 0 1 0 7M18.5 20a6.5 6.5 0 0 0-2.5-5.1"/>',
    stroke: 1.8,
  );
  static const LandingGlyph menuSignOut = LandingGlyph(
    '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/>'
    '<path d="M16 17l5-5-5-5"/><path d="M21 12H9"/>',
    stroke: 1.8,
  );
}
