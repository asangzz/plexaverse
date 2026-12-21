// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_level_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /contest/tasks/profile` — the four profile steps, their days on the
/// round and the learner's saved words.

@ProviderFor(ProfileLevels)
final profileLevelsProvider = ProfileLevelsProvider._();

/// `GET /contest/tasks/profile` — the four profile steps, their days on the
/// round and the learner's saved words.
final class ProfileLevelsProvider
    extends $AsyncNotifierProvider<ProfileLevels, ProfileLevelsView> {
  /// `GET /contest/tasks/profile` — the four profile steps, their days on the
  /// round and the learner's saved words.
  ProfileLevelsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileLevelsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileLevelsHash();

  @$internal
  @override
  ProfileLevels create() => ProfileLevels();
}

String _$profileLevelsHash() => r'3e88bda71ecbbbbcda9f86a918560dfd7503e88c';

/// `GET /contest/tasks/profile` — the four profile steps, their days on the
/// round and the learner's saved words.

abstract class _$ProfileLevels extends $AsyncNotifier<ProfileLevelsView> {
  FutureOr<ProfileLevelsView> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<ProfileLevelsView>, ProfileLevelsView>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ProfileLevelsView>, ProfileLevelsView>,
              AsyncValue<ProfileLevelsView>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Kept for the app's life (per account: it rebuilds on sign-in / sign-out),
/// so Plexa's grade, draft and lines survive leaving the step and coming
/// back — what the web keeps in its step memo for the day.

@ProviderFor(ProfileStepActions)
final profileStepActionsProvider = ProfileStepActionsFamily._();

/// Kept for the app's life (per account: it rebuilds on sign-in / sign-out),
/// so Plexa's grade, draft and lines survive leaving the step and coming
/// back — what the web keeps in its step memo for the day.
final class ProfileStepActionsProvider
    extends $NotifierProvider<ProfileStepActions, ProfileStepWork> {
  /// Kept for the app's life (per account: it rebuilds on sign-in / sign-out),
  /// so Plexa's grade, draft and lines survive leaving the step and coming
  /// back — what the web keeps in its step memo for the day.
  ProfileStepActionsProvider._({
    required ProfileStepActionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'profileStepActionsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$profileStepActionsHash();

  @override
  String toString() {
    return r'profileStepActionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ProfileStepActions create() => ProfileStepActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileStepWork value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileStepWork>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ProfileStepActionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$profileStepActionsHash() =>
    r'57e3442efc50cd2b122caa6e778b585846ea0042';

/// Kept for the app's life (per account: it rebuilds on sign-in / sign-out),
/// so Plexa's grade, draft and lines survive leaving the step and coming
/// back — what the web keeps in its step memo for the day.

final class ProfileStepActionsFamily extends $Family
    with
        $ClassFamilyOverride<
          ProfileStepActions,
          ProfileStepWork,
          ProfileStepWork,
          ProfileStepWork,
          String
        > {
  ProfileStepActionsFamily._()
    : super(
        retry: null,
        name: r'profileStepActionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Kept for the app's life (per account: it rebuilds on sign-in / sign-out),
  /// so Plexa's grade, draft and lines survive leaving the step and coming
  /// back — what the web keeps in its step memo for the day.

  ProfileStepActionsProvider call(String step) =>
      ProfileStepActionsProvider._(argument: step, from: this);

  @override
  String toString() => r'profileStepActionsProvider';
}

/// Kept for the app's life (per account: it rebuilds on sign-in / sign-out),
/// so Plexa's grade, draft and lines survive leaving the step and coming
/// back — what the web keeps in its step memo for the day.

abstract class _$ProfileStepActions extends $Notifier<ProfileStepWork> {
  late final _$args = ref.$arg as String;
  String get step => _$args;

  ProfileStepWork build(String step);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ProfileStepWork, ProfileStepWork>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ProfileStepWork, ProfileStepWork>,
              ProfileStepWork,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
