import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/platform/notifications_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/router/zave_routes.dart';
import '../../../core/platform/link_opening.dart';
import '../data/notification_repositories.dart';
import '../presentation/notification_links.dart';
import '../presentation/open_notice_route.dart';
import 'notification_controllers.dart';

part 'push_registration.g.dart';

/// This phone's push switch (Settings → App → Notifications), stored on the
/// device only — the web's switch is per browser the same way. Absent means
/// "follow the OS": a phone where notifications are allowed gets push.
class PushPreference {
  const PushPreference._();

  /// The SharedPreferences key; absent means on.
  static const String prefKey = 'plexa_push_enabled';

  static Future<bool> isOn() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(prefKey) ?? true;
    } on Object {
      return true;
    }
  }

  /// The SharedPreferences key: this install has shown the OS prompt once.
  static const String askedKey = 'plexa_push_asked';

  static Future<bool> asked() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(askedKey) ?? false;
    } on Object {
      return true; // Unreadable: never risk asking on every launch.
    }
  }

  static Future<void> markAsked() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(askedKey, true);
    } on Object {
      // Best-effort.
    }
  }

  static Future<void> set({required bool on}) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (on) {
        await prefs.remove(prefKey);
      } else {
        await prefs.setBool(prefKey, false);
      }
    } on Object {
      // Kept for this run only; nothing else depends on it.
    }
  }
}

/// Owns the FCM device-token lifecycle and notification-tap routing.
///
/// Called from the auth lifecycle:
///   - [register] at boot when a session is restored, and on every sign-in
///     (`PlexaverseApp` listens to the auth gate). While this phone's switch
///     is on and the OS has never asked, it shows the OS prompt itself (owner,
///     22 Dec 2026 — no trip to Settings); the token is sent once allowed.
///     Taps are routed whether or not push is on.
///   - [enable] / [disable] — the Settings switch and the inbox's "Get instant
///     alerts" card; [enable] also asks again where the OS still allows it.
///   - [unregister] at the *start* of sign-out, before the session is
///     cleared (the DELETE needs the access token).
///
/// Everything here is best-effort and silent: when Firebase isn't configured
/// the token is null, a server without the push_devices table answers 503
/// NOT_READY, and each step no-ops — the rest of the app is unaffected. The
/// foreground push → banner → inbox path lives in [NotificationIngestor]
/// (bridged off the repository's `incoming` stream).
@Riverpod(keepAlive: true)
class PushRegistration extends _$PushRegistration {
  StreamSubscription<String>? _refreshSub;
  StreamSubscription<PushMessage>? _openedSub;
  bool _initialChecked = false;

  @override
  void build() {
    // Ensure the foreground FCM → inbox/banner bridge is subscribed for the
    // whole app lifetime (it's keepAlive; reading materialises it).
    ref.read(notificationIngestorProvider);
    ref.onDispose(() {
      unawaited(_refreshSub?.cancel());
      unawaited(_openedSub?.cancel());
    });
  }

  Future<void> register() async {
    try {
      // Reading the provider materialises FirebaseMessaging.instance, which
      // itself throws when no Firebase app is configured — so it must sit
      // inside the guard, not above it.
      final NotificationsService push = ref.read(notificationsServiceProvider);
      _listenForTaps(push);
      if (!await PushPreference.isOn()) return;
      // Owner, 22 Dec 2026: a signed-in learner is asked by the OS itself,
      // without a trip to Settings — ONCE per install. The phone remembers it
      // asked (PushPreference.asked), because Android never reports "not
      // asked yet": firebase_messaging reads every ungranted Android phone as
      // denied. After the one ask, only the Settings switch asks again.
      PushPermission permission = await push.permission();
      if (permission != PushPermission.granted &&
          permission != PushPermission.unavailable &&
          !await PushPreference.asked()) {
        await PushPreference.markAsked();
        permission = await push.requestPermission()
            ? PushPermission.granted
            : PushPermission.denied;
      }
      if (permission != PushPermission.granted) return;
      await _sendToken(push);
    } on Object catch (error, stack) {
      // No Firebase config, a network blip or NOT_READY — push is simply off
      // for this session; the inbox still works.
      _warn('Push registration skipped', error: error, stackTrace: stack);
    }
  }

  /// Turns push on for this phone: asks the OS (its prompt the first time)
  /// and, when allowed, registers the token. Answers what the OS said, so
  /// the caller can explain a refusal. Never throws.
  Future<PushPermission> enable() async {
    await PushPreference.set(on: true);
    try {
      final NotificationsService push = ref.read(notificationsServiceProvider);
      _listenForTaps(push);
      final bool allowed = await push.requestPermission();
      if (!allowed) return await push.permission();
      try {
        await _sendToken(push);
      } on Object catch (error, stack) {
        // Allowed on the phone; the server will get the token on the next
        // launch or token refresh.
        _warn('Push token send failed', error: error, stackTrace: stack);
      }
      return PushPermission.granted;
    } on Object catch (error, stack) {
      _warn('Push enable failed', error: error, stackTrace: stack);
      return PushPermission.unavailable;
    }
  }

