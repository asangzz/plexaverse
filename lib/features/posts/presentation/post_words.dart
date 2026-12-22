import 'package:dio/dio.dart' show DioException;

import '../../../core/network/failure.dart';
import '../../../core/time/account_clock.dart';
import '../domain/library_post.dart';

// The posts library's words, ported from the web's components/posts/post-tile.ts
// and post-state.ts. Pure: no widgets. Every day, time and reason comes from
// the post row; a state the server cannot produce has no words here.

const List<String> _weekdays = <String>[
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
const List<String> _months = <String>[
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

/// The status chip's dots: gold waiting, green going or gone out, red stopped.
abstract final class PostDots {
  static const int waiting = 0xFFFFD166;
  static const int live = 0xFF00DC82;
  static const int stopped = 0xFFFF5A5F;
}

/// The playbook week's roles, by the `[tag]` the chain writes on a title —
/// only for posts written from 25 Nov 2026 on their role's day.
const Map<String, (String, int)> _roles = <String, (String, int)>{
  'niche': ('Teach', DateTime.monday),
  'productive': ('Story', DateTime.wednesday),
  'general': ('Opinion', DateTime.friday),
};
final DateTime _rolesFrom = DateTime.utc(2026, 11, 24, 18, 30);

const Map<String, String> _tagLabels = <String, String>{
  'carousel': 'Carousel',
  'poll': 'Poll',
  'light': 'Light',
  'text-only': 'Text',
};

final RegExp _tag = RegExp(r'^\[([^\]]{1,32})\]\s*');

String _clean(String s) =>
    s.replaceAll(RegExp(r'\*\*|__'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// The tile's kicker ("Teach", "Poll", "Post") and title.
({String label, String title}) tileText(LibraryPost post) {
  final String raw = (post.title ?? '').trim();
  final RegExpMatch? match = _tag.firstMatch(raw);
  String title = _clean(match != null ? raw.substring(match.end) : raw);
  if (title.isEmpty) {
    final String body = _clean(post.content);
    title = body.length > 90 ? '${body.substring(0, 90).trimRight()}…' : body;
  }
  if (title.isEmpty) title = 'Untitled post';

  final String label;
  if (match != null) {
    label = _humanTag(match.group(1)!, post);
  } else if (post.imageUrls.length > 1) {
    label = 'Carousel';
  } else {
    label = 'Post';
  }
  return (label: label, title: title);
}

String _humanTag(String tag, LibraryPost post) {
  final String key = tag.trim().toLowerCase();
  final (String, int)? role = _roles[key];
  if (role != null && !post.createdAt.isBefore(_rolesFrom)) {
    final DateTime day = AccountClock.wall(
      post.scheduledFor ?? post.publishedAt ?? post.createdAt,
    );
    if (day.weekday == role.$2) return role.$1;
  }
  final String? known = _tagLabels[key];
  if (known != null) return known;
  final String words = key.replaceAll(RegExp(r'[-_]+'), ' ');
  return words.isEmpty
      ? 'Post'
      : '${words[0].toUpperCase()}${words.substring(1)}';
}

/// The tile's look: the board's cycle of night 4:5, ink 1:1, night-corner
/// 3:4, night 4:5. Index 0 = night, 1 = ink, 2 = nightCorner.
const List<(int, double)> tileCycle = <(int, double)>[
  (0, 4 / 5),
  (1, 1),
  (2, 3 / 4),
  (0, 4 / 5),
];

/// "Mon 23 Nov", with the year when it is not this year — on the account's
/// clock ([AccountClock]), as every date and time below.
String tileDay(DateTime? at, {DateTime? now}) {
  if (at == null) return '';
  final DateTime d = AccountClock.wall(at);
  final DateTime n = AccountClock.nowWall(now);
  final String day =
      '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
  return d.year == n.year ? day : '$day ${d.year}';
}

/// "6:00 pm".
String clock(DateTime? at) {
  if (at == null) return '';
  return _clockOf(AccountClock.wall(at));
}

String _clockOf(DateTime d) {
  final int h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'am' : 'pm'}';
}

/// "Wed 25" this month, "Mon 9 Nov" this year, "Mon 9 Nov 2025" before.
String shortDay(DateTime? at, {DateTime? now}) {
  if (at == null) return '';
  return _shortDayOf(AccountClock.wall(at), AccountClock.nowWall(now));
}

String _shortDayOf(DateTime d, DateTime n) {
  final String base = '${_weekdays[d.weekday - 1]} ${d.day}';
  if (d.year != n.year) return '$base ${_months[d.month - 1]} ${d.year}';
  if (d.month != n.month) return '$base ${_months[d.month - 1]}';
  return base;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "6:00 pm today", "6:00 pm tomorrow", "Thu 26, 6:00 pm".
String whenPhrase(DateTime? at, {DateTime? now}) {
  if (at == null) return '';
  final DateTime d = AccountClock.wall(at);
  final DateTime n = AccountClock.nowWall(now);
  if (_sameDay(d, n)) return '${_clockOf(d)} today';
  if (_sameDay(d, DateTime(n.year, n.month, n.day + 1))) {
    return '${_clockOf(d)} tomorrow';
  }
  return '${_shortDayOf(d, n)}, ${_clockOf(d)}';
}

/// A time choice's label: "Today, 8:00 pm", "Tomorrow, 9:00 am", "Thu 26,
/// 9:00 am" — the web's `choiceLabel`.
String choiceLabel(DateTime at, {DateTime? now}) {
  final DateTime d = AccountClock.wall(at);
  final DateTime n = AccountClock.nowWall(now);
  if (_sameDay(d, n)) return 'Today, ${_clockOf(d)}';
  if (_sameDay(d, DateTime(n.year, n.month, n.day + 1))) {
    return 'Tomorrow, ${_clockOf(d)}';
  }
  return '${_shortDayOf(d, n)}, ${_clockOf(d)}';
}

String _lowerDayWord(String label) => label.replaceFirstMapped(
  RegExp(r'^(Today|Tomorrow)'),
  (Match m) => m.group(0)!.toLowerCase(),
);

/// "Approve for today, 8:00 pm" — the web's `approveForChoice`.
String approveForChoice(DateTime at, {DateTime? now}) =>
    'Approve for ${_lowerDayWord(choiceLabel(at, now: now))}';

/// "Move it to tomorrow, 9:00 am" — the web's TimeSheet move label.
String moveToChoice(DateTime at, {DateTime? now}) =>
    'Move it to ${_lowerDayWord(choiceLabel(at, now: now))}';

/// The hours a post can be moved to: the planner's posting hours (the web's
/// post-state `CHOICE_HOURS`).
const List<int> choiceHours = <int>[9, 13, 18, 20];

/// The times "Pick a time" offers — the web's `timeChoices`: the next
/// [count] of 9:00 am, 1:00 pm, 6:00 pm and 8:00 pm on the account's clock,
/// over at most four days, each at least 15 minutes ahead (a task booked for
/// a moment already gone would publish at once — that is "Publish now").
List<DateTime> timeChoices({DateTime? now, int count = 6}) {
  final DateTime n = now ?? DateTime.now();
  final DateTime earliest = n.add(const Duration(minutes: 15));
  final DateTime today = AccountClock.nowWall(n);
  final List<DateTime> out = <DateTime>[];
  for (int day = 0; day < 4 && out.length < count; day++) {
    for (final int h in choiceHours) {
      final DateTime at = AccountClock.at(
        today.year,
        today.month,
        today.day + day,
        h,
      );
      if (!at.isBefore(earliest)) out.add(at);
      if (out.length >= count) break;
    }
  }
  return out;
}

/// What a failed write says: the server's own message, as the web shows
/// `error.message`, else [fallback].
String failureText(Object error, String fallback) {
  final Object? inner = error is DioException ? error.error : error;
  if (inner is Failure) {
    final String? message = inner.message?.trim();
    if (message != null && message.isNotEmpty) return message;
  }
  return fallback;
}

/// Monday, Wednesday … for "Wednesday’s post".
String weekdayLong(DateTime? at) =>
    at == null ? '' : _weekdaysLong[AccountClock.wall(at).weekday - 1];

/// The tile's date: when it went out, when it goes out, else when written.
String tileDate(LibraryPost post) {
  if (post.status == PostLibraryStatus.published) {
    return tileDay(post.publishedAt ?? post.createdAt);
  }
  return tileDay(post.scheduledFor ?? post.createdAt);
}

bool isScheduledStatus(PostLibraryStatus s) =>
    s == PostLibraryStatus.approved || s == PostLibraryStatus.scheduled;

/// Approved, with a time still ahead.
bool isUpcoming(LibraryPost post, {DateTime? now}) =>
    isScheduledStatus(post.status) &&
    (post.scheduledFor?.isAfter(now ?? DateTime.now()) ?? false);

/// The web shows Approve on a tile for anything not published or approved.
bool needsApprove(LibraryPost post) =>
    post.status != PostLibraryStatus.published &&
    post.status != PostLibraryStatus.approved;

String statusLabel(PostLibraryStatus s) => switch (s) {
  PostLibraryStatus.published => 'Published',
  PostLibraryStatus.pendingApproval => 'Needs approval',
  PostLibraryStatus.approved || PostLibraryStatus.scheduled => 'Scheduled',
  PostLibraryStatus.draft => 'Draft',
  PostLibraryStatus.rejected => 'Rejected',
  PostLibraryStatus.failed => 'Did not publish',
};

String _thousands(int n) {
  final String s = n.toString();
  if (s.length <= 3) return s;
  // en-IN grouping: last three, then pairs.
  final String last = s.substring(s.length - 3);
  String rest = s.substring(0, s.length - 3);
  final List<String> parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$last';
}

/// The figure under a tile: impressions on a published post (never
/// reactions — the list does not carry them), the time on a scheduled one.
String? tileFigure(LibraryPost post, {required bool withStatus}) {
  if (post.status == PostLibraryStatus.published) {
    final int n = post.metrics?.impressions ?? 0;
    if (n > 0) {
      return '${_thousands(n)} ${n == 1 ? 'impression' : 'impressions'}';
    }
    return withStatus ? 'Published' : null;
  }
  if (isScheduledStatus(post.status)) {
    if (isUpcoming(post)) return 'Scheduled · ${clock(post.scheduledFor)}';
    return post.status == PostLibraryStatus.approved
        ? 'Approved'
        : statusLabel(post.status);
  }
  return withStatus ? statusLabel(post.status) : null;
}

/// "Story post", "Poll", "Post".
String postKind(LibraryPost post) {
  final String label = tileText(post).label;
  if (label == 'Post' || label == 'Poll' || label == 'Carousel') return label;
  return '$label post';
}

/// "Wed 25 · Story post".
String postKicker(LibraryPost post) {
  final DateTime day = post.status == PostLibraryStatus.published
      ? (post.publishedAt ?? post.createdAt)
      : (post.scheduledFor ?? post.createdAt);
  final String d = shortDay(day);
  return d.isEmpty ? postKind(post) : '$d · ${postKind(post)}';
}

/// Which state a post is in — the web's `postState` (components/posts/
/// post-state.ts).
enum PostState {
  /// Waiting for the user's OK, its time still ahead (or none set).
  needs,

  /// Waiting for the user's OK, and its time has gone.
  passed,

  /// Approved, going out on its own at a time still ahead.
  scheduled,

  /// Approved, its time reached — the publish task runs it.
  going,

  /// Approved, but nothing will publish it: no time, or one older than the
  /// publish sweep looks back (45 days).
  unscheduled,
  published,
  failed,
  rejected,
}

PostState postStateOf(LibraryPost post, {DateTime? now}) {
  final DateTime n = now ?? DateTime.now();
  final DateTime? at = post.scheduledFor;
  switch (post.status) {
    case PostLibraryStatus.pendingApproval:
    case PostLibraryStatus.draft:
      return at != null && !at.isAfter(n) ? PostState.passed : PostState.needs;
    case PostLibraryStatus.approved:
    case PostLibraryStatus.scheduled:
      if (at == null || at.isBefore(n.subtract(const Duration(days: 45)))) {
        return PostState.unscheduled;
      }
      return at.isAfter(n) ? PostState.scheduled : PostState.going;
    case PostLibraryStatus.published:
      return PostState.published;
    case PostLibraryStatus.failed:
      return PostState.failed;
    case PostLibraryStatus.rejected:
      return PostState.rejected;
  }
}

/// "Goes out at 6:00 pm." today, "… at 6:00 pm tomorrow.", "Goes out Thu 26
/// at 6:00 pm." — the web post page's `goesOut`.
String goesOut(DateTime at, {DateTime? now}) {
  final String w = whenPhrase(at, now: now);
  if (w.endsWith(' today')) return 'Goes out at ${clock(at)}.';
  if (w.endsWith(' tomorrow')) return 'Goes out at ${clock(at)} tomorrow.';
  return 'Goes out ${shortDay(at, now: now)} at ${clock(at)}.';
}

/// The line under the post page's title — the web's `metaLine`: when it was
/// written (and by whom, and for which planned day), then what it waits for.
String postMetaLine(LibraryPost post, {DateTime? now}) {
  final DateTime n = now ?? DateTime.now();
  final List<String> parts = <String>[];
  final String written = shortDay(post.createdAt, now: n);
  final String planned = post.plannedSlot != null && post.scheduledFor != null
      ? ' for your planned ${weekdayLong(post.scheduledFor)}'
      : '';
  if (written.isNotEmpty) {
    parts.add(
      '${post.aiWritten ? 'Written by Plexa' : 'Written'} on $written$planned.',
    );
  }
  final DateTime? at = post.scheduledFor;
  switch (postStateOf(post, now: n)) {
    case PostState.needs:
      parts.add(
        at != null
            ? 'Planned for ${whenPhrase(at, now: n)}. It won\u2019t go out until you approve.'
            : 'It has no time yet. It won\u2019t go out until you approve it for one.',
      );
    case PostState.passed:
      parts.add(
        'It was planned for ${whenPhrase(at, now: n)} and wasn\u2019t approved in time.',
      );
    case PostState.scheduled:
      parts.add('Approved. It goes out at ${whenPhrase(at, now: n)}.');
    case PostState.going:
      parts.add('Approved. It goes out shortly.');
    case PostState.unscheduled:
      parts.add(
        at != null
            ? 'Approved for ${whenPhrase(at, now: n)}, which is long past, so it won\u2019t go out. Pick a time for it.'
            : 'Approved, but it has no time, so it won\u2019t go out. Pick a time for it.',
      );
    case PostState.published:
      if (post.publishedAt != null) {
        parts.add(
          'Published ${shortDay(post.publishedAt, now: n)} at ${clock(post.publishedAt)}.',
        );
      }
    case PostState.rejected:
      parts.add('It was turned down. Edit it, or approve it for a time.');
    case PostState.failed:
      break;
  }
  return parts.join(' ');
}

/// The status chip's words and dot.
({String label, int dot}) stateChip(LibraryPost post, {DateTime? now}) {
  final DateTime n = now ?? DateTime.now();
  final DateTime? at = post.scheduledFor;
  switch (post.status) {
    case PostLibraryStatus.pendingApproval:
      return (label: 'Needs your approval', dot: PostDots.waiting);
    case PostLibraryStatus.draft:
      return (label: 'Draft', dot: PostDots.waiting);
    case PostLibraryStatus.approved:
    case PostLibraryStatus.scheduled:
      if (at == null || at.isBefore(n.subtract(const Duration(days: 45)))) {
        return (label: 'Approved · no time', dot: PostDots.waiting);
      }
      return at.isAfter(n)
          ? (label: 'Scheduled · ${whenPhrase(at, now: n)}', dot: PostDots.live)
          : (label: 'Approved', dot: PostDots.live);
    case PostLibraryStatus.published:
      return (
        label: post.publishedAt != null
            ? 'Published · ${clock(post.publishedAt)}'
            : 'Published',
        dot: PostDots.live,
      );
    case PostLibraryStatus.failed:
      return (
        label: post.failure?.kind == 'held' ? 'Held' : 'Didn\u2019t go out',
        dot: PostDots.stopped,
      );
    case PostLibraryStatus.rejected:
      return (label: 'Rejected', dot: PostDots.stopped);
  }
}

String _lowerFirst(String s) =>
    s.isEmpty ? s : '${s[0].toLowerCase()}${s.substring(1)}';

/// A failed post's words: `why` heads the "Why" box, `line` is the one-line
/// reason, `when` is "Fri 13 at 6:00 pm. Nothing was posted.".
({String why, String line, String? when}) failureWords(PostFailure f) {
  final DateTime? at = f.at;
  final String atClock = clock(at);
  final String? when = at == null
      ? null
      : '${shortDay(at)} at $atClock. Nothing was posted.';
  switch (f.kind) {
    case 'held':
      final String rule = f.notes.isEmpty
          ? ''
          : _lowerFirst(f.notes.first.replaceAll(RegExp(r'[.!?]+$'), ''));
      final String tail = rule.isEmpty ? '.' : ': $rule.';
      final String line =
          '${at != null ? 'Held at $atClock · ' : ''}it still breaks a writing rule$tail';
      return (
        why: 'It still breaks a writing rule$tail',
        line: '${line[0].toUpperCase()}${line.substring(1)}',
        when: when,
      );
    case 'reconnect':
      if (f.noAccount) {
        return (
          why: 'Couldn\u2019t publish · no LinkedIn account was connected.',
          line:
              'No LinkedIn account was connected${at != null ? ' at $atClock' : ''}. Nothing was posted.',
          when: when,
        );
      }
      return (
        why: 'Couldn\u2019t publish · your LinkedIn connection expired.',
        line:
            'Your LinkedIn connection expired${at != null ? ' before $atClock' : ''}. Nothing was posted.',
        when: when,
      );
    case 'refused':
      return (
        why: 'LinkedIn refused it.',
        line:
            'LinkedIn refused it${at != null ? ' at $atClock' : ''}. Nothing was posted.',
        when: when,
      );
    default:
      return (
        why: 'It couldn\u2019t be published.',
        line:
            'It couldn\u2019t be published${at != null ? ' at $atClock' : ''}. Nothing was posted.',
        when: when,
      );
  }
}

/// A Substance Bank kind as a word: "Project", "Story".
String materialKind(String kind) {
  final String k = kind.trim().replaceAll(RegExp(r'[-_]+'), ' ');
  return k.isEmpty ? 'Note' : '${k[0].toUpperCase()}${k.substring(1)}';
}

/// The material's line, kept short.
String materialTitle(String text, {int max = 80}) {
  final String t = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.length > max ? '${t.substring(0, max).trimRight()}…' : t;
}

/// "added 2 Nov", or "added 2 Nov 2025".
String addedOn(DateTime? at) {
  if (at == null) return '';
  final DateTime d = AccountClock.wall(at);
  final bool thisYear = d.year == AccountClock.nowWall().year;
  return 'added ${d.day} ${_months[d.month - 1]}${thisYear ? '' : ' ${d.year}'}';
}

/// The empty line of each tab (the web's `EMPTY`).
const Map<String, String> emptyWords = <String, String>{
  'published': 'Nothing published yet.',
  'scheduled':
      'Nothing scheduled. An approved post goes out on its own at its time.',
  'drafts': 'No drafts.',
  'approval': 'Nothing waiting for your approval.',
  'failed':
      'Every post went out. A post that doesn\u2019t go out waits here with its reason.',
  'rejected': 'No rejected posts.',
  'all': 'No posts yet.',
};
