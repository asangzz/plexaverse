import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../domain/contest_repository.dart';

/// The level chain's line icons, as the Landing-style boards draw every disc
/// (LandingMain, LandingLevelsWeek; the web's `path/icons.tsx`
/// `LevelGlyphIcon`): a 22px line icon, stroke 2, round caps — a pencil-square
/// to write the day's post, a picture to add its image, a mortarboard for a
/// lesson part, a speech bubble for the comment level, two bubbles for the
/// feed comments, a person with a plus to connect, a newspaper for the
/// article link, a camera for the invites, a gift for the lesson chest and a
/// cup for the week trophy. The paths are the boards' own.
abstract final class LevelGlyphs {
  static const LandingGlyph write = LandingGlyph(
    '<path d="M12 3H5a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"/>'
    '<path d="M18.375 2.625a1 1 0 0 1 3 3l-9.013 9.014a2 2 0 0 1-.853.505'
    'l-2.873.84a.5.5 0 0 1-.62-.62l.84-2.873a2 2 0 0 1 .506-.852z"/>',
  );
  static const LandingGlyph image = LandingGlyph(
    '<rect width="18" height="18" x="3" y="3" rx="2"/>'
    '<circle cx="9" cy="9" r="2"/>'
    '<path d="m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21"/>',
  );
  static const LandingGlyph lesson = LandingGlyph(
    '<path d="M21.42 10.922a1 1 0 0 0-.019-1.838L12.83 5.18a2 2 0 0 0-1.66 '
    '0L2.6 9.08a1 1 0 0 0 0 1.832l8.57 3.908a2 2 0 0 0 1.66 0z"/>'
    '<path d="M22 10v6"/>'
    '<path d="M6 12.5V16a6 3 0 0 0 12 0v-3.5"/>',
  );
  static const LandingGlyph comment = LandingGlyph(
    '<path d="M7.9 20A9 9 0 1 0 4 16.1L2 22Z"/>',
  );
  static const LandingGlyph comments = LandingGlyph(
    '<path d="M14 9a2 2 0 0 1-2 2H6l-4 4V4a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2z"/>'
    '<path d="M18 9h2a2 2 0 0 1 2 2v11l-4-4h-6a2 2 0 0 1-2-2v-1"/>',
  );
  static const LandingGlyph connect = LandingGlyph(
    '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/>'
    '<circle cx="9" cy="7" r="4"/>'
    '<path d="M19 8v6M22 11h-6"/>',
  );
  static const LandingGlyph article = LandingGlyph(
    '<path d="M15 18h-5"/><path d="M18 14h-8"/>'
    '<path d="M4 22h16a2 2 0 0 0 2-2V4a2 2 0 0 0-2-2H8a2 2 0 0 0-2 2v16a2 2 '
    '0 0 1-4 0v-9a2 2 0 0 1 2-2h2"/>'
    '<rect width="8" height="4" x="10" y="6" rx="1"/>',
  );
  static const LandingGlyph video = LandingGlyph(
    '<path d="m16 13 5.223 3.482a.5.5 0 0 0 .777-.416V7.87a.5.5 0 0 '
    '0-.752-.432L16 10.5"/>'
    '<rect x="2" y="6" width="14" height="12" rx="2"/>',
  );
  static const LandingGlyph camera = LandingGlyph(
    '<path d="M14.5 4h-5L7 7H4a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h16a2 2 0 0 0 '
    '2-2V9a2 2 0 0 0-2-2h-3l-2.5-3z"/>'
    '<circle cx="12" cy="13" r="3"/>',
  );
  static const LandingGlyph plan = LandingGlyph(
    '<rect x="3.5" y="5" width="17" height="15.5" rx="2.5"/>'
    '<path d="M3.5 10h17M8 3v4M16 3v4"/>',
  );
  static const LandingGlyph follow = LandingGlyph(
    '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/>'
    '<circle cx="9" cy="7" r="4"/>'
    '<path d="m16 11 2 2 4-4"/>',
  );
  static const LandingGlyph chest = LandingGlyph(
    '<rect x="3" y="8" width="18" height="4" rx="1"/>'
    '<path d="M12 8v13"/>'
    '<path d="M19 12v7a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-7"/>'
    '<path d="M7.5 8a2.5 2.5 0 0 1 0-5A4.8 8 0 0 1 12 8a4.8 8 0 0 1 4.5-5 '
    '2.5 2.5 0 0 1 0 5"/>',
  );
  static const LandingGlyph trophy = LandingGlyph(
    '<path d="M6 9H4.5a2.5 2.5 0 0 1 0-5H6"/>'
    '<path d="M18 9h1.5a2.5 2.5 0 0 0 0-5H18"/>'
    '<path d="M4 22h16"/>'
    '<path d="M10 14.66V17c0 .55-.47.98-.97 1.21C7.85 18.75 7 20.24 7 22"/>'
    '<path d="M14 14.66V17c0 .55.47.98.97 1.21C16.15 18.75 17 20.24 17 22"/>'
    '<path d="M18 2H6v7a6 6 0 0 0 12 0V2Z"/>',
  );

