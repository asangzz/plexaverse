/// The composer's words and times, ported from the web's
/// `components/create/when.ts` and `components/create/compose-topic.ts`.
///
/// Pure: no Flutter, no providers, so each rule is pinned by a plain test.
library;

import '../../../core/time/account_clock.dart';

const List<String> _weekdaysShort = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> _weekdaysLong = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _monthsShort = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "9:00" — the 24-hour clock with no leading zero, as `clockTime` writes it.
String clockTime(DateTime d) =>
    '${d.hour}:${d.minute.toString().padLeft(2, '0')}';

/// "9:00" from the draft's stored 'HH:mm'.
String clockFromHhMm(String hhmm) {
  final List<String> parts = hhmm.split(':');
  final int hour = int.tryParse(parts.first) ?? 9;
  final int minute = parts.length < 2 ? 0 : (int.tryParse(parts[1]) ?? 0);
  return clockTime(DateTime(2000, 1, 1, hour, minute));
}

int _daysAhead(DateTime d, DateTime now) {
  final DateTime a = DateTime(now.year, now.month, now.day);
  final DateTime b = DateTime(d.year, d.month, d.day);
  return (b.difference(a).inHours / 24).round();
}

bool _isThisWeek(DateTime d, DateTime now) {
  final int n = _daysAhead(d, now);
  return n >= 0 && n <= 6;
}

String _weekdayShort(DateTime d) => _weekdaysShort[d.weekday - 1];

/// "Wed 25 Nov, 9:00".
String fullPostTime(DateTime d) =>
    '${_weekdayShort(d)} ${d.day} ${_monthsShort[d.month - 1]}, '
    '${clockTime(d)}';

/// "Wed 9:00" within the week ahead, else "Wed 9 Dec, 9:00".
String shortPostTime(DateTime d, {DateTime? now}) {
  if (_isThisWeek(d, now ?? AccountClock.nowWall())) {
    return '${_weekdayShort(d)} ${clockTime(d)}';
  }
  return fullPostTime(d);
}

/// The header's mono line: "Wednesday’s post · 9:00" within the week ahead,
/// else "Your post · Wed 9 Dec, 9:00".
String postSlotLabel(DateTime d, {DateTime? now}) {
  final DateTime at = now ?? AccountClock.nowWall();
  if (_isThisWeek(d, at)) {
    return '${_weekdaysLong[d.weekday - 1]}’s post · ${clockTime(d)}';
  }
  return 'Your post · ${shortPostTime(d, now: at)}';
}

/// "Thu 19 · 9:00" — one option of the "Goes out" choice.
String goesOutDayLabel(DateTime d) =>
    '${_weekdayShort(d)} ${d.day} · ${clockTime(d)}';

/// The web's `goesOutOptions`: the next seven days at the user's usual time,
/// skipping a time already gone today. The first says it is the usual time.
List<({DateTime at, String label})> goesOutOptions(
  String preferredTime, {
  DateTime? now,
}) {
  final DateTime n = now ?? AccountClock.nowWall();
  final List<String> parts = preferredTime.split(':');
  final int hour = int.tryParse(parts.first) ?? 9;
  final int minute = parts.length < 2 ? 0 : (int.tryParse(parts[1]) ?? 0);
  final List<({DateTime at, String label})> out =
      <({DateTime at, String label})>[];
  for (int i = 0; i < 8 && out.length < 7; i++) {
    final DateTime d = DateTime(n.year, n.month, n.day + i, hour, minute);
    if (!d.isAfter(n)) continue;
    out.add((
      at: d,
      label: out.isEmpty
          ? '${goesOutDayLabel(d)} (your usual time)'
          : goesOutDayLabel(d),
    ));
  }
  return out;
}

/// What the post is for — the web's Teach / Story / Opinion chips.
enum PostRole {
  teach(
    'Teach',
    'a teach post: something people save (steps, an '
        'explainer, an interview question)',
  ),
  story(
    'Story',
    'a story post: who I am, with evidence (what happened, '
        'what I did, what changed)',
  ),
  opinion(
    'Opinion',
    'an opinion post: what I believe (a position, a myth '
        'flipped, a take on news)',
  );

  const PostRole(this.label, this.brief);

  final String label;

  /// The words lib/week-shape.ts gives the planner's roles.
  final String brief;
}

/// The longest topic sent; the notes always survive whole up to this.
const int maxTopicLength = 4000;

/// The topic `/ai/generate` writes from: the notes, then the role as one
/// sentence. With no role it is the notes, trimmed.
String composeTopic(String notes, PostRole? role) {
  final List<String> parts = <String>[];
  final String n = notes.trim();
  if (n.isNotEmpty) parts.add(n);
  if (role != null) parts.add('Write it as ${role.brief}.');
  final String topic = parts.join('\n\n');
  return topic.length > maxTopicLength
      ? topic.substring(0, maxTopicLength)
      : topic;
}

/// Where LinkedIn cuts a post with "…see more" (the web's `fold.ts`).
const int phoneFoldChars = 140;
const int computerFoldChars = 210;

/// The post's paragraphs: split on line breaks, trimmed, empties dropped.
List<String> paragraphsOf(String text) => text
    .split(RegExp(r'\n+'))
    .map((String p) => p.trim())
    .where((String p) => p.isNotEmpty)
    .toList(growable: false);

/// The index of the paragraph the "see more" line follows, or -1 when the
/// whole post shows.
int foldAfter(List<String> paragraphs, int limit) {
  int used = 0;
  for (int i = 0; i < paragraphs.length; i++) {
    used += paragraphs[i].length + (i > 0 ? 1 : 0);
    if (used > limit) return i > 0 ? i - 1 : 0;
  }
  return -1;
}

/// "today" / "this week" / "this month" — the web's `periodPhrase`.
String periodPhrase(String? period) => switch (period) {
  'month' => 'this month',
  'week' => 'this week',
  _ => 'today',
};

/// When a used-up allowance comes back — the web's `periodComesBack`.
String periodComesBack(String? period) => switch (period) {
  'month' => 'next month',
  'week' => 'on Sunday at 12:00 am India time (IST)',
  _ => 'at 12:00 am India time (IST)',
};
