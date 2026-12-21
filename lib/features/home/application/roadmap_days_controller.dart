import 'dart:math' as math;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/home_repositories.dart';
import '../domain/home_repository.dart';

part 'roadmap_days_controller.g.dart';

/// What the planet's days sheet shows: the last answer that was really
/// the sheet's, how far back it asked, and the state of a "Show earlier
/// days" read. A failed longer read keeps the days already on screen.
class RoadmapDaysState {
  const RoadmapDaysState({
    required this.behind,
    required this.days,
    this.loadingMore = false,
    this.moreFailed = false,
  });

  final int behind;

  /// Null: the user has no roadmap start.
  final RoadmapDays? days;
  final bool loadingMore;
  final bool moreFailed;

  RoadmapDaysState copyWith({
    int? behind,
    RoadmapDays? days,
    bool? loadingMore,
    bool? moreFailed,
  }) => RoadmapDaysState(
    behind: behind ?? this.behind,
    days: days ?? this.days,
    loadingMore: loadingMore ?? this.loadingMore,
    moreFailed: moreFailed ?? this.moreFailed,
  );
}

/// The sheet's read (web `useRoadmapDays`). Disposed with the sheet.
@riverpod
class RoadmapDaysController extends _$RoadmapDaysController {
  @override
  Future<RoadmapDaysState> build() async {
    final RoadmapDays? days = await ref
        .watch(homeRepositoryProvider)
        .fetchRoadmapDays(roadmapDaysSheetBehind);
    return RoadmapDaysState(behind: roadmapDaysSheetBehind, days: days);
  }

  /// "Show earlier days": 14 more, never past 90. After a failed longer read
  /// it retries the same distance ("Try again").
  Future<void> showEarlier() async {
    final RoadmapDaysState? now = state.value;
    if (now == null || now.loadingMore) return;
    final int behind = now.moreFailed
        ? now.behind
        : math.min(
            roadmapDaysSheetMaxBehind,
            now.behind + roadmapDaysSheetStep,
          );
    state = AsyncData<RoadmapDaysState>(
      now.copyWith(loadingMore: true, moreFailed: false),
    );
    try {
      final RoadmapDays? days = await ref
          .read(homeRepositoryProvider)
          .fetchRoadmapDays(behind);
      if (!ref.mounted) return;
      state = AsyncData<RoadmapDaysState>(
        RoadmapDaysState(behind: behind, days: days ?? now.days),
      );
    } on HomeUnavailable {
      if (!ref.mounted) return;
      state = AsyncData<RoadmapDaysState>(
        RoadmapDaysState(behind: behind, days: now.days, moreFailed: true),
      );
    }
  }

  /// The first read failed: read again.
  void retry() => ref.invalidateSelf();
}