  /// Sunday's stories: a notebook.
  static const LandingGlyph stories = LandingGlyph(
    '<path d="M4 19.5v-15A2.5 2.5 0 0 1 6.5 2H20v20H6.5a2.5 2.5 0 0 1 0-5H20"/>'
    '<path d="M8 7h8M8 11h6"/>',
  );

  /// Tuesday's steal: stacked layers, a post's shape lifted off it.
  static const LandingGlyph steal = LandingGlyph(
    '<path d="m12 2 9 5-9 5-9-5 9-5z"/>'
    '<path d="m3 12 9 5 9-5"/>'
    '<path d="m3 17 9 5 9-5"/>',
  );

  /// Saturday's import: bars, the week's numbers.
  static const LandingGlyph chart = LandingGlyph(
    '<path d="M3 3v18h18"/>'
    '<path d="M8 17v-5M13 17V8M18 17v-9"/>',
  );

  /// The first comment: a bubble with a plus.
  static const LandingGlyph reply = LandingGlyph(
    '<path d="M7.9 20A9 9 0 1 0 4 16.1L2 22Z"/>'
    '<path d="M12 8v6M9 11h6"/>',
  );

  /// A profile step: an ID card.
  static const LandingGlyph profile = LandingGlyph(
    '<rect x="2" y="4" width="20" height="16" rx="2"/>'
    '<circle cx="8.5" cy="11" r="2.5"/>'
    '<path d="M5 17a3.5 3.5 0 0 1 7 0M15 9h4M15 13h3"/>',
  );

  static const LandingGlyph check = LandingGlyph(
    '<path d="M20 6 9 17l-5-5"/>',
    stroke: 2.4,
  );

  /// A level this build has never heard of: the padlock.
  static const LandingGlyph unknown = LandingIcons.lock;

  /// The notices' alert circle (DayNotices `ALERT_ICON`).
  static const LandingGlyph alert = LandingGlyph(
    '<circle cx="12" cy="12" r="9"/><path d="M12 7.5v5.5M12 16.5h.01"/>',
  );

  /// "No lesson at your level today": a dash.
  static const LandingGlyph dash = LandingGlyph('<path d="M7 12h10"/>');

  /// "Scoring is paused": two bars.
  static const LandingGlyph pause = LandingGlyph(
    '<rect x="7" y="5" width="3.5" height="14" rx="1"/>'
    '<rect x="13.5" y="5" width="3.5" height="14" rx="1"/>',
    filled: true,
  );

  /// Try again's arrow.
  static const LandingGlyph retry = LandingGlyph(
    '<path d="M20 12a8 8 0 1 1-2.34-5.66M20 4v5h-5"/>',
  );
}

/// The glyph a level wears: its set-up step when it is one, else its kind.
LandingGlyph levelGlyph(PathNode node) {
  final NodeSetup? setup = node.setup;
  if (node.kind == PathNodeKind.planWeek && setup != null) {
    return setup.step == SetupStep.image
        ? LevelGlyphs.image
        : LevelGlyphs.write;
  }
  return switch (node.kind) {
    PathNodeKind.lesson => LevelGlyphs.lesson,
    PathNodeKind.comment => LevelGlyphs.comment,
    PathNodeKind.feedComments => LevelGlyphs.comments,
    PathNodeKind.connectLeaders => LevelGlyphs.connect,
    PathNodeKind.article => LevelGlyphs.article,
    PathNodeKind.video => LevelGlyphs.video,
    PathNodeKind.weeklyInvites => LevelGlyphs.camera,
    PathNodeKind.planWeek => LevelGlyphs.plan,
    PathNodeKind.followWinners => LevelGlyphs.follow,
    PathNodeKind.dayReward => LevelGlyphs.chest,
    PathNodeKind.stories => LevelGlyphs.stories,
    PathNodeKind.steal => LevelGlyphs.steal,
    PathNodeKind.numbersImport => LevelGlyphs.chart,
    PathNodeKind.firstComment => LevelGlyphs.reply,
    PathNodeKind.profile => LevelGlyphs.profile,
    PathNodeKind.unknown => LevelGlyphs.unknown,
  };
}
