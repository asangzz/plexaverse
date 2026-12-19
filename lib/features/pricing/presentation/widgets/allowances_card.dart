import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/allowance.dart';

/// "What every plan includes" — one row per AI feature, with its allowance
/// (the web's `/pricing` panel of the same name, `Panel tone="ink"`).
///
/// Replaced the "Daily XP Budget" card when wallet XP was retired. The rows
/// come from `GET /user/allowances`, the same table the server's gates count
/// against, so this cannot promise more than the product allows. When that
/// read fails the static defaults stand in, and the "left today" line is
/// dropped because the fallback knows nothing about this user.
///
/// Self-contained, so it reads the same on Pricing and inside a sheet.
class AllowancesCard extends StatelessWidget {
  const AllowancesCard({required this.table, super.key});

  final AllowanceTable table;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      tone: PanelTone.ink,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text('What every plan includes', style: LandingType.h3),
          ),
          const SizedBox(height: 4),
          // India time for everyone: the server counts on IST so a user
          // cannot reset their own limits by changing their timezone.
          Text(
            'Daily allowances reset at midnight India time (IST), weekly ones '
            'on Sunday, monthly ones on the 1st.',
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 16),
          for (final Allowance row in table.rows)
            _AllowanceRow(allowance: row, showRemaining: table.live),
        ],
      ),
    );
  }
}

class _AllowanceRow extends StatelessWidget {
  const _AllowanceRow({required this.allowance, required this.showRemaining});

  final Allowance allowance;
  final bool showRemaining;

  @override
  Widget build(BuildContext context) {
    final String? left = showRemaining ? allowance.remainingLabel : null;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: LandingColors.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Text(
                allowance.label,
                style: LandingType.body(15, color: LandingColors.ink88),
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  allowance.amountLabel,
                  style: LandingType.body(15, weight: FontWeight.w700),
                ),
                if (left != null)
                  Text(
                    left,
                    style: LandingType.body(13, color: LandingColors.ink55),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
