// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'discover_setup_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether this device has put the chat away for today (or for good).
/// Reads true while loading, so the chat never flashes in and out.

@ProviderFor(DiscoverSetupAnswered)
final discoverSetupAnsweredProvider = DiscoverSetupAnsweredProvider._();

/// Whether this device has put the chat away for today (or for good).
/// Reads true while loading, so the chat never flashes in and out.
final class DiscoverSetupAnsweredProvider
    extends $AsyncNotifierProvider<DiscoverSetupAnswered, bool> {
  /// Whether this device has put the chat away for today (or for good).
  /// Reads true while loading, so the chat never flashes in and out.
  DiscoverSetupAnsweredProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverSetupAnsweredProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverSetupAnsweredHash();

  @$internal
  @override
  DiscoverSetupAnswered create() => DiscoverSetupAnswered();
}

String _$discoverSetupAnsweredHash() =>
    r'd60a299625283f346523ff0b2af346d897368a90';

/// Whether this device has put the chat away for today (or for good).
/// Reads true while loading, so the chat never flashes in and out.

abstract class _$DiscoverSetupAnswered extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
