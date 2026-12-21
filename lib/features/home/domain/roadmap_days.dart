import 'package:freezed_annotation/freezed_annotation.dart';

part 'roadmap_days.freezed.dart';
part 'roadmap_days.g.dart';

/// The roadmap's "Mercury's days" sheet (LandingRoadmapPlanetDays) — a
/// mirror of the web's `lib/roadmap-days.ts`, read from
/// `GET /roadmap/days?behind=N`.
///
/// A RECORD, never a to-do list: how much of each day's levels was finished
/// and what else the product knows the learner did that day. A day opens
/// nothing; days ahead stay blank.

/// Two weeks back by default, 14 more per "Show earlier days", never past 90.
const int roadmapDaysSheetBehind = 13;
const int roadmapDaysSheetStep = 14;
const int roadmapDaysSheetMaxBehind = 90;

@freezed
abstract class RoadmapDayFigure with _$RoadmapDayFigure {
  const factory RoadmapDayFigure({
    @Default(0) int done,
    @Default(0) int offered,
    @Default(0) int percent,
  }) = _RoadmapDayFigure;

  factory RoadmapDayFigure.fromJson(Map<String, dynamic> json) =>
      _$RoadmapDayFigureFromJson(json);
}

@freezed
abstract class RoadmapDayRecord with _$RoadmapDayRecord {
  const factory RoadmapDayRecord({
    /// The journey day (1–1000).
    required int day,

    /// `YYYY-MM-DD` on the calendar the levels count on.
    @Default('') String dayKey,

    /// Null when the day has no figure — never drawn as 0%.
    RoadmapDayFigure? figure,

    /// Phrases, in the server's order ("post published", "logged 612 connections").
    @Default(<String>[]) List<String> notes,
  }) = _RoadmapDayRecord;

  factory RoadmapDayRecord.fromJson(Map<String, dynamic> json) =>
      _$RoadmapDayRecordFromJson(json);
}

@freezed
abstract class RoadmapDays with _$RoadmapDays {
  const factory RoadmapDays({
    required int today,
    @Default('') String todayKey,

    /// Oldest first, as the server sends them.
    @Default(<RoadmapDayRecord>[]) List<RoadmapDayRecord> days,
  }) = _RoadmapDays;

  factory RoadmapDays.fromJson(Map<String, dynamic> json) =>
      _$RoadmapDaysFromJson(json);
}

const List<String> _weekdays = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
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

DateTime? _keyDate(String dayKey) {
  final RegExpMatch? m = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})$',
  ).firstMatch(dayKey);
  if (m == null) return null;
  return DateTime.utc(
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    int.parse(m.group(3)!),
  );
}

/// "Thu 26 Nov" — spelt from the key, never shifted by a timezone.
String dayKeyShort(String dayKey) {
  final DateTime? d = _keyDate(dayKey);
  if (d == null) return dayKey;
  return '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
}

/// "Wed 25" — today's row, where "Today" already names it.
String dayKeyWeekdayDate(String dayKey) {
  final DateTime? d = _keyDate(dayKey);
  if (d == null) return dayKey;
  return '${_weekdays[d.weekday - 1]} ${d.day}';
}

/// "Days 66–81" (one day: "Day 81").
String daysRangeCaption(int first, int last) =>
    first == last ? 'Day $first' : 'Days $first–$last';

/// The notes as one line, first letter capitalised.
String dayNotesLine(List<String> notes) {
  final String line = notes.where((String n) => n.isNotEmpty).join(' · ');
  return line.isEmpty ? '' : line[0].toUpperCase() + line.substring(1);
}
