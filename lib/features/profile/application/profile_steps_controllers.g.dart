// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_steps_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /profile-steps` — the headline, About and banner on record.

@ProviderFor(profileSteps)
final profileStepsProvider = ProfileStepsProvider._();

/// `GET /profile-steps` — the headline, About and banner on record.

final class ProfileStepsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProfileSteps>,
          ProfileSteps,
          FutureOr<ProfileSteps>
        >
    with $FutureModifier<ProfileSteps>, $FutureProvider<ProfileSteps> {
  /// `GET /profile-steps` — the headline, About and banner on record.
  ProfileStepsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileStepsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileStepsHash();

  @$internal
  @override
  $FutureProviderElement<ProfileSteps> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProfileSteps> create(Ref ref) {
    return profileSteps(ref);
  }
}

String _$profileStepsHash() => r'4cc7cc60bf954e8992c3dbbf69a159e21da6502b';

@ProviderFor(ProfileStepsActions)
final profileStepsActionsProvider = ProfileStepsActionsProvider._();

final class ProfileStepsActionsProvider
    extends $NotifierProvider<ProfileStepsActions, ProfileStepsWork> {
  ProfileStepsActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileStepsActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileStepsActionsHash();

  @$internal
  @override
  ProfileStepsActions create() => ProfileStepsActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileStepsWork value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileStepsWork>(value),
    );
  }
}

String _$profileStepsActionsHash() =>
    r'4148b855455e2398f7306a782cd043b881406e68';

abstract class _$ProfileStepsActions extends $Notifier<ProfileStepsWork> {
  ProfileStepsWork build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ProfileStepsWork, ProfileStepsWork>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ProfileStepsWork, ProfileStepsWork>,
              ProfileStepsWork,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
