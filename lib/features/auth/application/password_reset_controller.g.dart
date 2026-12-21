// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'password_reset_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The reset-request flow: one send at a time, and a resend from "Check
/// your email" that stays on it.

@ProviderFor(PasswordResetController)
final passwordResetControllerProvider = PasswordResetControllerProvider._();

/// The reset-request flow: one send at a time, and a resend from "Check
/// your email" that stays on it.
final class PasswordResetControllerProvider
    extends $NotifierProvider<PasswordResetController, PasswordResetState> {
  /// The reset-request flow: one send at a time, and a resend from "Check
  /// your email" that stays on it.
  PasswordResetControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'passwordResetControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$passwordResetControllerHash();

  @$internal
  @override
  PasswordResetController create() => PasswordResetController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PasswordResetState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PasswordResetState>(value),
    );
  }
}

String _$passwordResetControllerHash() =>
    r'556277f37bfec5ee44cc12de19f8aa784dfa79a1';

/// The reset-request flow: one send at a time, and a resend from "Check
/// your email" that stays on it.

abstract class _$PasswordResetController extends $Notifier<PasswordResetState> {
  PasswordResetState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<PasswordResetState, PasswordResetState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PasswordResetState, PasswordResetState>,
              PasswordResetState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
