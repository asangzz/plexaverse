/// Discover's words, word for word from the web's lib/discover-copy.ts and
/// its pages (owner, 14–15 Dec 2026). Learner-facing: never the levels' old
/// name. The `discover` consent's own words are NOT here — the server sends
/// them (`consentText`) and they are shown verbatim.
library;

const String kDiscoverCountsLine =
    'Counts as one of today’s 5 from Discover — 10 XP each, one per member a '
    'day. Comments are checked; one that was not posted takes back the day’s '
    'XP and 50 more.';

const String kDiscoverWithdrawLine =
    'Leave Discover here or in Settings → Your data & consent at any time: '
    'you disappear from it at once, and your follows, hidden members and '
    'comment records in Discover are deleted.';

const String kDiscoverNotShownLine =
    'You are not shown to members, so your comments reach their authors as '
    '“a learner”.';

const String kAdultDeclarationLabel = 'I am 18 or older.';

/// The reasons a member can report a post for (`id`, label).
const List<(String, String)> kDiscoverReportReasons = <(String, String)>[
  ('spam', 'Spam or selling'),
  ('not_genuine', 'Asks for likes or comments in return'),
  ('offensive', 'Offensive'),
  ('other', 'Something else'),
];

/// What members see, and what is never shown (onboarding, the setup chat).
const List<String> kDiscoverSee = <String>[
  'Your name, photo and headline',
  'Your LinkedIn posts, so members can comment on them',
];
const List<String> kDiscoverNever = <String>[
  'Your XP, level or streak',
  'Your plan, payments or anything you write here',
];

/// The join card's "What members will see".
const List<String> kDiscoverJoinSee = <String>[
  'Your name, photo and headline',
  'Your field, and how often you post',
  'Posts you publish to your own LinkedIn profile through Plexaverse',
  'Your name, to a member whose post you say you commented on',
];
const List<String> kDiscoverJoinNever = <String>[
  'Your XP, levels and days in a row',
  'Drafts and scheduled posts',
  'Posts to a company page',
  'Who you follow, and who follows you',
];

/// An outcome chip on Activity.
String discoverOutcomeLabel(String outcome, int points) => switch (outcome) {
  'counted' => '+$points XP · Counted',
  'not_counted' => 'Not counted',
  _ => 'Saved',
};

/// "2h", "just now" — the web's timeAgo, on the device's clock.
String discoverTimeAgo(DateTime at, {DateTime? now}) {
  final int mins = (now ?? DateTime.now())
      .difference(at)
      .inMinutes
      .clamp(0, 1 << 30);
  if (mins < 60) return mins <= 1 ? 'just now' : '${mins}m';
  final int h = (mins / 60).round();
  if (h < 24) return '${h}h';
  final int d = (h / 24).round();
  return '${d}d';
}

/// "2h ago", or "just now".
String discoverAgo(DateTime at, {DateTime? now}) {
  final String t = discoverTimeAgo(at, now: now);
  return t == 'just now' ? t : '$t ago';
}
