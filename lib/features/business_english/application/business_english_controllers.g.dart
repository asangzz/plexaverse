// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'business_english_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /business-english` — the page's overview. Re-read after a call, a
/// consent and any refusal that means it went stale.

@ProviderFor(PracticeOverviewController)
final practiceOverviewControllerProvider =
    PracticeOverviewControllerProvider._();

/// `GET /business-english` — the page's overview. Re-read after a call, a
/// consent and any refusal that means it went stale.
final class PracticeOverviewControllerProvider
    extends
        $AsyncNotifierProvider<PracticeOverviewController, PracticeOverview> {
  /// `GET /business-english` — the page's overview. Re-read after a call, a
  /// consent and any refusal that means it went stale.
  PracticeOverviewControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'practiceOverviewControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$practiceOverviewControllerHash();

  @$internal
  @override
  PracticeOverviewController create() => PracticeOverviewController();
}

String _$practiceOverviewControllerHash() =>
    r'5acbd6117745098a5ba15fcc50b699ecaefa02ac';

/// `GET /business-english` — the page's overview. Re-read after a call, a
/// consent and any refusal that means it went stale.

abstract class _$PracticeOverviewController
    extends $AsyncNotifier<PracticeOverview> {
  FutureOr<PracticeOverview> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<PracticeOverview>, PracticeOverview>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PracticeOverview>, PracticeOverview>,
              AsyncValue<PracticeOverview>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The in-context `voice_practice` consent ("I agree — let’s talk").

@ProviderFor(VoiceConsentController)
final voiceConsentControllerProvider = VoiceConsentControllerProvider._();

/// The in-context `voice_practice` consent ("I agree — let’s talk").
final class VoiceConsentControllerProvider
    extends $NotifierProvider<VoiceConsentController, AsyncValue<void>> {
  /// The in-context `voice_practice` consent ("I agree — let’s talk").
  VoiceConsentControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceConsentControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceConsentControllerHash();

  @$internal
  @override
  VoiceConsentController create() => VoiceConsentController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>>(value),
    );
  }
}

String _$voiceConsentControllerHash() =>
    r'606711e792b0c39e8c672b2012f2339c9d8f7725';

/// The in-context `voice_practice` consent ("I agree — let’s talk").

abstract class _$VoiceConsentController extends $Notifier<AsyncValue<void>> {
  AsyncValue<void> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, AsyncValue<void>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, AsyncValue<void>>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Which scenario is picked. UI-only.

@ProviderFor(PracticeScenarioSelection)
final practiceScenarioSelectionProvider = PracticeScenarioSelectionProvider._();

/// Which scenario is picked. UI-only.
final class PracticeScenarioSelectionProvider
    extends $NotifierProvider<PracticeScenarioSelection, String> {
  /// Which scenario is picked. UI-only.
  PracticeScenarioSelectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'practiceScenarioSelectionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$practiceScenarioSelectionHash();

  @$internal
  @override
  PracticeScenarioSelection create() => PracticeScenarioSelection();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$practiceScenarioSelectionHash() =>
    r'222afcd0d0e56dc68cbb142319b58077368ffd41';

/// Which scenario is picked. UI-only.

abstract class _$PracticeScenarioSelection extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// One live voice call — the web's useRealtimeCoach. Owns the engine (mic,
/// peer connection, data channel) and tears it down exactly once however the
/// call ends: End call, the time limit, a dropped network, or leaving the page
/// (the provider is disposed, which reports the call to the server; the
/// server's own 5-minute cut-off closes it regardless).

@ProviderFor(VoiceCallController)
final voiceCallControllerProvider = VoiceCallControllerProvider._();

/// One live voice call — the web's useRealtimeCoach. Owns the engine (mic,
/// peer connection, data channel) and tears it down exactly once however the
/// call ends: End call, the time limit, a dropped network, or leaving the page
/// (the provider is disposed, which reports the call to the server; the
/// server's own 5-minute cut-off closes it regardless).
final class VoiceCallControllerProvider
    extends $NotifierProvider<VoiceCallController, VoiceCallState> {
  /// One live voice call — the web's useRealtimeCoach. Owns the engine (mic,
  /// peer connection, data channel) and tears it down exactly once however the
  /// call ends: End call, the time limit, a dropped network, or leaving the page
  /// (the provider is disposed, which reports the call to the server; the
  /// server's own 5-minute cut-off closes it regardless).
  VoiceCallControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceCallControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceCallControllerHash();

  @$internal
  @override
  VoiceCallController create() => VoiceCallController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoiceCallState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoiceCallState>(value),
    );
  }
}

String _$voiceCallControllerHash() =>
    r'414b6f82fb85aecb8aa27e0e9a9aa19d9794d163';

/// One live voice call — the web's useRealtimeCoach. Owns the engine (mic,
/// peer connection, data channel) and tears it down exactly once however the
/// call ends: End call, the time limit, a dropped network, or leaving the page
/// (the provider is disposed, which reports the call to the server; the
/// server's own 5-minute cut-off closes it regardless).

abstract class _$VoiceCallController extends $Notifier<VoiceCallState> {
  VoiceCallState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<VoiceCallState, VoiceCallState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VoiceCallState, VoiceCallState>,
              VoiceCallState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
