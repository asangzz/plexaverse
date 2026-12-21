import 'habit_levels.dart';

// The habit levels' pages, in words — the web's
// components/contest/tasks/habitWords.ts, mirrored. Pure, so the tests pin
// what each page says without rendering it.

/// One question of the Sunday check-in, and the Substance Bank kind its
/// answer is filed as.
class CheckinPrompt {
  const CheckinPrompt({
    required this.kind,
    required this.ask,
    required this.hint,
  });

  final String kind;
  final String ask;
  final String hint;
}

/// The check-in's questions, in order: a win, a mistake, a number, something
/// someone said.
const List<CheckinPrompt> kCheckinPrompts = <CheckinPrompt>[
  CheckinPrompt(
    kind: 'story',
    ask: 'What went well at work this week?',
    hint: 'A win, small is fine. What happened, and when?',
  ),
  CheckinPrompt(
    kind: 'mistake',
    ask: 'What went wrong, or what would you do differently?',
    hint: 'A mistake and what it taught you.',
  ),
  CheckinPrompt(
    kind: 'metric',
    ask: 'Did a number change this week?',
    hint: 'Time saved, a result, a count. Only a figure you know.',
  ),
  CheckinPrompt(
    kind: 'lesson',
    ask: 'Did someone say something that stuck with you?',
    hint: 'A colleague, a client, a manager. What did they say?',
  ),
];

const String kCheckinIntro =
    'It’s Sunday. Tell me what happened this week, in your own words. I keep '
    'each answer in your Substance Bank, and your posts are written from it.';

const String kCheckinEnd =
    'That’s the check-in. Add more any time in your Substance Bank.';

/// The longest Substance Bank item.
const int kStoryMaxChars = 1000;

/// Plexa's line after an answer is saved, by how many the week has now.
String checkinSavedLine(int added, int required) {
  if (added >= required) {
    return 'Saved. That’s $added this week — enough for this level.';
  }
  final int left = required - added;
  return 'Saved. $left more ${left == 1 ? 'story' : 'stories'} and this level '
      'is done.';
}

/// What a paid habit's page says when its view is unavailable.
String habitUnavailableLine(HabitLevelView view) => switch (view.reason) {
  HabitReason.notRunning =>
    'No round of levels is running right now. The next one starts soon.',
  HabitReason.notJoined => 'Open your levels first, then come back here.',
  HabitReason.notThisWeek => 'This level starts with the week of 6 December.',
  HabitReason.wrongDay =>
    view.kind == 'steal'
        ? 'Stealing a structure is Tuesday’s level. You can still save one '
              'today; it counts on a Tuesday.'
        : 'This level is not open today.',
  null => 'This level is not open right now.',
};

/// The XP line on a habit page: what it pays, or what it paid.
String? habitPointsLine(HabitLevelView view) {
  final int? applied = view.pointsApplied;
  if (view.status == HabitStatus.done && applied != null) {
    return applied > 0 ? '+${_n(applied)} XP earned' : 'Done';
  }
  return view.points > 0 ? 'Pays ${_n(view.points)} XP' : null;
}

/// "Counted — pays on Saturday": the import's fact holds before its day.
const String kCountedEarlyLine = 'Counted — pays on Saturday';

// ── Steal ──────────────────────────────────────────────────────────────────

const int kStealMinChars = 80;
const int kStealMaxChars = 6000;

/// Why pasted text cannot be read, or null when it can.
String? stealTextProblem(String text) {
  final String t = text.trim();
  if (t.length < kStealMinChars) {
    return 'Paste the whole post — that is too short to read a structure '
        'from.';
  }
  if (t.length > kStealMaxChars) return 'That is longer than a LinkedIn post.';
  return null;
}

// ── First comment ──────────────────────────────────────────────────────────

/// What the first-comment page says when there is nothing to post under yet.
String firstCommentWaitText(FirstCommentView view) {
  switch (view.reason) {
    case FirstCommentReason.notLive:
      final DateTime? at = view.opensAt == null
          ? null
          : DateTime.tryParse(view.opensAt!)?.toLocal();
      if (at == null) return 'This opens once your post is out on LinkedIn.';
      final int h = at.hour % 12 == 0 ? 12 : at.hour % 12;
      final String m = at.minute.toString().padLeft(2, '0');
      return 'This opens when your post goes out at $h:$m '
          '${at.hour < 12 ? 'am' : 'pm'}.';
    case FirstCommentReason.notClaimed:
      return 'Share your article’s link first. Then its first comment opens '
          'here.';
    case FirstCommentReason.notFound:
      return 'We could not find that post in your account.';
    case FirstCommentReason.notRunning:
      return 'No round of levels is running right now.';
    case FirstCommentReason.notJoined:
      return 'Open your levels first, then come back here.';
    case null:
      return view.isArticle
          ? 'Share your article’s link first.'
          : 'This opens once your post is out on LinkedIn.';
  }
}

const String kFirstCommentMeta =
    'LinkedIn does not tell apps who commented, so this is your word. It pays '
    'no XP.';

// ── Import ─────────────────────────────────────────────────────────────────

/// What the import page says after a file was read.
String importResultLine(ReachImportResult r) {
  final bool shot = r.source == 'screenshot';
  final List<String> parts = <String>[
    if (r.matched > 0)
      '${_n(r.matched)} of your ${r.matched == 1 ? 'post' : 'posts'} got '
          '${shot ? 'its' : 'their'} numbers'
    else
      'None of your Plexaverse posts were in it',
    if (!shot && r.unmatched > 0)
      '${_n(r.unmatched)} other ${r.unmatched == 1 ? 'post' : 'posts'} left '
          'out',
    if (r.followers case final int f) '${_n(f)} followers',
  ];
  return '${parts.join(' · ')}.';
}

const String kImportPrivacyLine =
    'The file is read once and not kept. Only your posts’ numbers are saved.';

/// The steps to get LinkedIn's export.
const List<String> kImportSteps = <String>[
  'On LinkedIn, open your profile’s Analytics, then Content.',
  'Pick a date range that covers this week, then press Export.',
  'Upload the .xlsx file here. Plexa matches each row to your own posts.',
];

const String kImportPhoneLine =
    'On your phone? A screenshot of one post’s analytics works too.';

/// Counted before its day: the fact holds, the server keeps it open until
/// Saturday.
bool countedAhead(HabitLevelView v) =>
    v.status == HabitStatus.open && v.progress.done >= v.progress.required;

// ── Appeals ────────────────────────────────────────────────────────────────

const int kAppealMin = 10;
const int kAppealMax = 1000;

/// Why an appeal cannot be sent yet, or null.
String? appealMessageProblem(String message) {
  final String m = message.trim();
  if (m.length < kAppealMin) {
    return 'Say why you think the decision is wrong — at least $kAppealMin '
        'characters.';
  }
  if (m.length > kAppealMax) {
    return 'Keep the appeal to $kAppealMax characters.';
  }
  return null;
}

String _n(int n) {
  final String s = n.abs().toString();
  final StringBuffer b = StringBuffer(n < 0 ? '-' : '');
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}
