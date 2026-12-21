import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../../pricing/domain/consistency_reward.dart'
    show ConsistencyPrice, RewardSurface;
import '../../../../pricing/presentation/widgets/consistency_reward_section.dart';
import '../../../application/contest_controllers.dart';
import '../../../domain/contest_repository.dart';
import 'rail_card.dart';

/// The meter as every surface reads it: null while loading AND on any error,
/// even one that still carries the last good meter. In Riverpod 3 a failed
/// re-read (after a task's `refreshContestStanding`, or on resume) keeps the
/// old value, which would show a figure missing the XP just earned; the web
/// hides the card whenever `isError` is true, and so do we.
///
/// Deliberate deviation for the stats bar: both of its call sites read the
/// figure through here too, so a failed re-read hides the stats-bar percent
/// along with the card. The web's StatsBar (`consistencyFigure(
/// useConsistency().data)`) keeps React Query's last good `data` and goes on
/// showing the stale percent, which then links to a `#consistency` card that
/// is no longer there. Here the figure scrolls to the card as well, so a
/// figure without its card would be a dead link to a stale number; the two
/// hide together instead.
ConsistencyView? watchConsistency(WidgetRef ref) {
  final AsyncValue<ConsistencyView> meter = ref.watch(
    contestConsistencyProvider,
  );
  return meter.hasError ? null : meter.value;
}

/// The consistency meter's card: how much of the contest XP on offer the
/// learner earned this billing month (`GET /contest/consistency`). The
/// Landing-style boards' ink card: a large percent over the kit's meter
/// ticks, Plexa beside it, the sum it came from, today's share and any
/// notes. The web's `ConsistencyCard`.
///
/// Renders NOTHING while loading, on an error (even a failed re-read that
/// still holds an older meter — see [watchConsistency]), and in the states off,
/// no_contest and not_joined — the meter is a quiet addition, never a wall.
///
/// The meter's own lines name no rupee. A price appears only in the
/// consistency reward under them (ConsistencyRewardSection), and only while
/// `price.live` — for a UPI AutoPay learner the reward applies to.
class ConsistencyCard extends ConsumerWidget {
  const ConsistencyCard({this.path, this.art, super.key});

  /// The path, for the notes today's own levels call for. Null while it
  /// loads.
  final ContestPath? path;

  /// Plexa beside the figure (96px wide): the page's moment, else her
  /// still over the lesson.
  final Widget? art;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ConsistencyView? view = watchConsistency(ref);
    if (view == null || view.state.isHidden) return const SizedBox.shrink();

    final ConsistencyFigure? figure = view.figure;
    final List<String> lines = consistencyLines(view, path);
    final Widget? side = art;
    return SizedBox(
      width: double.infinity,
      child: LandingPanel(
        tone: PanelTone.ink,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Semantics(
                          header: true,
                          child: Text(
                            'Consistency this month',
                            style: railTitle,
                          ),
                        ),
                        if (figure != null) ...<Widget>[
                          const SizedBox(height: 12),
                          Semantics(
                            label:
                                '${figure.percent.clamp(0, 100)}% consistency '
                                'this month',
                            excludeSemantics: true,
                            child: Text(
                              '${figure.percent.clamp(0, 100)}%',
                              style:
                                  LandingType.display(
                                    44,
                                    height: 1,
                                    em: -0.04,
                                  ).copyWith(
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // The board's meter, as drawn: the line it is
                          // measured against is said in words under the
                          // card, not marked on it.
                          MeterTicks(
                            percent: figure.percent.clamp(0, 100).toDouble(),
                            count: 32,
                            height: 34,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (side != null) ...<Widget>[
                    const SizedBox(width: 12),
                    ExcludeSemantics(child: SizedBox(width: 96, child: side)),
                  ],
                ],
              ),
            ),
            if (lines.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (int i = 0; i < lines.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: 6),
                      Text(lines[i], style: railMuted),
                    ],
                  ],
                ),
              ),
            // The consistency reward (25 Nov 2026): only for a UPI AutoPay
            // learner with a debit coming, and only while the reward applies
            // to them — nobody else is shown a price.
            if (view.price case final ConsistencyPrice price when price.live)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: LandingColors.hairline),
                  ),
                ),
                child: ConsistencyRewardSection(
                  surface: RewardSurface.card,
                  estimateConsented: price.consented,
                  nextDebitAt: price.nextDebitAt,
                  fixed: price.fixed,
                  estimate: price.estimate,
                  fixesAt: price.fixesAt,
                  fixing: price.fixing,
                  minDays: price.minDays,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
