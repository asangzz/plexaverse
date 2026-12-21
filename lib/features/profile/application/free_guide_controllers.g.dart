// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'free_guide_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /guide` — the owner's guide. Every write answers the whole view,
/// which replaces this one ([replace]).

@ProviderFor(FreeGuide)
final freeGuideProvider = FreeGuideProvider._();

/// `GET /guide` — the owner's guide. Every write answers the whole view,
/// which replaces this one ([replace]).
final class FreeGuideProvider
    extends $AsyncNotifierProvider<FreeGuide, GuideView> {
  /// `GET /guide` — the owner's guide. Every write answers the whole view,
  /// which replaces this one ([replace]).
  FreeGuideProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'freeGuideProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$freeGuideHash();

  @$internal
  @override
  FreeGuide create() => FreeGuide();
}

String _$freeGuideHash() => r'eb691d7a996afde8ec540f5c03fc659d21f58063';

/// `GET /guide` — the owner's guide. Every write answers the whole view,
/// which replaces this one ([replace]).

abstract class _$FreeGuide extends $AsyncNotifier<GuideView> {
  FutureOr<GuideView> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<GuideView>, GuideView>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<GuideView>, GuideView>,
              AsyncValue<GuideView>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(GuideActions)
final guideActionsProvider = GuideActionsProvider._();

final class GuideActionsProvider
    extends $NotifierProvider<GuideActions, GuideWork> {
  GuideActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'guideActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$guideActionsHash();

  @$internal
  @override
  GuideActions create() => GuideActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GuideWork value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GuideWork>(value),
    );
  }
}

String _$guideActionsHash() => r'4f1079fea2ebf0eb5a4db3c7bfb3f37f1ef572a8';

abstract class _$GuideActions extends $Notifier<GuideWork> {
  GuideWork build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<GuideWork, GuideWork>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<GuideWork, GuideWork>,
              GuideWork,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
