import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The account's clock — the web's `lib/day-key.ts` (`wallClockIn`,
/// `dayKeyIn`, `timeKeyIn`, `atUserDateTime`).
///
/// Posts, Calendar and Write show and set times on the zone the account
/// keeps (`UserPreferences.timezone`), not the phone's: a post set for 9:00
/// in Kolkata reads 9:00 on a phone that is in London this week, and a time
/// picked there is Kolkata's 9:00. A blank or unknown zone falls back to the
/// device's clock, exactly as the web does.
///
/// The zone is set once per account by the app root (`syncAccountZone`)
/// from the preferences, so the many pure formatting helpers keep their
/// signatures. Tests that never set it read the device's clock, as before.
abstract final class AccountClock {
  static String? _zone;
  static tz.Location? _location;
  static bool _dbReady = false;

  /// The account's IANA zone, or null for the device's clock.
  static String? get zone => _zone;

  /// Sets the account's zone. A blank or unknown name means the device's clock.
  static void setZone(String? name) {
    final String? trimmed = name?.trim();
    if (trimmed == _zone) return;
    _zone = trimmed == null || trimmed.isEmpty ? null : trimmed;
    _location = _zone == null ? null : _locate(_zone!);
  }

  static tz.Location? _locate(String name) {
    if (!_dbReady) {
      tzdata.initializeTimeZones();
      _dbReady = true;
    }
    try {
      return tz.getLocation(name);
    } on Object {
      return null;
    }
  }

  /// The instant's wall clock in the account's zone, as a plain (local-kind)
  /// [DateTime] whose year … minute ARE that zone's — for formatting and for
  /// grouping by day. Never compare it with an instant.
  static DateTime wall(DateTime instant) {
    final tz.Location? loc = _location;
    if (loc == null) return instant.toLocal();
    final tz.TZDateTime t = tz.TZDateTime.from(instant, loc);
    return DateTime(
      t.year,
      t.month,
      t.day,
      t.hour,
      t.minute,
      t.second,
      t.millisecond,
    );
  }

  /// Now, on the account's clock (see [wall]).
  static DateTime nowWall([DateTime? now]) => wall(now ?? DateTime.now());

  /// The real instant of a day and time picked on the account's clock
  /// (`atUserDateTime`). The result is a UTC [DateTime] when a zone is set,
  /// the device's local one otherwise.
  static DateTime at(
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
  ]) {
    final tz.Location? loc = _location;
    if (loc == null) return DateTime(year, month, day, hour, minute);
    return tz.TZDateTime(loc, year, month, day, hour, minute).toUtc();
  }

  /// The [wall] value read back as an instant — [at] with its fields.
  static DateTime fromWall(DateTime wall) =>
      at(wall.year, wall.month, wall.day, wall.hour, wall.minute);

  /// "Times are in Kolkata time, as in your settings." — only when the
  /// account's zone is not the phone's (the web's `zoneNote`), so a traveller
  /// knows which clock they pick on. The phone's zone NAME is not readable
  /// without another package, so "not the phone's" is judged by the offset
  /// now.
  static String? note([DateTime? now]) {
    final tz.Location? loc = _location;
    final String? name = _zone;
    if (loc == null || name == null) return null;
    final DateTime n = now ?? DateTime.now();
    if (tz.TZDateTime.from(n, loc).timeZoneOffset ==
        n.toLocal().timeZoneOffset) {
      return null;
    }
    final String city = name.split('/').last.replaceAll('_', ' ');
    return 'Times are in $city time, as in your settings.';
  }
}
