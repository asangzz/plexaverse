import 'dart:math' as math;

import '../../../../core/week/week_shape.dart';
import '../../domain/plan_slot.dart';
import '../../domain/post_formats.dart';

/// The Planner as the month at once — the web's
/// `components/planner/month/month-model.ts` (LandingPlanner, 30 Nov 2026),
/// ported rule for rule.
///
/// Pure: no widgets, no providers. The page reads the planner weeks that
/// overlap the month and this file turns them into what the board draws: the
/// month line, one tab per week, and one card per working day INSIDE the
/// month in calendar order, each with its state in the board's words — read
/// from the stored slot, never a sample value.
///
/// Week N starts on the Sunday (N − 1) weeks after the journey's first
/// Sunday ([anchor]). The web takes that Sunday from `roadmapStartedAt`; the
/// app takes it from the server's own `currentWeekNumber` and today
/// ([journeyAnchorFor]) — the same Sunday, and one read fewer.

const List<String> monthsLong = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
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

/// Indexed by `weekday % 7` (0 = Sunday), as the web's `getDay()`.
const List<String> _weekdaysShort = <String>[
  'Sun',
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
];

const List<String> _weekdaysLong = <String>[
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

/// Slot indices in calendar order: Sunday (slot 6) first.
const List<int> calendarOrder = <int>[6, 0, 1, 2, 3, 4, 5];

DateTime midnight(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Whole calendar days from [a] to [b].
int daysBetween(DateTime a, DateTime b) =>
    (midnight(b).difference(midnight(a)).inHours / 24).round();

/// The Sunday on or before [d].
DateTime sundayOnOrBefore(DateTime d) => addDays(midnight(d), -(d.weekday % 7));

/// Week 1's Sunday, from the week the server says is this one.
DateTime journeyAnchorFor({
  required int currentWeekNumber,
  required DateTime today,
}) => addDays(sundayOnOrBefore(today), -(currentWeekNumber - 1) * 7);

/// Week [weekNumber]'s dates in slot order (Mon … Sat, then Sun first of all:
/// index 6 is the week's first day).
List<DateTime> weekDatesFor(int weekNumber, DateTime anchor) {
  final DateTime sunday = addDays(anchor, (weekNumber - 1) * 7);
  return <DateTime>[for (int i = 0; i < 7; i++) addDays(sunday, (i + 1) % 7)];
}

/// The journey week a calendar day falls in (below 1 before the journey).
int weekNumberOf(DateTime date, DateTime anchor) =>
    (daysBetween(anchor, date) / 7).floor() + 1;

/// A calendar month. [month] is 1-based, as Dart's.
class PlannerMonth {
  const PlannerMonth(this.year, this.month);

  factory PlannerMonth.of(DateTime d) => PlannerMonth(d.year, d.month);

  final int year;
  final int month;

  PlannerMonth shift(int by) {
    final DateTime d = DateTime(year, month + by);
    return PlannerMonth(d.year, d.month);
  }

  DateTime get first => DateTime(year, month);
  DateTime get last => DateTime(year, month + 1, 0);

  bool contains(DateTime d) => d.year == year && d.month == month;

  String get name => monthsLong[month - 1];

  @override
  bool operator ==(Object other) =>
      other is PlannerMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => '$year-$month';
}

class MonthWeek {
  const MonthWeek({
    required this.weekNumber,
    required this.position,
    required this.dates,
  });

  final int weekNumber;

  /// 0-based place in the month: the tab "Week {position + 1}".
  final int position;

  /// Slot order (see [weekDatesFor]).
  final List<DateTime> dates;

  DateTime get sunday => dates[6];
  DateTime get saturday => dates[5];
}

/// The planner weeks that overlap [m], from week 1 on.
List<MonthWeek> monthWeeks(PlannerMonth m, DateTime anchor) {
  final int from = math.max(1, weekNumberOf(m.first, anchor));
  final int to = weekNumberOf(m.last, anchor);
  return <MonthWeek>[
    for (int w = from; w <= to; w++)
      MonthWeek(
        weekNumber: w,
        position: w - from,
        dates: weekDatesFor(w, anchor),
      ),
  ];
}

/// The month the page opens on: today's, unless a link named a week that
/// does not touch it — then that week's month (by its Wednesday).
PlannerMonth initialMonth(DateTime today, int? targetWeek, DateTime anchor) {
  final PlannerMonth here = PlannerMonth.of(today);
  if (targetWeek == null || targetWeek < 1) return here;
  if (monthWeeks(
    here,
    anchor,
  ).any((MonthWeek w) => w.weekNumber == targetWeek)) {
    return here;
  }
  return PlannerMonth.of(weekDatesFor(targetWeek, anchor)[2]);
}

// ─── Words ───────────────────────────────────────────────────────────────────

/// "Wed 16 Dec".
String dayMonth(DateTime d) =>
    '${_weekdaysShort[d.weekday % 7]} ${d.day} ${_monthsShort[d.month - 1]}';

/// "Wed 9".
String dayShort(DateTime d) => '${_weekdaysShort[d.weekday % 7]} ${d.day}';

/// "Wednesday".
String weekdayLong(DateTime d) => _weekdaysLong[d.weekday % 7];

/// "13–19 Dec" / "29 Nov–5 Dec".
String rangeLabel(DateTime a, DateTime b) =>
    a.month == b.month && a.year == b.year
    ? '${a.day}–${b.day} ${_monthsShort[b.month - 1]}'
    : '${a.day} ${_monthsShort[a.month - 1]}–${b.day} '
          '${_monthsShort[b.month - 1]}';

/// "13 to 19 December" — a tab's accessible name.
String rangeWords(DateTime a, DateTime b) =>
    a.month == b.month && a.year == b.year
    ? '${a.day} to ${b.day} ${monthsLong[b.month - 1]}'
    : '${a.day} ${monthsLong[a.month - 1]} to ${b.day} '
          '${monthsLong[b.month - 1]}';

/// The week's first and last day inside [m].
(DateTime, DateTime) clipToMonth(MonthWeek week, PlannerMonth m) => (
  week.sunday.isBefore(m.first) ? m.first : week.sunday,
  week.saturday.isAfter(m.last) ? m.last : week.saturday,
);

(int, int) _hhmm(String? preferredTime) {
  final List<String> parts = (preferredTime ?? '09:00').split(':');
  final int? h = int.tryParse(parts.first);
  final int? m = parts.length > 1 ? int.tryParse(parts[1]) : null;
  return (h ?? 9, m ?? 0);
}

/// "9:00".
String timeLabel(String? preferredTime) {
  final (int h, int m) = _hhmm(preferredTime);
  return '$h:${m.toString().padLeft(2, '0')}';
}

/// "Wed 16 Dec, 9:00" — a card's heading.
String dayTime(DateTime d, String? preferredTime) =>
    '${dayMonth(d)}, ${timeLabel(preferredTime)}';

/// The day at the user's posting time.
DateTime slotMoment(DateTime d, String? preferredTime) {
  final (int h, int m) = _hhmm(preferredTime);
  return DateTime(d.year, d.month, d.day, h, m);
}

/// "written today" / "written yesterday" / "written Wed 9 Dec".
String? writtenPhrase(DateTime? createdAt, DateTime now) {
  if (createdAt == null) return null;
  final DateTime d = createdAt.toLocal();
  final int ago = daysBetween(d, now);
  if (ago <= 0) return 'written today';
  if (ago == 1) return 'written yesterday';
  return 'written ${dayMonth(d)}';
}

/// An approved post's "goes out today" / "tomorrow" / "by itself".
String goesOutPhrase(DateTime date, DateTime now) {
  final int ahead = daysBetween(now, date);
  if (ahead == 0) return 'goes out today';
  if (ahead == 1) return 'goes out tomorrow';
  return 'goes out by itself';
}

// ─── The month's days ────────────────────────────────────────────────────────

enum MonthDayKind { post, article, videoScript }

class MonthDay {
  const MonthDay({
    required this.week,
    required this.slotIndex,
    required this.date,
    required this.kind,
    required this.slot,
    required this.plan,
  });

  final MonthWeek week;
  final int slotIndex;
  final DateTime date;
  final MonthDayKind kind;

  /// The stored day; null while its week has no plan yet.
  final PlanSlot? slot;
  final WeekPlan? plan;

  /// `weekNumber-slotIndex` — stable across reads.
  String get key => '${week.weekNumber}-$slotIndex';
}

MonthDayKind? _monthKind(DayKind k) => switch (k) {
  DayKind.post => MonthDayKind.post,
  DayKind.article => MonthDayKind.article,
  DayKind.videoScript => MonthDayKind.videoScript,
  DayKind.rest => null,
};

/// What a day of a week holds: the stored slot's kind, else the week shape's.
MonthDayKind? kindOfDay(WeekPlan? plan, int slotIndex) {
  if (plan != null) {
    final PlanSlot? slot = plan.posts.elementAtOrNull(slotIndex);
    return slot == null ? null : _monthKind(slot.kind);
  }
  return _monthKind(dayKindAt(slotIndex));
}

/// A week's working days in calendar order.
List<MonthDay> weekDays(MonthWeek week, WeekPlan? plan) => <MonthDay>[
  for (final int i in calendarOrder)
    if (kindOfDay(plan, i) case final MonthDayKind kind)
      MonthDay(
        week: week,
        slotIndex: i,
        date: week.dates[i],
        kind: kind,
        slot: plan?.posts.elementAtOrNull(i),
        plan: plan,
      ),
];

/// The month's cards: each week's working days inside [m].
List<MonthDay> monthDays(
  List<MonthWeek> weeks,
  Map<int, WeekPlan?> plans,
  PlannerMonth m,
) => <MonthDay>[
  for (final MonthWeek w in weeks)
    ...weekDays(
      w,
      plans[w.weekNumber],
    ).where((MonthDay d) => m.contains(d.date)),
];

/// "13 posts and 5 newsletters" (+ ", and N videos" for a legacy week).
String monthSummary(List<MonthDay> days) {
  final int posts = days
      .where((MonthDay d) => d.kind == MonthDayKind.post)
      .length;
  final int letters = days
      .where((MonthDay d) => d.kind == MonthDayKind.article)
      .length;
  final int videos = days
      .where((MonthDay d) => d.kind == MonthDayKind.videoScript)
      .length;
  final List<String> parts = <String>[
    '$posts post${posts == 1 ? '' : 's'}',
    '$letters newsletter${letters == 1 ? '' : 's'}',
    if (videos > 0) '$videos video${videos == 1 ? '' : 's'}',
  ];
  return parts.length == 2
      ? parts.join(' and ')
      : '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
}

// ─── A post day's state ──────────────────────────────────────────────────────

/// The card's main action (the web's `DayAction`).
enum DayAction { write, approve, publish, view }

enum MonthState {
  unplanned,
  noplan,
  planned,
  writing,
  imaging,
  ready,
  held,
  late,
  approved,
  posted,
  missed,
  failed,
}

class MonthStateResult {
  const MonthStateResult(this.state, this.action);

  final MonthState state;
  final DayAction? action;
}

/// The web's `postDayState` (day-card-state.ts), word for word.
MonthStateResult monthDayState(
  MonthDay day, {
  required int currentWeekNumber,
  required String? preferredTime,
  required DateTime now,
  bool working = false,
  bool imaging = false,
  bool held = false,
}) {
  final PlanSlot? slot = day.slot;
  if (slot == null) {
    return MonthStateResult(
      day.week.weekNumber < currentWeekNumber
          ? MonthState.noplan
          : MonthState.unplanned,
      null,
    );
  }
  final bool isCurrentWeek = day.week.weekNumber == currentWeekNumber;
  final bool isPastWeek = day.week.weekNumber < currentWeekNumber;
  final DateTime today = midnight(now);
  final DateTime slotDay = midnight(day.date);
  final bool isToday = slotDay == today;
  final bool isPast = slotDay.isBefore(today);
  final bool windowStillOpen = slotMoment(day.date, preferredTime).isAfter(now);
  final bool showPublish =
      isCurrentWeek && (isPast || (isToday && !windowStillOpen));
  final bool isGenerated =
      slot.status == SlotStatus.generated ||
      slot.status == SlotStatus.approved ||
      slot.status == SlotStatus.published;

  if (isPastWeek) {
    if (slot.status == SlotStatus.published) {
      return MonthStateResult(
        MonthState.posted,
        slot.hasPost ? DayAction.view : null,
      );
    }
    return MonthStateResult(
      slot.hasPost && isGenerated ? MonthState.failed : MonthState.missed,
      null,
    );
  }
  if (slot.status == SlotStatus.published) {
    return MonthStateResult(
      MonthState.posted,
      slot.hasPost ? DayAction.view : null,
    );
  }
  if (working || imaging || slot.status == SlotStatus.generating) {
    return MonthStateResult(
      imaging ? MonthState.imaging : MonthState.writing,
      null,
    );
  }
  if (!isGenerated) {
    return const MonthStateResult(MonthState.planned, DayAction.write);
  }

  final MonthState state = held
      ? MonthState.held
      : showPublish
      ? MonthState.late
      : slot.status == SlotStatus.approved
      ? MonthState.approved
      : MonthState.ready;
  if (showPublish && slot.hasPost) {
    return MonthStateResult(state, DayAction.publish);
  }
  if (slot.status == SlotStatus.generated && slot.hasPost) {
    return MonthStateResult(state, DayAction.approve);
  }
  return MonthStateResult(state, null);
}

bool isReadyToApprove(MonthStateResult r) =>
    r.state == MonthState.ready && r.action == DayAction.approve;

bool isApprovedOrOut(MonthState s) =>
    s == MonthState.approved || s == MonthState.posted;

/// "ready to approve", "held, fix it first" — a card's accessible state.
String stateWords(MonthState s) =>
    monthChipLabel(s).toLowerCase().replaceAll(' · ', ', ');

/// The chip's words for a state (the web's `MONTH_CHIP[state].label`).
String monthChipLabel(MonthState s) => switch (s) {
  MonthState.unplanned => 'Written in its week',
  MonthState.noplan => 'No plan',
  MonthState.planned => 'Not written yet',
  MonthState.writing => 'Writing…',
  MonthState.imaging => 'Image on its way',
  MonthState.ready => 'Ready to approve',
  MonthState.held => 'Held · fix it first',
  MonthState.late => 'Not posted yet',
  MonthState.approved => 'Approved',
  MonthState.posted => 'Posted',
  MonthState.missed => 'Not written',
  MonthState.failed => 'Didn’t go out',
};

/// How many fixes a written, waiting post's failing review lists (0 = none).
int reviewFixes(MonthDay day, MonthState state) {
  final PlanSlot? slot = day.slot;
  if (state != MonthState.ready || slot == null || !slot.isNewShape) return 0;
  final SlotReview? review = slot.review;
  if (review == null || review.ok) return 0;
  return review.errors.length;
}

// ─── How a day is written ────────────────────────────────────────────────────

/// The web's `IDEA_SOURCE_CHIP`.
const Map<String, String> ideaSourceChip = <String, String>{
  'audience_bank': 'For your readers',
  'story_this_week': 'This week’s story',
  'story_bank': 'From your stories',
  'experience': 'From your experience',
  'best_post': 'Like your best post',
  'structure': 'A proven structure',
};

const Map<String, String> _categoryLabel = <String, String>{
  'niche': 'Niche',
  'general': 'General',
  'productive': 'Productive',
  'light': 'Light',
};

const Map<String, String> _legacyFormatLabel = <String, String>{
  'text': 'Text only',
  'text_image': 'Text and image',
  'carousel': 'Carousel',
  'poll': 'Poll',
};

/// The format a day is written in: an open day still carrying the retired
/// news post's headlines is written in its rotation's own format (the web's
/// `retiredNewsFallback`, 3 Dec 2026).
PostFormatInfo? slotFormatOf(PlanSlot slot) {
  if (!slot.hasPost) {
    final Object? fallback = slot.rawNews?['fallback'];
    if (fallback is Map && fallback['formatId'] is String) {
      final String id = fallback['formatId'] as String;
      if (id != slot.formatId) return formatInfo(id);
    }
  }
  return slot.formatSpec;
}

/// The image kind of the format a day is written in — the retired news
/// post's fallback kind on an open day (the web's `slotImageKind`).
ImageKind? slotImageKindOf(PlanSlot slot) {
  if (!slot.hasPost) {
    final Object? fallback = slot.rawNews?['fallback'];
    if (fallback is Map && fallback['formatId'] is String) {
      final String id = fallback['formatId'] as String;
      if (id != slot.formatId) {
        return ImageKind.parse(switch (fallback['imageKind']) {
              final String k => k,
              _ => null,
            }) ??
            formatInfo(id)?.imageKind;
      }
    }
  }
  return slot.imageKind;
}

/// The week's story day (Wednesday): the one a story of the user's own
/// belongs on. The web's `isStoryDay`.
bool isStoryDay(PlanSlot? slot, int dayIndex) =>
    (PostRole.parse(slot?.rawRole) ?? roleForDay(dayIndex)) == PostRole.story;

/// "SLAY", "For readers", "Project breakdown" — how the day's post is written.
String roleAndFormat(MonthDay day) {
  final PlanSlot? slot = day.slot;
  if (slot == null) {
    return isStoryDay(null, day.slotIndex) ? 'SLAY' : 'For readers';
  }
  if (slot.isSlay) return slot.isForReaders ? 'For readers' : 'SLAY';
  final PostFormatInfo? f = slotFormatOf(slot);
  if (f != null) return f.name;
  if (slot.role != null) return '';
  return <String?>[
    _categoryLabel[slot.type],
    _legacyFormatLabel[slot.format],
  ].whereType<String>().join(' · ');
}

/// "Part 2 of Thursday’s newsletter" — a playbook day's place in its week.
String? partOfNewsletter(MonthDay day) {
  final List<MonthDay> all = weekDays(day.week, day.plan);
  final MonthDay? article = all
      .where((MonthDay d) => d.kind == MonthDayKind.article)
      .firstOrNull;
  if (article == null) return null;
  final List<MonthDay> posts = all
      .where((MonthDay d) => d.kind == MonthDayKind.post)
      .toList();
  final int n = posts.indexWhere((MonthDay d) => d.slotIndex == day.slotIndex);
  if (n < 0) return null;
  return 'Part ${n + 1} of ${weekdayLong(article.date)}’s newsletter';
}

/// The Saturday before a week: the day Plexa plans it.
DateTime planDay(MonthWeek week) => addDays(week.sunday, -1);

// ─── The newsletter's list ───────────────────────────────────────────────────

enum RowEmphasis { bold, plain, muted }

class WeekRow {
  const WeekRow({
    required this.day,
    required this.role,
    required this.status,
    required this.emphasis,
  });

  final MonthDay day;
  final String role;
  final String status;
  final RowEmphasis emphasis;

  WeekRow withStatus(String s, RowEmphasis e) =>
      WeekRow(day: day, role: role, status: s, emphasis: e);
}

(String, RowEmphasis) weekRowStatus(MonthStateResult r, MonthDay day) =>
    switch (r.state) {
      MonthState.posted => ('Posted', RowEmphasis.plain),
      MonthState.approved => ('Approved', RowEmphasis.plain),
      MonthState.ready => ('Ready', RowEmphasis.bold),
      MonthState.held => ('Held', RowEmphasis.bold),
      MonthState.late => ('Not posted', RowEmphasis.bold),
      MonthState.writing => ('Writing…', RowEmphasis.plain),
      MonthState.imaging => ('Image on its way', RowEmphasis.plain),
      MonthState.noplan => ('No plan', RowEmphasis.muted),
      MonthState.missed => ('Not written', RowEmphasis.muted),
      MonthState.failed => ('Didn’t go out', RowEmphasis.muted),
      MonthState.unplanned => ('Not planned yet', RowEmphasis.muted),
      MonthState.planned => (
        day.kind == MonthDayKind.videoScript ? 'To film' : 'To write',
        RowEmphasis.muted,
      ),
    };

/// "Post" (a legacy day: its type; a video: "Video").
String rowRole(MonthDay day) {
  if (day.kind == MonthDayKind.videoScript) return 'Video';
  final PlanSlot? slot = day.slot;
  if (slot == null || slot.isSlay || slot.role != null) return 'Post';
  return _categoryLabel[slot.type] ?? 'Post';
}

const List<String> numberWords = <String>[
  'no',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
];

// ─── The LinkedIn preview ────────────────────────────────────────────────────

const int _charsPerLine = 38;

/// The post's first lines as a 326px card shows them (the web's
/// `previewLines`): about three phone lines, cut at a word.
({String text, bool truncated}) previewLines(String text, {int maxLines = 3}) {
  final List<String> lines = text.replaceAll('\r', '').split('\n');
  final List<String> out = <String>[];
  int used = 0;
  for (final String line in lines) {
    final int cost = math.max(1, (line.length / _charsPerLine).ceil());
    if (used + cost <= maxLines) {
      out.add(line);
      used += cost;
      continue;
    }
    final int room = (maxLines - used) * _charsPerLine - 8;
    if (room > 12) {
      final String cut = line.substring(0, math.min(room, line.length));
      final int space = cut.lastIndexOf(' ');
      out.add((space > room * 0.5 ? cut.substring(0, space) : cut).trimRight());
    }
    return (text: out.join('\n').trimRight(), truncated: true);
  }
  return (text: out.join('\n').trimRight(), truncated: false);
}

/// The card's image: the slot's full image, else the post's (never an inline
/// `data:` poster), else the slot's preview — https only.
String? cardImageUrl(PlanSlot? slot, String? postImageUrl) {
  final String? fromPost =
      postImageUrl != null && !postImageUrl.startsWith('data:')
      ? postImageUrl
      : null;
  for (final String? url in <String?>[
    slot?.fullImageUrl,
    fromPost,
    slot?.previewImageUrl,
  ]) {
    if (url != null && url.startsWith('https://')) return url;
  }
  return null;
}

// ─── The week tabs' lens ─────────────────────────────────────────────────────

/// Where each week's first card sits when it leads the row, in card steps —
/// clamped to how far the row can scroll, and spread out when the last weeks
/// cannot reach the left edge, so every week keeps its own place.
List<double> weekAnchors(List<int> firstCardIndex, double maxIndex) {
  final double max = math.max(0, maxIndex);
  final List<double> a = <double>[
    for (final int i in firstCardIndex)
      math.min(math.max(0, i).toDouble(), max),
  ];
  int j = -1;
  for (int k = 1; k < firstCardIndex.length; k++) {
    if (firstCardIndex[k] >= max) {
      j = k;
      break;
    }
  }
  if (j > 0 && j < a.length - 1) {
    final double from = a[j - 1];
    final int n = a.length - j;
    for (int t = j; t < a.length; t++) {
      a[t] = from + ((max - from) * (t - j + 1)) / n;
    }
  }
  return a;
}

/// The lens's place (0 = the first tab) for a scroll of [f] card steps: it
/// holds on a week while its cards lead and glides to the next during the
/// last step before that week's first card.
double lensPosition(double f, List<double> anchors) {
  if (anchors.length <= 1 || f <= anchors.first) return 0;
  for (int k = 0; k < anchors.length - 1; k++) {
    final double next = anchors[k + 1];
    if (f < next) {
      final double glideFrom = math.max(anchors[k], next - 1);
      if (f <= glideFrom || next <= glideFrom) return k.toDouble();
      return k + (f - glideFrom) / (next - glideFrom);
    }
  }
  return (anchors.length - 1).toDouble();
}

// ─── The newsletter ──────────────────────────────────────────────────────────

/// An article's words, as the card and its page count them.
int wordCount(String text) => RegExp(r'\S+').allMatches(text).length;

/// "1,380".
String thousands(int n) {
  final String s = '$n';
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}
