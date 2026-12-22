import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Settings → App → Time zone: the zones a user can pick, and how a zone is
/// named — the web's `TimezoneField` and `timezoneLabel`
/// (components/settings/shell/nav.ts).

bool _ready = false;

/// Every IANA zone the app's database knows, sorted, with [saved] first when
/// it is not among them (the web's `useZones`). Region zones only: the
/// database's bare aliases (`EST`, `GMT+0`…) are not offered.
void _ensureDatabase() {
  if (!_ready) {
    tzdata.initializeTimeZones();
    _ready = true;
  }
}

List<String> timeZoneChoices(String saved) {
  _ensureDatabase();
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

/// Old names the database still carries beside the zone they point at
/// (`backward` links). Never offered as "this device's" zone: the phone is on
/// the current name.
const Set<String> _aliasPrefixes = <String>{
  'US/',
  'Canada/',
  'Mexico/',
  'Brazil/',
  'Chile/',
};
const Set<String> _aliases = <String>{
  'Asia/Calcutta',
  'Asia/Tel_Aviv',
  'Asia/Katmandu',
  'Asia/Saigon',
  'Asia/Rangoon',
  'America/Ensenada',
  'America/Santa_Isabel',
  'America/Fort_Wayne',
  'America/Coral_Harbour',
  'Atlantic/Jan_Mayen',
  'Australia/ACT',
  'Australia/Canberra',
  'Australia/NSW',
  'Australia/Tasmania',
  'Australia/Victoria',
  'Australia/Currie',
  'Europe/Belfast',
  'Pacific/Samoa',
};

bool _isAlias(String zone) =>
    _aliases.contains(zone) || _aliasPrefixes.any(zone.startsWith);

/// Whether [zone] is, right now, on the phone's [abbreviation] and [offset]
/// (`DateTime.now().timeZoneName` / `.timeZoneOffset`).
bool sameTimeZoneNow(
  String zone, {
  required String abbreviation,
  required Duration offset,
  DateTime? at,
}) {
  final String z = zone.trim();
  if (z.isEmpty) return false;
  _ensureDatabase();
  final tz.Location? location = tz.timeZoneDatabase.locations[z];
  if (location == null) return false;
  final tz.TimeZone now = location.timeZone(
    (at ?? DateTime.now()).millisecondsSinceEpoch,
  );
  return now.offset == offset && now.abbreviation == abbreviation;
}

/// The IANA zone the phone is on, from what Dart gives of it — an
/// abbreviation and an offset ("IST", +5:30 → Asia/Kolkata) — or null when
/// they fit no zone, or fit several (EST, CET, GMT …): the web's
/// "Use this device's time zone" is offered only for a zone we can name
/// without guessing.
String? deviceTimeZone({
  required String abbreviation,
  required Duration offset,
  DateTime? at,
}) {
  final String abbr = abbreviation.trim();
  if (abbr.isEmpty) return null;
  // Read on every build of the App screen: the answer for "now" is kept,
  // as the phone's zone rarely changes while the app runs.
  final String key = '$abbr|${offset.inMinutes}';
  if (at == null && _deviceZoneCache.containsKey(key)) {
    return _deviceZoneCache[key];
  }
  final List<String> fits = <String>[
    for (final String z in timeZoneChoices(''))
      if (!_isAlias(z) &&
          sameTimeZoneNow(z, abbreviation: abbr, offset: offset, at: at))
        z,
  ];
  final String? zone = fits.length == 1 ? fits.single : null;
  if (at == null) _deviceZoneCache[key] = zone;
  return zone;
}

final Map<String, String?> _deviceZoneCache = <String, String?>{};
