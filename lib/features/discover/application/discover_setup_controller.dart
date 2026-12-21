import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'discover_setup_controller.g.dart';

/// The comments level's first-time Discover setup chat, answered per device
/// as the web's `plexa.discoverSetup`: `done` for good, or `later:<day>` —
/// "Not now" asks again the next local day and never blocks the level.
const String kDiscoverSetupKey = 'plexa.discoverSetup';

String _localDay(DateTime now) =>
    '${now.year}-${now.month.toString().padLeft(2, '0')}-'
    '${now.day.toString().padLeft(2, '0')}';

/// Whether this device has put the chat away for today (or for good).
/// Reads true while loading, so the chat never flashes in and out.
@riverpod
class DiscoverSetupAnswered extends _$DiscoverSetupAnswered {
  @override
  Future<bool> build() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? v = prefs.getString(kDiscoverSetupKey);
    return v == 'done' || v == 'later:${_localDay(DateTime.now())}';
  }

  /// "Not now" (later) or finished (done).
  Future<void> close({required bool done}) async {
    state = const AsyncData<bool>(true);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      kDiscoverSetupKey,
      done ? 'done' : 'later:${_localDay(DateTime.now())}',
    );
  }
}
