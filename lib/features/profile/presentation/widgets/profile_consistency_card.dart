import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../contest/application/contest_controllers.dart';
import '../../../contest/domain/contest_consistency.dart';
import '../../../pricing/domain/consistency_reward.dart';
import '../../../pricing/presentation/widgets/consistency_reward_section.dart';

/// "Consistency this month" — LandingProfile's glass card (the web's
/// `ConsistencyCompact`): the meter's percent and its ticks while it
/// measures, "Nothing on offer yet this month." before anything was on
/// offer, and nothing at all while the meter is off or the person has no
/// levels running. The consistency reward follows only while it applies to
/// the account (`price.live`) — nobody else is shown a price.
class ProfileConsistencyCard extends ConsumerWidget {
  const ProfileConsistencyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ConsistencyView? view = ref.watch(contestConsistencyProvider).value;
    if (view == null || view.state.isHidden) return const SizedBox.shrink();
    final int? percent = view.state == ConsistencyState.measuring
        ? view.percent?.clamp(0, 100)
        : null;
    final ConsistencyPrice? price = view.price;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LandingPanel(
        tone: PanelTone.glass,
        radius: 28,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Consistency this month',
                        style: LandingType.mono(14, color: LandingColors.ink62),
                      ),
                    ),
                  ),
                  if (percent != null)
                    Text(
                      '$percent%',
                      style: LandingType.display(24).copyWith(
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (percent != null)
              MeterTicks(percent: percent.toDouble(), count: 46, height: 28)
            else
              Text(
                'Nothing on offer yet this month.',
                style: LandingType.body(
                  14,
                  height: 1.5,
                  color: LandingColors.ink62,
                ),
              ),
            if (price != null && price.live) ...<Widget>[
              const SizedBox(height: 10),
              ConsistencyRewardSection(
                surface: RewardSurface.card,
                estimateConsented: price.consented,
                nextDebitAt: price.nextDebitAt,
                fixed: price.fixed,
                estimate: price.estimate,
                fixesAt: price.fixesAt,
                fixing: price.fixing,
                minDays: price.minDays,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
