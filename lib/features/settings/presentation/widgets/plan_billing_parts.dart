import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../contest/application/contest_controllers.dart'
    show contestConsistencyProvider;
import '../../../contest/domain/contest_consistency.dart' show ConsistencyView;
import '../../../pricing/application/consistency_reward_controller.dart';
import '../../../pricing/application/pricing_controller.dart'
    show taxDocumentsProvider;
import '../../../pricing/domain/autopay.dart';
import '../../../pricing/domain/consistency_reward.dart';
import '../../../pricing/domain/plan_offer.dart';
import '../../../pricing/domain/tax_document.dart';
import '../../domain/plan_billing.dart';
import 'tax_documents_list.dart' show showTaxDocumentSheet;

/// Plan & billing's hero parts, drawn to the "Landing style" billing boards
/// (LandingBilling, LandingBillingStatus, LandingBillingAutopayOff) and the
/// live web `BillingPanel`: the big headline, the free month's (or a pass's)
/// bar, the next debit's box, the plan on hold and the "Continue after …"
/// link for a pass or given time.
///
/// BILLING COPY: no XP, level or game words, never "cancel any time".

/// The hero's headline — the board's 34px display line.
class PlanHeadline extends StatelessWidget {
  const PlanHeadline(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: LandingType.display(34, em: -0.045, lineHeight: 37),
    ),
  );
}

/// The free month's (or a pass's) bar: 8px, lavender on the dock tile, with
/// its dates under it. One accessible name for the whole bar.
class PlanBar extends StatelessWidget {
  const PlanBar({
    required this.percent,
    required this.label,
    required this.start,
    required this.end,
    this.today,
    super.key,
  });

  final int percent;
  final String label;
  final String start;
  final String? today;
  final String end;

  @override
  Widget build(BuildContext context) {
    final TextStyle dates = LandingType.body(
      13,
      lineHeight: 18,
      color: LandingColors.ink62,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          label: label,
          value: '$percent%',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 8,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  const ColoredBox(color: LandingColors.dockTile),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (percent.clamp(2, 100)) / 100,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: LandingColors.lavender,
                        borderRadius: BorderRadius.all(Radius.circular(999)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(start, style: dates),
              if (today != null) Text(today!, style: dates),
              Text(end, style: dates),
            ],
          ),
        ),
      ],
    );
  }
}

/// A billing card's title — the boards' JetBrains Mono 16 / 500 / 1.45
/// ("Invoices", "What's left", "GST State"; the web's `MonoTitle`), a
/// semantics header.
class BillingMonoTitle extends StatelessWidget {
  const BillingMonoTitle(this.text, {this.size = 16, super.key});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: LandingType.mono(
        size,
        weight: FontWeight.w500,
        em: -0.01,
        height: 1.45,
      ),
    ),
  );
}