  /// Turns push off for this phone: the server forgets this install and the
  /// token is dropped. Taps on pushes already delivered still open.
  Future<void> disable() async {
    await PushPreference.set(on: false);
    await _dropToken();
  }

  /// Sign-out: forget this install on the server while the session still
  /// holds, drop the token, and stop listening.
  Future<void> unregister() async {
    try {
      await _dropToken();
    } finally {
      await _openedSub?.cancel();
      _openedSub = null;
    }
  }

  /// The session ended without [unregister] (an expired refresh token, a
  /// deleted account): the server can no longer be told, so this phone's
  /// token is dropped on the phone alone — FCM then answers UNREGISTERED for
  /// the old row and the server deletes it. The next sign-in registers a
  /// fresh token. Never throws.
  Future<void> forgetLocally() async {
    try {
      await ref.read(notificationsServiceProvider).deleteToken();
    } on Object catch (error, stack) {
      _warn('Push token drop failed', error: error, stackTrace: stack);
    } finally {
      await _refreshSub?.cancel();
      _refreshSub = null;
      await _openedSub?.cancel();
      _openedSub = null;
    }
  }

  Future<void> _sendToken(NotificationsService push) async {
    final String? token = await push.deviceToken();
    if (token == null || token.isEmpty) return;
    await ref
        .read(notificationRepositoryProvider)
        .registerDevice(
          token,
          platform: _platform,
          appVersion: await _appVersion(),
        );

    // Re-register whenever FCM rotates the token, while the switch is on.
    _refreshSub ??= push.tokenRefreshes.listen((String rotated) async {
      try {
        if (!await PushPreference.isOn()) return;
        await ref
            .read(notificationRepositoryProvider)
            .registerDevice(
              rotated,
              platform: _platform,
              appVersion: await _appVersion(),
            );
      } on Object catch (error, stack) {
        _warn(
          'FCM token re-registration failed',
          error: error,
          stackTrace: stack,
        );
      }
    });
  }

  Future<void> _dropToken() async {
    try {
      final NotificationsService push = ref.read(notificationsServiceProvider);
      final String? token = await push.deviceToken();
      if (token != null && token.isNotEmpty) {
        await ref.read(notificationRepositoryProvider).unregisterDevice(token);
      }
      // Drop the token locally too, so this device stops receiving push even
      // if the server-side unregister didn't land.
      await push.deleteToken();
    } on Object catch (error, stack) {
      _warn('Push unregistration failed', error: error, stackTrace: stack);
    } finally {
      await _refreshSub?.cancel();
      _refreshSub = null;
    }
  }

  void _listenForTaps(NotificationsService push) {
    // Tap on a push while backgrounded → open its link.
    _openedSub ??= push.openedMessages.listen(
      (PushMessage m) => unawaited(openFromTap(m)),
    );
    // The push that cold-started the app (terminated → tap), once a process.
    if (_initialChecked) return;
    _initialChecked = true;
    unawaited(
      push.initialMessage().then((PushMessage? initial) {
        if (initial != null) unawaited(openFromTap(initial));
      }, onError: (Object _) {}),
    );
  }

  /// Opens a tapped push like an inbox row: the server sends the notice's
  /// WEB link, resolved by [resolveNotificationLink] — an app screen is
  /// pushed, a web-only page opens on the web, and a push with no link the
  /// app knows opens the notifications list. The tapped push also lands in
  /// the inbox (no banner: the user already saw it and is being taken to it).
  ///
  /// It waits while the router holds the cold-start splash or the biometric
  /// unlock: a route pushed there is redirected away and lost. A tap whose
  /// gate never opens (2 minutes) only stays in the inbox. Never throws.
  @visibleForTesting
  Future<void> openFromTap(PushMessage message) async {
    try {
      unawaited(
        ref
            .read(notificationIngestorProvider.notifier)
            .ingest(ApiNotificationRepository.fromPush(message), banner: false)
            .catchError((Object _) {}),
      );
      final GoRouter router = ref.read(appRouterProvider);
      await _pastTheGate(router);
      switch (resolveNotificationLink(
        pushLinkOf(message),
        title: message.title,
      )) {
        case NoticeInApp(:final String route):
          openNoticeRoute(router, route);
        case NoticeOnWeb(:final String url):
          unawaited(ref.read(linkOpeningProvider).open(url));
        case NoticeNowhere():
          unawaited(router.push<void>(ZaveRoutes.notifications));
      }
    } on Object catch (error, stack) {
      _warn('Push tap could not be opened', error: error, stackTrace: stack);
    }
  }

