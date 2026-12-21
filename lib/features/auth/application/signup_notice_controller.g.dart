// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'signup_notice_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What the sign-up screens show for where the caller is (CLAUDE.md §12a).
/// Read once per visit to the signed-out screen; never an error — a failed
/// read is India's box.

@ProviderFor(signupNotice)
final signupNoticeProvider = SignupNoticeProvider._();

/// What the sign-up screens show for where the caller is (CLAUDE.md §12a).
/// Read once per visit to the signed-out screen; never an error — a failed
/// read is India's box.

final class SignupNoticeProvider
    extends
        $FunctionalProvider<
          AsyncValue<SignupNotice>,
          SignupNotice,
          FutureOr<SignupNotice>
        >
    with $FutureModifier<SignupNotice>, $FutureProvider<SignupNotice> {
  /// What the sign-up screens show for where the caller is (CLAUDE.md §12a).
  /// Read once per visit to the signed-out screen; never an error — a failed
  /// read is India's box.
  SignupNoticeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signupNoticeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signupNoticeHash();

  @$internal
  @override
  $FutureProviderElement<SignupNotice> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SignupNotice> create(Ref ref) {
    return signupNotice(ref);
  }
}

String _$signupNoticeHash() => r'd94a5acb7b1c5f93e9810c337d347f0702f773c1';
