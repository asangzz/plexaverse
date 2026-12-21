import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../config/env.dart';

part 'notifications_service.g.dart';

/// A push, mapped off FCM's `RemoteMessage` so feature code never imports
/// `firebase_messaging` directly (the adapter keeps the platform package
/// contained — ProHealth §2.4 DIP). `data` carries the custom payload
/// (category, deepLink, …) the backend sends alongside the notification.
class PushMessage {
  const PushMessage({
    required this.id,
    required this.title,
    required this.body,
    required this.data,
  });

  final String? id;
  final String? title;
  final String? body;
  final Map<String, String> data;
}

/// FCM adapter (RULINGS §15 — FCM system tray handles background; the in-app
/// overlay + Drift inbox handle foreground/history). Push delivery is
/// best-effort: when Firebase isn't configured (no `firebase_options.dart` /
/// platform config), the token is null, the streams simply never emit, and
/// the inbox still works via the repository.
/// What the OS says about notifications for this app, read without asking.
enum PushPermission {
  /// Allowed (iOS provisional counts: it delivers quietly).
  granted,

  /// Refused — only the phone's own Settings can turn it back on.
  denied,

  /// Never asked yet.
  notDetermined,

  /// No push on this build (Firebase is not configured).
  unavailable,
}

class NotificationsService {
  NotificationsService(FirebaseMessaging messaging)
    : _messaging = messaging,
      _fake = false;

  /// No Firebase app — push is off and every call answers "nothing".
  ///
  /// `FirebaseMessaging.instance` THROWS when no Firebase app exists, so the
  /// provider cannot simply build the real one: without platform config,
  /// every screen that reads the notification repository would fail to
  /// build. This keeps the doc above true — no token, streams that never
  /// emit — instead of a provider error.
  NotificationsService.unavailable() : _messaging = null, _fake = false;

  /// The mock flavor's stand-in: there is no Firebase behind it, so the
  /// permission is an in-memory flag the first ask grants, and the token is
  /// an obvious sample. Lets Settings → Notifications and the inbox's
  /// "Get instant alerts" card be exercised without a device or a project.
  NotificationsService.fake() : _messaging = null, _fake = true;

  /// The sample token the mock flavor registers.
  static const String fakeToken = 'mock-fcm-token';

  final FirebaseMessaging? _messaging;
  final bool _fake;
  PushPermission _fakePermission = PushPermission.notDetermined;

  /// Asks the OS (shows its prompt the first time). True when allowed.
  Future<bool> requestPermission() async {
    if (_fake) {
      _fakePermission = PushPermission.granted;
      return true;
    }
    final FirebaseMessaging? m = _messaging;
    if (m == null) return false;
    final settings = await m.requestPermission();
    return _permissionOf(settings.authorizationStatus) ==
        PushPermission.granted;
  }

  /// The OS's answer so far, without prompting.
  Future<PushPermission> permission() async {
    if (_fake) return _fakePermission;
    final FirebaseMessaging? m = _messaging;
    if (m == null) return PushPermission.unavailable;
    final settings = await m.getNotificationSettings();
    return _permissionOf(settings.authorizationStatus);
  }

  static PushPermission _permissionOf(AuthorizationStatus status) =>
      switch (status) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => PushPermission.granted,
        AuthorizationStatus.denied => PushPermission.denied,
        AuthorizationStatus.notDetermined => PushPermission.notDetermined,
      };

  /// The current device token, or null when Firebase isn't configured.
  Future<String?> deviceToken() async =>
      _fake ? fakeToken : _messaging?.getToken();

  /// Invalidates the current token (called on sign-out so a signed-out
  /// device stops receiving push even if the server unregister is missed).
  Future<void> deleteToken() async => _messaging?.deleteToken();

  /// Emits whenever FCM rotates the token — the app must re-register it.
  Stream<String> get tokenRefreshes =>
      _messaging?.onTokenRefresh ?? const Stream<String>.empty();

  /// Foreground pushes mapped to the neutral [PushMessage]. Drives the
  /// in-app banner + inbox via the repository's `incoming` stream.
  Stream<PushMessage> get incomingMessages => _messaging == null
      ? const Stream<PushMessage>.empty()
      : FirebaseMessaging.onMessage.map(_map);

  /// Pushes the user *tapped* while the app was backgrounded (not
  /// terminated). The app routes these to the payload's `deepLink`.
  Stream<PushMessage> get openedMessages => _messaging == null
      ? const Stream<PushMessage>.empty()
      : FirebaseMessaging.onMessageOpenedApp.map(_map);

  /// The push that *launched* the app from a terminated state (cold-start
  /// tap), or null. Checked once after sign-in so the deep link is honoured.
  Future<PushMessage?> initialMessage() async {
    final FirebaseMessaging? m = _messaging;
    if (m == null) return null;
    final message = await m.getInitialMessage();
    return message == null ? null : _map(message);
  }

  static PushMessage _map(RemoteMessage m) => PushMessage(
    id: m.messageId,
    title: m.notification?.title,
    body: m.notification?.body,
    data: m.data.map((k, v) => MapEntry(k, '$v')),
  );
}

@Riverpod(keepAlive: true)
NotificationsService notificationsService(Ref ref) {
  if (Firebase.apps.isNotEmpty) {
    return NotificationsService(FirebaseMessaging.instance);
  }
  return ref.watch(useFakeBackendProvider)
      ? NotificationsService.fake()
      : NotificationsService.unavailable();
}

/// Background/terminated **data** message handler. Notification-payload
/// pushes are rendered in the system tray by the OS automatically, so the
/// common case needs nothing here — this exists so data-only pushes aren't
/// dropped silently and there's an obvious place to handle them later
/// (e.g. badge sync). Must be a top-level/static function annotated for the
/// AOT entry-point, since it runs in its own isolate.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Intentionally a no-op for now. If this ever touches Firebase services
  // it must call `Firebase.initializeApp()` first (separate isolate).
}

/// Registers [firebaseMessagingBackgroundHandler] with FCM. Call once at
/// boot, after Firebase has initialised.
void registerBackgroundMessageHandler() {
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
}
