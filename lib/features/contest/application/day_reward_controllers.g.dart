// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'day_reward_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `POST /contest/day-reward`: one tap collects the chest. A success re-reads
/// everything XP moves (the standing, the path, the meter); a refusal that
/// means the path moved (LOCKED, NOT_OPEN) re-reads the path, so the tile
/// shows the state the server holds.

@ProviderFor(DayRewardActions)
final dayRewardActionsProvider = DayRewardActionsProvider._();

/// `POST /contest/day-reward`: one tap collects the chest. A success re-reads
/// everything XP moves (the standing, the path, the meter); a refusal that
/// means the path moved (LOCKED, NOT_OPEN) re-reads the path, so the tile
/// shows the state the server holds.
final class DayRewardActionsProvider
    extends $NotifierProvider<DayRewardActions, DayRewardBusy> {
  /// `POST /contest/day-reward`: one tap collects the chest. A success re-reads
  /// everything XP moves (the standing, the path, the meter); a refusal that
  /// means the path moved (LOCKED, NOT_OPEN) re-reads the path, so the tile
  /// shows the state the server holds.
  DayRewardActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dayRewardActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dayRewardActionsHash();

  @$internal
  @override
  DayRewardActions create() => DayRewardActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DayRewardBusy value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DayRewardBusy>(value),
    );
  }
}

String _$dayRewardActionsHash() => r'374accf1f606365ab8d993e924e5a2a0ebce4bee';

/// `POST /contest/day-reward`: one tap collects the chest. A success re-reads
/// everything XP moves (the standing, the path, the meter); a refusal that
/// means the path moved (LOCKED, NOT_OPEN) re-reads the path, so the tile
/// shows the state the server holds.

abstract class _$DayRewardActions extends $Notifier<DayRewardBusy> {
  DayRewardBusy build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<DayRewardBusy, DayRewardBusy>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DayRewardBusy, DayRewardBusy>,
              DayRewardBusy,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
