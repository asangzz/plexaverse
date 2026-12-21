import 'contest_words.dart';

/// The round's scoring rules the lesson's screens say — the web's
/// `LessonRules` (lib/contest-lesson/lesson-screen.ts), read with
/// `GET /contest/lesson?rules=1`: what a right answer pays per band, a wrong
/// first try, the day credit and its streak bonus, the day chest, and the
/// round's timezone. Every field may be missing; a screen leaves out the
/// line a missing figure would carry, never a stand-in.
class LessonRules {
  const LessonRules({
    required this.contestId,
    this.byBand = const <String, int>{},
    this.wrongSet,
    this.wrongOwn,
    this.dayComplete,
    this.streakBonusPerDay,
    this.streakBonusCapDays,
    this.dayReward,
    this.timezone,
  });

  /// Null for anything that is not the server's object.
  static LessonRules? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final Object? id = json['contestId'];
    if (id is! String || id.isEmpty) return null;
    int? n(Object? v) => v is num ? v.toInt() : null;
    final Object? bands = json['byBand'];
    return LessonRules(
      contestId: id,
      byBand: <String, int>{
        if (bands is Map<String, dynamic>)
          for (final MapEntry<String, dynamic> e in bands.entries)
            if (e.value is num) e.key: (e.value as num).toInt(),
      },
      wrongSet: n(json['wrongSet']),
      wrongOwn: n(json['wrongOwn']),
      dayComplete: n(json['dayComplete']),
      streakBonusPerDay: n(json['streakBonusPerDay']),
      streakBonusCapDays: n(json['streakBonusCapDays']),
      dayReward: n(json['dayReward']),
      timezone: json['timezone'] is String ? json['timezone'] as String : null,
    );
  }

  final String contestId;

  /// What a right answer pays, per band (`A1`…`C2`).
  final Map<String, int> byBand;

  /// A wrong first try on a set question (≤ 0).
  final int? wrongSet;

  /// A wrong first try on a question written for the learner (≤ 0).
  final int? wrongOwn;
  final int? dayComplete;
  final int? streakBonusPerDay;
  final int? streakBonusCapDays;

  /// The "Day complete" chest; 0 turns it off.
  final int? dayReward;

  /// The round's IANA timezone: the lesson's day ends at its midnight.
  final String? timezone;
}

/// The short names of the zones a round runs in. Flutter has no IANA
/// abbreviations; a zone not listed reads as "the day ends", never a guess.
const Map<String, String> _zoneNames = <String, String>{
  'Asia/Kolkata': 'IST',
  'Asia/Calcutta': 'IST',
  'UTC': 'UTC',
  'Etc/UTC': 'UTC',
};

/// When the lesson's day ends, as the boards say it: "12:00 am IST". Null
/// with no zone, or one this build cannot name.
String? dayEndLabel(String? timezone) {
  final String? zone = timezone == null ? null : _zoneNames[timezone];
  return zone == null ? null : '12:00 am $zone';
}

/// "by 12:00 am IST" or, without the zone, "before the day ends".
String byDayEnd(String? timezone) {
  final String? at = dayEndLabel(timezone);
  return at == null ? 'before the day ends' : 'by $at';
}

/// "until 12:00 am IST" or "until the day ends".
String untilDayEnd(String? timezone) {
  final String? at = dayEndLabel(timezone);
  return at == null ? 'until the day ends' : 'until $at';
}

/// The web's `streakBonus`: the bonus stops growing at the cap.
int _streakBonus(LessonRules r, int streak) {
  final int cap = r.streakBonusCapDays ?? 0;
  final int days = streak < 0 ? 0 : (streak > cap ? cap : streak);
  return days * (r.streakBonusPerDay ?? 0);
}

/// What finishing today's lesson pays at the streak it makes.
int dayCreditFor(LessonRules r, int streakAfter) =>
    (r.dayComplete ?? 0) + _streakBonus(r, streakAfter);

/// The most finishing today's lesson can still add: the finishing bonus
/// while it can still be reached, and the day credit at the streak it
/// makes. Null when a rule is missing — the line is then left out.
int? finishUpTo(
  LessonRules? rules, {
  required ({int points, int minCorrect})? finishBonus,
  required int rightSoFar,
  required int left,
  required int streakAfter,
}) {
  if (rules == null ||
      rules.dayComplete == null ||
      rules.streakBonusPerDay == null ||
      rules.streakBonusCapDays == null) {
    return null;
  }
  final ({int points, int minCorrect})? b = finishBonus;
  final int bonus =
      b != null && b.points > 0 && rightSoFar + left >= b.minCorrect
      ? b.points
      : 0;
  return bonus + dayCreditFor(rules, streakAfter);
}

/// The "Lesson finished" row's line — "50, plus 10 for each of 17 days in a
/// row" — only when the rule at [streak] gives exactly what the ledger
/// [paid]; otherwise the plain "For finishing today’s lesson".
String dayCreditLine(LessonRules? rules, int paid, int? streak) {
  const String plain = 'For finishing today’s lesson';
  if (rules == null ||
      rules.dayComplete == null ||
      rules.streakBonusPerDay == null ||
      streak == null) {
    return plain;
  }
  final int complete = rules.dayComplete!;
  final int bonus = _streakBonus(rules, streak);
  if (complete + bonus != paid) return plain;
  if (bonus == 0) return '${formatCount(complete)} for finishing';
  final int cap = rules.streakBonusCapDays ?? streak;
  final int days = streak < cap ? streak : cap;
  return '${formatCount(complete)}, plus '
      '${formatCount(rules.streakBonusPerDay!)} for each of '
      '${formatCount(days)} ${days == 1 ? 'day' : 'days'} in a row';
}