/// The boards' glass pill (View or print, Download): 48 tall, 20 in,
/// 15 / 600, a 16% line on glass, an optional leading line icon — the web's
/// `GLASS_PILL`.
class BillingGlassPill extends StatelessWidget {
  const BillingGlassPill({
    required this.label,
    required this.onPressed,
    this.glyph,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final LandingGlyph? glyph;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onPressed,
    semanticLabel: semanticLabel ?? label,
    builder: (BuildContext context, bool pressed) => ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          border: Border.all(color: LandingColors.ghostLine),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (glyph != null) ...<Widget>[
              LandingIcon(glyph!, size: 18),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: LandingType.body(15, weight: FontWeight.w600, height: 1.2),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The glass box inside the hero (the next debit, what stays open): 20px
/// radius, 14/16 in. [dashed] draws the board's quieter outline.
class GlassBox extends StatelessWidget {
  const GlassBox({required this.child, this.highlight = false, super.key});

  final Widget child;

  /// Opened from the debit's notice: white line on black.
  final bool highlight;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: highlight ? LandingColors.black : LandingColors.glass,
      border: Border.all(
        color: highlight ? LandingColors.white : LandingColors.glassLine,
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}

/// The next debit's box. Before the price is fixed with the reward live: "at
/// most ₹399" and, while the switch is on, the meter's estimate; once fixed
/// (72h before): the exact amount, as in our notice, and its breakdown — the
/// web's `NextDebit`.
class NextDebitBox extends ConsumerWidget {
  const NextDebitBox({
    required this.status,
    this.fromNotice = false,
    super.key,
  });

  final AutopayStatus status;
  final bool fromNotice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AutopayStatus data = status;
    final ConsistencyRewardStatus? reward = data.consistencyReward;
    final bool rewardLive = reward?.live == true;
    final bool fixed = data.nextChargePriceFixed;
    // The switch is read only while the reward can still move the price.
    final bool consented = rewardLive && !fixed
        ? (ref
                  .watch(consistencyRewardConsentControllerProvider)
                  .value
                  ?.consented ??
              reward?.consented ??
              false)
        : false;
    // The meter is read only while it can change the line: the reward live,
    // switched on, and the price not fixed yet.
    final AsyncValue<ConsistencyView>? meter = rewardLive && consented && !fixed
        ? ref.watch(contestConsistencyProvider)
        : null;
    final ConsistencyPrice? price = meter == null || meter.hasError
        ? null
        : meter.value?.price;

    final DateTime next = data.nextChargeAt!;
    final int amountPaise =
        data.nextChargeAmountPaise ?? data.monthlyPaise ?? 39900;
    final int basePaise =
        data.nextChargeBasePaise ?? data.monthlyPaise ?? amountPaise;
    final bool atMost = rewardLive && !fixed;
    final EstimatedDebitPrice? estimate = atMost && (price?.live ?? false)
        ? price!.estimate
        : null;
    final DateTime? fixesAt = price?.fixesAt;

    final String line;
    if (fixed) {
      line =
          'Including GST. Exactly this amount is taken, the same as in our '
          'notice.';
    } else if (estimate != null && estimate.reason == 'discounted') {
      line =
          'Including GST. About ${rupeesFromPaise(estimate.amountPaise)} '
          'with your consistency reward (estimate).'
          '${fixesAt != null ? ' We fix the amount on ${istDay(fixesAt)} and send you a notice that day.' : ''}';
    } else if (atMost) {
      line = fixesAt != null
          ? 'Including GST. We fix the amount on ${istDay(fixesAt)} and send '
                'you a notice that day.'
          : 'Including GST. We fix the amount 3 days before and send you a '
                'notice that day.';
    } else {
      line = 'Including GST. We send you a notice before it is taken.';
    }
    final String figure = atMost
        ? 'at most ${rupeesFromPaise(basePaise)}'
        : rupeesFromPaise(amountPaise);
    final String breakdown = reward?.breakdown ?? '';

    return GlassBox(
      highlight: fromNotice,
      child: Semantics(
        container: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (fromNotice) ...<Widget>[
              const LandingChip(
                label: 'From your notice',
                dot: LandingColors.xp,
              ),
              const SizedBox(height: 8),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${istDay(next)} · ${data.inTrial ? 'first debit' : 'next debit'}',
                    style: LandingType.body(
                      16,
                      weight: FontWeight.w700,
                      lineHeight: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  figure,
                  style: LandingType.display(
                    fixed ? 28 : 20,
                    em: -0.02,
                    lineHeight: fixed ? 32 : 24,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              line,
              style: LandingType.body(
                13,
                lineHeight: 21,
                color: LandingColors.ink62,
              ),
            ),
            if (fixed && breakdown.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                breakdown,
                style: LandingType.body(
                  13,
                  lineHeight: 21,
                  color: LandingColors.ink62,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Plan on hold: a UPI AutoPay debit was not taken and the plan stopped —
/// the board's "Your plan is on hold" with the bank's reason as far as it
/// tells, and what stays open. The way back is drawn under it by the panel.
class PlanOnHold extends StatelessWidget {
  const PlanOnHold({required this.hold, super.key});

  final AutopayHold hold;

  @override
  Widget build(BuildContext context) {
    Widget box(String title, String body, {required bool dashed}) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: dashed ? null : LandingColors.glass,
        border: Border.all(
          color: dashed ? LandingColors.ghostLine : LandingColors.glassLine,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              title,
              style: LandingType.mono(
                13,
                lineHeight: 19,
                color: LandingColors.ink88,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: LandingType.body(
              14,
              lineHeight: 22,
              color: LandingColors.ink62,
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const PlanHeadline('Your plan is on hold'),
        const SizedBox(height: 12),
        Text(
          holdSummary(hold),
          style: LandingType.body(
            15,
            lineHeight: 24,
            color: LandingColors.ink88,
          ),
        ),
        const SizedBox(height: 14),
        box(
          'Still open',
          'Your daily lessons, roadmap and calendar.',
          dashed: false,
        ),
        const SizedBox(height: 10),
        box(
          'Stopped until you restart',
          'AI posts and images, news searches and Business English calls.',
          dashed: true,
        ),
      ],
    );
  }
}

/// "Continue after 25 Dec with UPI AutoPay ›" for a pass or given time — a
/// link to the plans, nothing set up here. The terms are the offer's own
/// sentence ([autopayTerms]).
class ContinueWithAutopay extends StatelessWidget {
  const ContinueWithAutopay({
    required this.until,
    required this.offer,
    super.key,
  });

  final DateTime until;
  final PlanOffer offer;

  @override
  Widget build(BuildContext context) {
    final TextStyle muted = LandingType.body(
      13,
      lineHeight: 21,
      color: LandingColors.ink62,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LandingPressable(
          semanticLabel: 'Continue after ${untilDay(until)} with UPI AutoPay',
          onTap: () => context.push(ZaveRoutes.pricing),
          builder: (BuildContext context, bool pressed) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: LandingSize.hit),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: Text(
                    'Continue after ${untilDay(until)} with UPI AutoPay',
                    style: LandingType.body(
                      15,
                      weight: FontWeight.w600,
                      color: pressed
                          ? LandingColors.white
                          : LandingColors.ink88,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const LandingIcon(
                  LandingIcons.chevronRight,
                  size: 16,
                  color: LandingColors.ink88,
                ),
              ],
            ),
          ),
        ),
        Text(autopayTerms(offer), style: muted),
        const SizedBox(height: 4),
        Text('You choose; nothing happens unless you set it up.', style: muted),
      ],
    );
  }
}

/// After the first debit: "Last paid · ₹64 on 9 Dec", its GST invoice and
/// View — the web's `LastPaid`. Read from the tax documents (newest first);
/// nothing until one is there, and nothing when they cannot be read.
class LastPaidRow extends ConsumerWidget {
  const LastPaidRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<TaxDocument>? docs = ref.watch(taxDocumentsProvider).value;
    TaxDocument? last;
    for (final TaxDocument d in docs ?? const <TaxDocument>[]) {
      if (d.kind == TaxDocumentKind.invoice) {
        last = d;
        break;
      }
    }
    final TaxDocument? doc = last;
    if (doc == null) return const SizedBox.shrink();
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Last paid · ${rupeesFromPaise(doc.totalPaise)} on '
                '${istDay(doc.issuedAt)}',
                style: LandingType.body(
                  15,
                  weight: FontWeight.w700,
                  lineHeight: 22,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'GST invoice ${doc.number}',
                style: LandingType.body(
                  13,
                  lineHeight: 21,
                  color: LandingColors.ink62,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        LandingPressable(
          semanticLabel: 'View ${doc.number}',
          onTap: () => showTaxDocumentSheet(context, doc),
          builder: (BuildContext context, bool pressed) => ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: LandingSize.hit,
              minWidth: LandingSize.hit,
            ),
            child: Center(
              widthFactor: 1,
              child: ExcludeSemantics(
                child: Text(
                  'View',
                  style:
                      LandingType.body(
                        15,
                        weight: FontWeight.w600,
                        color: pressed
                            ? LandingColors.white
                            : LandingColors.ink88,
                      ).copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: LandingColors.ink45,
                      ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Under a pass's bar: "₹399 paid on 25 Nov, including GST. Nothing renews by
/// itself." — the web's `PassPaid`. The amount only from the pass's own GST
/// invoice (issued from a day before its start on); without one, only that
/// nothing renews.
class PassPaidLine extends ConsumerWidget {
  const PassPaidLine({required this.since, required this.style, super.key});

  final DateTime since;
  final TextStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<TaxDocument>? docs = ref.watch(taxDocumentsProvider).value;
    final DateTime from = since.subtract(const Duration(days: 1));
    TaxDocument? doc;
    for (final TaxDocument d in docs ?? const <TaxDocument>[]) {
      if (d.kind == TaxDocumentKind.invoice && !d.issuedAt.isBefore(from)) {
        doc = d;
        break;
      }
    }
    final TaxDocument? paid = doc;
    final String lead = paid == null
        ? ''
        : '${rupeesFromPaise(paid.totalPaise)} paid on '
              '${istDay(paid.issuedAt)}, including GST. ';
    return Text('${lead}Nothing renews by itself.', style: style);
  }
}
