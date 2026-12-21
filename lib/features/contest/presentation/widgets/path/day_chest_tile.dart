import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../application/day_reward_controllers.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import 'chain.dart';
import 'level_glyphs.dart';
import 'path_node.dart';

/// The words the "Day complete" chest says — the web's
/// `lib/contest-day-reward.ts` lines, mirrored.
abstract final class DayChestWords {
  static const String title = 'Day complete';
  static const String locked = 'Finish today’s levels to open it';
  static const String ready = 'Tap to collect';
  static const String collected = 'Collected';
  static const String paused =
      'Your XP is paused, so today’s chest earns nothing';
  static const String opening = 'Opening…';

  /// After a tap that found scoring paused.
  static const String pausedAfterTap =
      'Your XP is paused, so this chest earned nothing';
}

/// The kicker: "Day complete · +50 XP" (gold once collected).
String dayChestKicker(PathNode node) => node.points > 0
    ? '${DayChestWords.title} · +${formatCount(node.points)} XP'
    : DayChestWords.title;

/// The line under it, by state — the server's detail first.
String dayChestLine(PathNode node) {
  final String? detail = node.detail;
  if (detail != null && detail.trim().isNotEmpty) return detail;
  return switch (node.state) {
    PathNodeState.done => DayChestWords.collected,
    PathNodeState.today => DayChestWords.ready,
    PathNodeState.unavailable => DayChestWords.paused,
    _ => DayChestWords.locked,
  };
}

/// What a screen reader hears for the chest.
String dayChestSpoken(PathNode node) {
  final NodeProgress? p = node.dayReward;
  final String progress = p != null && p.required > 0 && !_collected(node)
      ? ' ${p.done} of ${p.required} levels done.'
      : '';
  return '${dayChestKicker(node)}. ${dayChestLine(node)}.$progress';
}

bool _collected(PathNode node) => node.state == PathNodeState.done;

/// "Day complete" on the chain (owner, 1 Dec 2026; the web's `DayChestItem`):
/// a tile like the lesson chest, after the day's last level. Locked until
/// every level the day asks for is done; then a lavender ring and one tap
/// collects it (`POST /contest/day-reward`); gold once collected. Never a
/// level: no number, never START, never counted.
class DayChestTile extends ConsumerWidget {
  const DayChestTile({
    required this.node,
    required this.side,
    required this.labelWidth,
    super.key,
  });

  final PathNode node;
  final LabelSide side;
  final double labelWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DayRewardBusy busy = ref.watch(dayRewardActionsProvider);
    // Between the answer and the path's re-read the node still says
    // `today`: the answer decides, so a second tap never fires.
    final bool answered = busy.answeredFor(node.id);
    final bool paused = answered && busy.lastStatus == DayRewardStatus.paused;
    final bool collected = _collected(node) || (answered && !paused);
    final bool ready =
        node.state == PathNodeState.today && !collected && !paused;
    final String? error = ready ? busy.error : null;
    final String line = busy.busy && ready
        ? DayChestWords.opening
        : paused
        ? DayChestWords.pausedAfterTap
        : collected
        ? DayChestWords.collected
        : error ?? dayChestLine(node);

    final Widget tile = ChainTile(
      glyph: LevelGlyphs.chest,
      lit: collected,
      side: side,
      labelWidth: labelWidth,
      kicker: <InlineSpan>[
        TextSpan(
          text: dayChestKicker(node),
          style: collected ? const TextStyle(color: LandingColors.xp) : null,
        ),
      ],
      name: line,
    );

    if (!ready) {
      return Semantics(
        liveRegion: answered,
        label: paused
            ? '${DayChestWords.title}. ${DayChestWords.pausedAfterTap}.'
            : collected
            ? '${dayChestKicker(node)}. ${DayChestWords.collected}.'
            : dayChestSpoken(node),
        excludeSemantics: true,
        child: tile,
      );
    }
    return Semantics(
      button: true,
      enabled: !busy.busy,
      label: busy.busy ? DayChestWords.opening : dayChestSpoken(node),
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey<String>('day-chest-collect'),
        behavior: HitTestBehavior.opaque,
        onTap: busy.busy
            ? null
            : () => ref.read(dayRewardActionsProvider.notifier).collect(),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LandingColors.lavender, width: 2),
          ),
          child: tile,
        ),
      ),
    );
  }
}
