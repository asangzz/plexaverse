import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/contest_repositories.dart';
import '../domain/contest_repository.dart';
import 'contest_controllers.dart';

part 'day_reward_controllers.g.dart';

/// Collecting today's "Day complete" chest, or the refusal it met — the
/// web's `useCollectDayReward`.
class DayRewardBusy {
  const DayRewardBusy({
    this.busy = false,
    this.error,
    this.lastPaid,
    this.lastStatus,
    this.lastDayKey,
  });

  final bool busy;

  /// The server's sentence for the last refused tap.
  final String? error;

  /// What the last collect paid, for the tile's spoken line.
  final int? lastPaid;

  /// How the last collect ended, and for which contest day — so the tile is
  /// not tappable again between the answer and the path's re-read (the
  /// web's `DayChestItem` guard).
  final DayRewardStatus? lastStatus;
  final String? lastDayKey;

  /// The chest of [nodeId] was already answered on this visit.
  bool answeredFor(String nodeId) {
    final String? day = lastDayKey;
    return lastStatus != null &&
        day != null &&
        day.isNotEmpty &&
        nodeId.startsWith(day);
  }
}

/// `POST /contest/day-reward`: one tap collects the chest. A success re-reads
/// everything XP moves (the standing, the path, the meter); a refusal that
/// means the path moved (LOCKED, NOT_OPEN) re-reads the path, so the tile
/// shows the state the server holds.
@riverpod
class DayRewardActions extends _$DayRewardActions {
  @override
  DayRewardBusy build() => const DayRewardBusy();

  Future<DayRewardResult?> collect() async {
    if (state.busy) return null;
    state = const DayRewardBusy(busy: true);
    final link = ref.keepAlive();
    try {
      final DayRewardResult result = await ref
          .read(contestRepositoryProvider)
          .collectDayReward();
      refreshContestStanding(ref.invalidate);
      if (ref.mounted) {
        state = DayRewardBusy(
          lastPaid: result.pointsApplied,
          lastStatus: result.status,
          lastDayKey: result.dayKey,
        );
      }
      return result;
    } on Object catch (e) {
      if (e is ContestLocked || e is ContestNotOpen || e is ContestWrongDay) {
        ref.invalidate(contestPathProvider);
      }
      if (ref.mounted) state = DayRewardBusy(error: contestMessage(e));
      return null;
    } finally {
      link.close();
    }
  }
}
