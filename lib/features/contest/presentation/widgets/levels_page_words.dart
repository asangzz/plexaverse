/// The levels page's own words and small rules, as the web's
/// `components/contest/path/{words,dates,DayNotices,NodeCard,LevelChain}.tsx`
/// and `lib/levels-copy.ts` (`LEVELS_PAGE`) say them (the Landing-style
/// boards: LandingMain, LandingLevelsWeek, LandingLevelsAllDone,
/// LandingLevelsStates1, LandingLevelsSkips).
///
/// Presentation only: every figure comes from the server's path or overview,
/// and nothing here decides what a level pays or whether it is open.
library;

import '../../domain/contest_dates.dart';
import '../../domain/contest_repository.dart';
import '../../domain/contest_words.dart';
import '../../domain/levels_words.dart';

/// The page's headline on the Today and This week views.
const String kLevelsHeadline = 'Just 15 minutes every day.';

/// The headline once every level today is done (LandingLevelsAllDone).
const String kAllDoneHeadline = 'All done for today.';

/// The two views, as the web's tabs name them.
const String kTodayTab = 'Today';
const String kWeekTab = 'This week';

/// The tabs as a group, to a screen reader.
const String kViewsLabel = 'Show the levels for';

/// Today's lane and its list, to a screen reader.
const String kTodayLaneLabel = 'Today’s levels';
const String kTodayListLabel = 'Today’s levels, in order';
const String kWeekLaneLabel = 'This week’s levels';

/// Today has no levels on its path (the server sent an empty day).
const String kNoLevelsToday = 'No levels on today’s path.';

/// The overview said running and the path disagrees: the day turned over
/// between the two reads.
const String kWeekNotReady =
    'This week’s levels are not ready yet. Refresh in a moment.';

/// The figures panel's labels.
const String kStatStreak = 'days in a row';
const String kStatXp = 'XP this round';
const String kStatLevelsToday = 'levels done today';
const String kStatRank = 'your place';

/// The week trophy's count, said in words: "4 of 7 days’ lessons finished".
String trophyDaysSpoken(int done, int required) =>
    '$done of $required days’ lessons finished this week';

