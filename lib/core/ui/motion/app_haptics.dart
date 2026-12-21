import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's haptics — the web's `lib/haptics.ts` rules (owner, 16 Dec 2026).
///
/// Four kinds, each one short tick:
///   • [tap] — a main button (the kit's PrimaryButton) or a dock tab;
///   • [reply] — Plexa's chat bubble, played only within 10 s of the user's
///     own tap ([noteGesture]) and at most once per 1.2 s, so a run of
///     bubbles is one tick and a reply nobody is waiting for is silent;
///   • [success] / [warning] — the outcome of an action the user waits on.
///
/// A per-device switch (Settings → App → Vibration), on by default, stored
/// on this phone only: [setEnabled]. Every call is a no-op when it is off,
/// before it is read, and on platforms without haptics. Never throws.
class AppHaptics {
  const AppHaptics._();

  /// The SharedPreferences key; absent means on.
  static const String prefKey = 'plexa_haptics_enabled';

  /// A reply ticks only this soon after the user's own tap.
  static const Duration replyAfterGesture = Duration(seconds: 10);

  /// …and never twice within this.
  static const Duration replyGap = Duration(milliseconds: 1200);

  static bool? _enabled;
  static Future<void>? _loading;
  static DateTime? _lastGesture;
  static DateTime? _lastReply;

  /// Whether haptics are on, once read (on until then is never assumed).
  static bool get enabled => _enabled ?? false;

  /// Reads the switch once. Called by the first haptic; safe to call early.
  static Future<void> restore() => _loading ??= () async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _enabled ??= prefs.getBool(prefKey) ?? true;
    } on Object {
      _enabled ??= true;
    }
  }();

  /// Settings → App → Vibration.
  static Future<void> setEnabled({required bool enabled}) async {
    _enabled = enabled;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (enabled) {
        await prefs.remove(prefKey);
      } else {
        await prefs.setBool(prefKey, false);
      }
    } on Object {
      // Kept for this run; the next launch may read it as on again.
    }
    if (enabled) tap();
  }

  /// The user touched something: opens the window a [reply] may tick in.
  static void noteGesture() => _lastGesture = clock.now();

  static bool get _ready {
    if (_enabled == null) unawaited(restore());
    return _enabled ?? false;
  }

  static void _play(Future<void> Function() fire) {
    if (!_ready) return;
    unawaited(fire().catchError((Object _) {}));
  }

  /// A main button or a tab. Also notes the gesture.
  static void tap() {
    noteGesture();
    _play(HapticFeedback.selectionClick);
  }

  /// Plexa replied — see the class comment for when it is silent.
  static void reply() {
    final DateTime now = clock.now();
    final DateTime? gesture = _lastGesture;
    if (gesture == null || now.difference(gesture) > replyAfterGesture) return;
    final DateTime? last = _lastReply;
    if (last != null && now.difference(last) < replyGap) return;
    _lastReply = now;
    _play(HapticFeedback.lightImpact);
  }

  /// A discrete choice.
  static void selection() => _play(HapticFeedback.selectionClick);

  /// A light confirming tap.
  static void light() => _play(HapticFeedback.lightImpact);

  /// A positive outcome of an action the user waited on.
  static void success() => _play(HapticFeedback.lightImpact);

  /// A failed action surfaced — slightly firmer so it is noticed.
  static void warning() => _play(HapticFeedback.mediumImpact);

  /// Tests only: forget what was read and when.
  static void resetForTest({bool? enabled}) {
    _enabled = enabled;
    _loading = null;
    _lastGesture = null;
    _lastReply = null;
  }
}
