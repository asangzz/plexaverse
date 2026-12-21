// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'roadmap_days_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The sheet's read (web `useRoadmapDays`). Disposed with the sheet.

@ProviderFor(RoadmapDaysController)
final roadmapDaysControllerProvider = RoadmapDaysControllerProvider._();

/// The sheet's read (web `useRoadmapDays`). Disposed with the sheet.
final class RoadmapDaysControllerProvider
    extends $AsyncNotifierProvider<RoadmapDaysController, RoadmapDaysState> {
  /// The sheet's read (web `useRoadmapDays`). Disposed with the sheet.
  RoadmapDaysControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roadmapDaysControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roadmapDaysControllerHash();

  @$internal
  @override
  RoadmapDaysController create() => RoadmapDaysController();
}

String _$roadmapDaysControllerHash() =>
    r'6bf3d2c80fba959c759bb220fcfd70ab1d1004d0';

/// The sheet's read (web `useRoadmapDays`). Disposed with the sheet.

abstract class _$RoadmapDaysController
    extends $AsyncNotifier<RoadmapDaysState> {
  FutureOr<RoadmapDaysState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<RoadmapDaysState>, RoadmapDaysState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<RoadmapDaysState>, RoadmapDaysState>,
              AsyncValue<RoadmapDaysState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
