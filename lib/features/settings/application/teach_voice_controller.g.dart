// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'teach_voice_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// "Teach my voice" — the Settings-side conversation with Plexa, the web's
/// TeachVoiceChat. It writes through the same two routes onboarding uses
/// (screenshots, a written sample), so a sample added here is the same as
/// one captured at sign-up. Lives as long as the chat is open.

@ProviderFor(TeachVoiceController)
final teachVoiceControllerProvider = TeachVoiceControllerProvider._();

/// "Teach my voice" — the Settings-side conversation with Plexa, the web's
/// TeachVoiceChat. It writes through the same two routes onboarding uses
/// (screenshots, a written sample), so a sample added here is the same as
/// one captured at sign-up. Lives as long as the chat is open.
final class TeachVoiceControllerProvider
    extends $NotifierProvider<TeachVoiceController, TeachVoiceState> {
  /// "Teach my voice" — the Settings-side conversation with Plexa, the web's
  /// TeachVoiceChat. It writes through the same two routes onboarding uses
  /// (screenshots, a written sample), so a sample added here is the same as
  /// one captured at sign-up. Lives as long as the chat is open.
  TeachVoiceControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'teachVoiceControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$teachVoiceControllerHash();

  @$internal
  @override
  TeachVoiceController create() => TeachVoiceController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TeachVoiceState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TeachVoiceState>(value),
    );
  }
}

String _$teachVoiceControllerHash() =>
    r'689259e791396119a5dc141340f8f73df25018dc';

/// "Teach my voice" — the Settings-side conversation with Plexa, the web's
/// TeachVoiceChat. It writes through the same two routes onboarding uses
/// (screenshots, a written sample), so a sample added here is the same as
/// one captured at sign-up. Lives as long as the chat is open.

abstract class _$TeachVoiceController extends $Notifier<TeachVoiceState> {
  TeachVoiceState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<TeachVoiceState, TeachVoiceState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TeachVoiceState, TeachVoiceState>,
              TeachVoiceState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
