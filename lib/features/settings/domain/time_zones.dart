import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Settings → App → Time zone: the zones a user can pick, and how a zone is
/// named — the web's `TimezoneField` and `timezoneLabel`
/// (components/settings/shell/nav.ts).

bool _ready = false;

/// Every IANA zone the app's database knows, sorted, with [saved] first when
/// it is not among them (the web's `useZones`). Region zones only: the
/// database's bare aliases (`EST`, `GMT+0`…) are not offered.
List<String> timeZoneChoices(String saved) {
  if (!_ready) {
    tzdata.initializeTimeZones();
    _ready = true;
  }
  final List<String> zones = <String>[
    for (final String z in tz.timeZoneDatabase.locations.keys)
      if (z.contains('/') && !z.startsWith('Etc/')) z,
    'UTC',
  ]..sort();
  if (saved.isNotEmpty && !zones.contains(saved)) zones.insert(0, saved);
  return zones;
}

/// "India (IST)" for Kolkata; otherwise the zone's city ("London",
/// "New York"); "Not set" for none — the web's `timezoneLabel`.
String timeZoneLabel(String? zone) {
  final String z = zone?.trim() ?? '';
  if (z.isEmpty) return 'Not set';
  if (z == 'Asia/Kolkata' || z == 'Asia/Calcutta') return 'India (IST)';
  return z.split('/').last.replaceAll('_', ' ');
}

/// A zone as the picker lists it: `America/New York` (the web's option text).
String timeZoneOption(String zone) => zone.replaceAll('_', ' ');
