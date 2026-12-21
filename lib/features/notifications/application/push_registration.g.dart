// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_registration.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the FCM device-token lifecycle and notification-tap routing.
///
/// Called from the auth lifecycle:
///   - [register] at boot when a session is restored, and on every sign-in
///     (`PlexaverseApp` listens to the auth gate). It never asks the OS: the
///     token is sent only when this phone's switch is on AND notifications are
///     already allowed. Taps are routed whether or not push is on.
///   - [enable] / [disable] — the Settings switch and the inbox's "Get instant
///     alerts" card. [enable] is the only place the OS prompt is shown.
///   - [unregister] at the *start* of sign-out, before the session is
///     cleared (the DELETE needs the access token).
///
/// Everything here is best-effort and silent: when Firebase isn't configured
/// the token is null, a server without the push_devices table answers 503
/// NOT_READY, and each step no-ops — the rest of the app is unaffected. The
/// foreground push → banner → inbox path lives in [NotificationIngestor]
/// (bridged off the repository's `incoming` stream).

@ProviderFor(PushRegistration)
final pushRegistrationProvider = PushRegistrationProvider._();

/// Owns the FCM device-token lifecycle and notification-tap routing.
///
/// Called from the auth lifecycle:
///   - [register] at boot when a session is restored, and on every sign-in
///     (`PlexaverseApp` listens to the auth gate). It never asks the OS: the
///     token is sent only when this phone's switch is on AND notifications are
///     already allowed. Taps are routed whether or not push is on.
///   - [enable] / [disable] — the Settings switch and the inbox's "Get instant
///     alerts" card. [enable] is the only place the OS prompt is shown.
///   - [unregister] at the *start* of sign-out, before the session is
///     cleared (the DELETE needs the access token).
///
/// Everything here is best-effort and silent: when Firebase isn't configured
/// the token is null, a server without the push_devices table answers 503
/// NOT_READY, and each step no-ops — the rest of the app is unaffected. The
/// foreground push → banner → inbox path lives in [NotificationIngestor]
/// (bridged off the repository's `incoming` stream).
final class PushRegistrationProvider
    extends $NotifierProvider<PushRegistration, void> {
  /// Owns the FCM device-token lifecycle and notification-tap routing.
  ///
  /// Called from the auth lifecycle:
  ///   - [register] at boot when a session is restored, and on every sign-in
  ///     (`PlexaverseApp` listens to the auth gate). It never asks the OS: the
  ///     token is sent only when this phone's switch is on AND notifications are
  ///     already allowed. Taps are routed whether or not push is on.
  ///   - [enable] / [disable] — the Settings switch and the inbox's "Get instant
  ///     alerts" card. [enable] is the only place the OS prompt is shown.
  ///   - [unregister] at the *start* of sign-out, before the session is
  ///     cleared (the DELETE needs the access token).
  ///
  /// Everything here is best-effort and silent: when Firebase isn't configured
  /// the token is null, a server without the push_devices table answers 503
  /// NOT_READY, and each step no-ops — the rest of the app is unaffected. The
  /// foreground push → banner → inbox path lives in [NotificationIngestor]
  /// (bridged off the repository's `incoming` stream).
  PushRegistrationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushRegistrationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushRegistrationHash();

  @$internal
  @override
  PushRegistration create() => PushRegistration();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$pushRegistrationHash() => r'1236cbc7b84dd873e91b1ec53ab31464b95a6b45';

/// Owns the FCM device-token lifecycle and notification-tap routing.
///
/// Called from the auth lifecycle:
///   - [register] at boot when a session is restored, and on every sign-in
///     (`PlexaverseApp` listens to the auth gate). It never asks the OS: the
///     token is sent only when this phone's switch is on AND notifications are
///     already allowed. Taps are routed whether or not push is on.
///   - [enable] / [disable] — the Settings switch and the inbox's "Get instant
///     alerts" card. [enable] is the only place the OS prompt is shown.
///   - [unregister] at the *start* of sign-out, before the session is
///     cleared (the DELETE needs the access token).
///
/// Everything here is best-effort and silent: when Firebase isn't configured
/// the token is null, a server without the push_devices table answers 503
/// NOT_READY, and each step no-ops — the rest of the app is unaffected. The
/// foreground push → banner → inbox path lives in [NotificationIngestor]
/// (bridged off the repository's `incoming` stream).

abstract class _$PushRegistration extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The switch's state, read from the device (never the server).

@ProviderFor(PushSettingController)
final pushSettingControllerProvider = PushSettingControllerProvider._();

/// The switch's state, read from the device (never the server).
final class PushSettingControllerProvider
    extends $AsyncNotifierProvider<PushSettingController, PushSetting> {
  /// The switch's state, read from the device (never the server).
  PushSettingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushSettingControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushSettingControllerHash();

  @$internal
  @override
  PushSettingController create() => PushSettingController();
}

String _$pushSettingControllerHash() =>
    r'c7d422422fbb390e66ec907fdb104c75c3970727';

/// The switch's state, read from the device (never the server).

abstract class _$PushSettingController extends $AsyncNotifier<PushSetting> {
  FutureOr<PushSetting> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PushSetting>, PushSetting>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PushSetting>, PushSetting>,
              AsyncValue<PushSetting>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The inbox's "Get instant alerts" card was put away with "Not now" — for
/// this run of the app, as the web's card is for the page's life.

@ProviderFor(PushCardDismissed)
final pushCardDismissedProvider = PushCardDismissedProvider._();

/// The inbox's "Get instant alerts" card was put away with "Not now" — for
/// this run of the app, as the web's card is for the page's life.
final class PushCardDismissedProvider
    extends $NotifierProvider<PushCardDismissed, bool> {
  /// The inbox's "Get instant alerts" card was put away with "Not now" — for
  /// this run of the app, as the web's card is for the page's life.
  PushCardDismissedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushCardDismissedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushCardDismissedHash();

  @$internal
  @override
  PushCardDismissed create() => PushCardDismissed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$pushCardDismissedHash() => r'852cc4f07cd96460af4ff6ff71101ff8938f815e';

/// The inbox's "Get instant alerts" card was put away with "Not now" — for
/// this run of the app, as the web's card is for the page's life.

abstract class _$PushCardDismissed extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