/// The weekday names, Sunday first (the path's own count).
const List<String> kWeekdayLong = <String>[
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

const List<String> _monthShort = <String>[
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

String _weekdayShortOf(int weekday) =>
    weekday >= 0 && weekday < 7 ? kWeekdayShort[weekday] : '';

String _weekdayLongOf(int weekday) =>
    weekday >= 0 && weekday < 7 ? kWeekdayLong[weekday] : '';

/// "Sat 28 Nov" for a day key; empty for a key that names no day.
String weekdayDayMonth(String? key) {
  final DateTime? d = dayKeyDate(key);
  if (d == null) return '';
  return '${kWeekdayShort[d.weekday % 7]} ${d.day} ${_monthShort[d.month - 1]}';
}

/// [key] moved by [days] calendar days; null for a key that names no day.
String? addDaysToKey(String? key, int days) {
  final DateTime? d = dayKeyDate(key);
  if (d == null) return null;
  final DateTime moved = d.add(Duration(days: days));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${moved.year}-${two(moved.month)}-${two(moved.day)}';
}

/// "7:42 pm" — the phone's own clock, as the web's `clockTime` writes it.
String clockTime(DateTime at) {
  final DateTime t = at.toLocal();
  final int h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final String m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'am' : 'pm'}';
}

/// "Wed · Day 17" — a day as a card's kicker names it.
String chainDayName(PathDay day) =>
    '${_weekdayShortOf(day.weekday)} · Day ${day.dayNumber}';

/// The divider over a day in the week view: "Wed · Day 17 · Today".
String dividerText(PathDay day) => <String>[
  _weekdayShortOf(day.weekday),
  'Day ${day.dayNumber}',
  if (day.isToday) 'Today',
].join(' · ');

/// The divider, to a screen reader: "Wednesday, day 17, today".
String dividerSpoken(PathDay day) =>
    '${_weekdayLongOf(day.weekday)}, day ${day.dayNumber}'
    '${day.isToday ? ', today' : ''}';

// ── Counting a day (lib/levels-finished.ts countDayLevels) ──────────────────

/// Outside the day's order: the follow level and the open-all-week Sunday
/// levels (`isOutsideGate`). They are not the day's own count.
bool isOutsideGate(PathNode node) =>
    node.kind.isOutsideGate || node.openAllWeek;

/// Today's levels finished of offered, the roadmap's rule; null when the day
/// offers none.
({int done, int offered})? countDayLevels(List<PathNode> nodes) {
  final List<PathNode> counted = <PathNode>[
    for (final PathNode n in nodes)
      if (!isOutsideGate(n) && n.state != PathNodeState.unavailable) n,
  ];
  if (counted.isEmpty) return null;
  return (
    done: counted.where((PathNode n) => isFinished(n.state)).length,
    offered: counted.length,
  );
}

/// Every level today offers is done (LandingLevelsAllDone); null otherwise.
({int done, int offered})? isDayDone(PathDay? today) {
  if (today == null) return null;
  // The day chest is outside the count, but the day is not done while it
  // waits to be collected. A paused chest cannot be, so it holds nothing.
  for (final PathNode n in today.nodes) {
    if (n.isDayChest &&
        n.state != PathNodeState.done &&
        n.state != PathNodeState.unavailable) {
      return null;
    }
  }
  final ({int done, int offered})? count = countDayLevels(today.nodes);
  if (count == null || count.offered <= 0) return null;
  return count.done >= count.offered ? count : null;
}

/// "Wed 25 Nov · 7 of 7 levels · 17 days in a row".
String dayDoneLine(
  PathDay today,
  ({int done, int offered}) count, {
  int? streak,
}) => <String>[
  weekdayDayMonth(today.dayKey),
  '${count.done} of ${count.offered} levels',
  if (streak != null && streak > 0)
    plural(streak, 'day in a row', 'days in a row'),
].where((String s) => s.isNotEmpty).join(' · ');

/// The day before today, when its lesson was missed and the learner was
/// already in the round that day. Null otherwise.
PathDay? missedYesterday(ContestPath? path) {
  final List<PathDay> days = path?.days ?? const <PathDay>[];
  final int i = days.indexWhere((PathDay d) => d.isToday);
  if (i <= 0) return null;
  final PathDay day = days[i - 1];
  // A day before the learner was entered was never theirs to play.
  final String? joined = path?.joinDayKey;
  if (joined != null && day.dayKey.compareTo(joined) < 0) return null;
  return lessonPartsOf(day).any((PathNode p) => p.state == PathNodeState.missed)
      ? day
      : null;
}

// ── A level, in words (LevelChain.tsx) ──────────────────────────────────────

/// The states the disc alone cannot say, said in the label's kicker.
const Set<PathNodeState> _saidInKicker = <PathNodeState>{
  PathNodeState.missed,
  PathNodeState.pending,
  PathNodeState.rejected,
  PathNodeState.revoked,
  PathNodeState.unavailable,
  PathNodeState.skipped,
};

/// The kicker over a level's name: "Level 3", the XP it pays, and any state
/// the disc alone cannot say.
({String level, String? xp, String? state}) kickerParts(
  PathNode node,
  int level,
) => (
  level: 'Level $level',
  xp: node.points > 0 ? '+${formatCount(node.points)} XP' : null,
  state: _saidInKicker.contains(node.state) ? nodeStateWord(node) : null,
);

/// The disc's name, as the boards word it: "Wed, day 17: Level 2, Add
/// Wednesday’s image, locked. Unlocks after Write Wednesday’s post".
String levelAriaLabel(
  PathNode node,
  int level, {
  PathDay? day,
  required bool current,
  required bool future,
  required bool week,
}) {
  final String prefix = week && day != null
      ? '${_weekdayShortOf(day.weekday)}, day ${day.dayNumber}: '
      : '';
  final String pays = node.points > 0
      ? ', plus ${formatCount(node.points)} XP'
      : '';
  final String? detail = node.detail;
  String tail = '';
  if (current) {
    tail = node.started ? '. Continue' : '. Start';
  } else if (future && node.state == PathNodeState.locked && day != null) {
    tail = '. Opens on ${_weekdayLongOf(day.weekday)}';
  } else if (isDayPassed(node)) {
    final String? reason = dayPassedReason(node);
    tail = reason == null ? '' : '. $reason';
  } else if (node.state == PathNodeState.locked &&
      detail != null &&
      detail.startsWith('Unlocks after ')) {
    tail = '. $detail';
  } else if (detail != null &&
      detail.isNotEmpty &&
      (node.state == PathNodeState.rejected ||
          node.state == PathNodeState.revoked ||
          node.state == PathNodeState.unavailable ||
          node.state == PathNodeState.skipped)) {
    tail = '. $detail';
  }
  return '${prefix}Level $level, ${levelName(node)}$pays, '
      '${nodeStateWord(node).toLowerCase()}$tail';
}

/// What kind of thing a level is, in its card's kicker — the web's
/// `KIND_WORD` (a set-up level is simply "Planner").
String cardKindWord(PathNodeKind kind) =>
    kind == PathNodeKind.planWeek ? 'Planner' : kindWord(kind);

/// The trophy's second line: what it asks, or what came of it.
String trophyName(WeekReward? reward) {
  final WeekTrophy t = weekTrophy(reward);
  if (t.open) return 'Every lesson finished';
  if (t.missed) return 'A day’s lesson was missed';
  return 'Finish every lesson';
}

/// The trophy, to a screen reader: "Week trophy, plus 500 XP, not earned
/// yet. Finish every day’s lesson this week."
String trophySpoken(WeekReward? reward) {
  final WeekTrophy t = weekTrophy(reward);
  final String label = t.label
      .replaceAll(' · ', ', ')
      .replaceAll('+', 'plus ')
      .replaceAll('−', 'minus ');
  if (t.open) return '$label. Earned.';
  if (t.missed) return '$label.';
  return '$label, not earned yet. Finish every day’s lesson this week.';
}

/// What a skip costs, said before the learner confirms it (LandingLevelsSkips;
/// the web's `skipConsequences`).
List<String> skipConsequences(PathNode node, {int? streak}) {
  if (node.kind == PathNodeKind.lesson) {
    final int? part = node.part?.index;
    return <String>[
      streak != null && streak > 0
          ? 'To keep your ${formatCount(streak)} '
                '${streak == 1 ? 'day' : 'days'} in a row, finish every '
                'lesson part today.'
          : 'Your days in a row need every lesson part today.',
      '${part != null ? 'Lesson part $part' : 'It'} stays open until the day '
          'ends. Its XP counts only if you come back to it.',
    ];
  }
  if (node.kind == PathNodeKind.planWeek) {
    final bool image = node.setup?.step == SetupStep.image;
    return <String>[
      '${image ? 'Adding the image' : 'Writing the post'} pays no XP, so '
          'skipping it costs none.',
      'It stays open until the day ends, and the '
          '${image ? 'image can still be added' : 'post can still be written'} '
          'in the Planner.',
    ];
  }
  final List<String> lines = <String>[];
  if (node.claim != null) {
    if (node.points > 0) {
      lines.add(
        'It pays ${formatCount(node.points)} XP once your link is approved.',
      );
    }
    lines.add(
      'You can still share the link later this week from the week '
      'card.',
    );
  } else if (node.kind == PathNodeKind.feedComments) {
    lines.add(
      'Each comment you share today pays its XP as it lands. Comments count '
      'only today.',
    );
  } else if (node.points > 0) {
    lines.add(
      'It pays ${formatCount(node.points)} XP only if you finish it today.',
    );
  }
  lines
    ..add('Your days in a row do not depend on it.')
    ..add('Skipped, it still counts as not done in your consistency.');
  return lines;
}

/// The free days' card's heading (LandingLevelsPaused).
String freeDaysHeading(int left) => left <= 1
    ? 'Your free days of XP end within a day.'
    : 'Your free days of XP end in ${formatCount(left)} days.';

/// The levels page keeps these words in [levels_words]: re-exported here so
/// the page reads one module.
const String kRulesRowTitle = kLevelsRulesTitle;

String _listOf(List<String> names) {
  if (names.length <= 1) return names.join();
  return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
}

/// The trophy card's second line: what is left to earn the week trophy.
/// Null when there is nothing to say.
String? trophyRemainingLine(WeekReward? reward, List<PathDay> days) {
  if (reward == null) return null;
  final WeekTrophy t = weekTrophy(reward);
  if (t.open) return 'Every lesson this week is finished.';
  if (t.missed) {
    return 'A day’s lesson was missed, so this week’s trophy is closed.';
  }
  final int at = days.indexWhere((PathDay d) => d.isToday);
  if (at < 0) return null;
  final PathDay today = days[at];
  final bool todayOpen =
      lessonPartsOf(today).isNotEmpty && !isLessonDone(today);
  final List<String> later = <String>[
    for (final PathDay d in days.sublist(at + 1))
      if (lessonPartsOf(d).isNotEmpty && !isLessonDone(d))
        '${_weekdayLongOf(d.weekday)}’s',
  ];
  if (todayOpen) {
    return later.isNotEmpty
        ? 'Finish today’s lesson, then ${_listOf(later)}.'
        : 'Finish today’s lesson.';
  }
  if (later.isNotEmpty) {
    return 'Finish ${_listOf(later)} '
        '${later.length == 1 ? 'lesson' : 'lessons'}.';
  }
  return null;
}

/// A failure, in words (the web's `failureLine`): the server's sentence
/// when it refused, else "Check your connection."
String failureLine(Object? error) {
  final String m = error is ContestRefusal ? error.message.trim() : '';
  if (m.isEmpty) return 'Check your connection.';
  return RegExp(r'[.!?]$').hasMatch(m) ? m : '$m.';
}