  /// Completes once the router shows neither the splash nor /unlock.
  static Future<void> _pastTheGate(GoRouter router) async {
    bool held() {
      final String path = router.routerDelegate.currentConfiguration.uri.path;
      return path.isEmpty ||
          path == RoutePaths.splash ||
          path == RoutePaths.unlock;
    }

    if (!held()) return;
    final Completer<void> open = Completer<void>();
    void check() {
      if (!held() && !open.isCompleted) open.complete();
    }

    router.routerDelegate.addListener(check);
    try {
      await open.future.timeout(const Duration(minutes: 2));
    } finally {
      router.routerDelegate.removeListener(check);
    }
  }

  static Future<String?> _appVersion() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      return info.version.isEmpty ? null : info.version;
    } on Object {
      return null;
    }
  }

  /// Logs a skipped step. Never throws: a logger that cannot be built (no
  /// environment yet) must not turn a best-effort push step into a failure.
  void _warn(String message, {Object? error, StackTrace? stackTrace}) {
    try {
      ref
          .read(appLoggerProvider)
          .warn(message, error: error, stackTrace: stackTrace);
    } on Object {
      // Nothing to report to.
    }
  }

  String get _platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
}

/// Settings → App → Notifications: whether this phone gets push, and what the
/// OS allows. [busy] while a switch is in flight.
class PushSetting {
  const PushSetting({
    required this.on,
    required this.permission,
    this.busy = false,
  });

  /// Push reaches this phone: the switch is on and the OS allows it.
  final bool on;
  final PushPermission permission;
  final bool busy;

  /// The OS refused: only the phone's Settings can change it.
  bool get blocked => permission == PushPermission.denied;

  /// No push on this build.
  bool get unavailable => permission == PushPermission.unavailable;

  PushSetting copyWith({bool? on, PushPermission? permission, bool? busy}) =>
      PushSetting(
        on: on ?? this.on,
        permission: permission ?? this.permission,
        busy: busy ?? this.busy,
      );
}

/// The switch's state, read from the device (never the server).
@Riverpod(keepAlive: true)
class PushSettingController extends _$PushSettingController {
  @override
  Future<PushSetting> build() async {
    // The OS answer can change in the phone's own Settings while the app is
    // away: read it again on every return (never mid-switch — the iOS prompt
    // itself pauses and resumes the app). A phone that has just become
    // allowed, with the switch on, is registered there and then.
    try {
      final AppLifecycleListener lifecycle = AppLifecycleListener(
        onResume: () => unawaited(_recheck()),
      );
      ref.onDispose(lifecycle.dispose);
    } on Object {
      // No widgets binding (a plain unit test): nothing to listen to.
    }
    return _read();
  }

  Future<void> _recheck() async {
    final PushSetting? before = state.value;
    if (before == null || before.busy) return;
    final PushSetting after = await _read();
    if (state.value?.busy ?? false) return;
    state = AsyncData<PushSetting>(after);
    if (after.on && !before.on) {
      unawaited(ref.read(pushRegistrationProvider.notifier).register());
    }
  }

  Future<PushSetting> _read() async {
    PushPermission permission;
    try {
      permission = await ref.read(notificationsServiceProvider).permission();
    } on Object {
      permission = PushPermission.unavailable;
    }
    final bool pref = await PushPreference.isOn();
    return PushSetting(
      on: pref && permission == PushPermission.granted,
      permission: permission,
    );
  }

  /// Turns push on or off; answers the setting after. Never throws.
  Future<PushSetting> set({required bool enabled}) async {
    final PushSetting current =
        state.value ??
        const PushSetting(on: false, permission: PushPermission.notDetermined);
    if (current.busy) return current;
    state = AsyncData<PushSetting>(current.copyWith(busy: true));
    final PushRegistration push = ref.read(pushRegistrationProvider.notifier);
    PushSetting next;
    if (enabled) {
      final PushPermission permission = await push.enable();
      next = PushSetting(
        on: permission == PushPermission.granted,
        permission: permission,
      );
    } else {
      await push.disable();
      next = current.copyWith(on: false, busy: false);
    }
    state = AsyncData<PushSetting>(next);
    return next;
  }
}

/// The inbox's "Get instant alerts" card was put away with "Not now" — for
/// this run of the app, as the web's card is for the page's life.
@Riverpod(keepAlive: true)
class PushCardDismissed extends _$PushCardDismissed {
  @override
  bool build() => false;

  void dismiss() => state = true;
}
