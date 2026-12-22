import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/plan_offer.dart';
import '../../domain/pricing.dart';

/// The plan's name as the board's header and the web's `PLANS` say it:
/// "Plexaverse Personal", "Plexaverse Company".
String planDisplayName(PricingPlan plan) => plan.id == PricingPlan.company.id
    ? 'Plexaverse Company'
    : 'Plexaverse Personal';

/// The board's foot for one plan (LandingPlan): the white button and the
/// payment terms under it — the web's `/pricing` CTA block.
///
/// ## What the button says
///
/// The server's offer, never the board's sample "Start for ₹1" (the web's
/// owner rule of 30 Nov 2026): "Start my free month", "Set up autopay ·
/// ₹399/mo", or the 30-day pass. The terms under it are the offer's — the ₹1
/// that comes back, the first debit, Stop autopay — in the words of
/// `autopay_copy.dart`, which are the web's word for word (§4.4).
///
/// Until the offer is in, the button waits; when it cannot be worked out, the
/// block is a retry — never a guess at the pass, because the server may owe
/// this person a free month. While a mandate is live ([autopayLive]) there is
/// nothing to buy, and the block says where the mandate is managed. An India
/// buyer with no GST State on record is asked it here, in the button's place
/// ([stateAsk]), before the checkout opens.
class PlanCta extends StatelessWidget {
  const PlanCta({
    required this.plan,
    required this.pricing,
    required this.offer,
    required this.onCheckout,
    this.offerFailed = false,
    this.retrying = false,
    this.onRetry,
    this.autopayLive = false,
    this.busy = false,
    this.stateAsk,
    this.showName = false,
    super.key,
  });

  final PricingPlan plan;

  /// Null while the prices are loading or could not be read.
  final PlanPricing? pricing;

  /// Null while the offer is loading, or when it could not be worked out
  /// ([offerFailed]).
  final PlanOffer? offer;

  /// Starts the checkout the [offer] describes. Null disables the button.
  final VoidCallback? onCheckout;

  /// The price or the offer could not be read or worked out: a retry.
  final bool offerFailed;

  /// The retry is running.
  final bool retrying;
  final VoidCallback? onRetry;

  /// UPI AutoPay is running on this account (the personal plan).
  final bool autopayLive;

  /// This plan's checkout is open.
  final bool busy;

  /// The buyer's GST State, asked in place of the button before the
  /// checkout opens. Null when it is not being asked.
  final Widget? stateAsk;

  /// Name the plan over its button — only when more than one is offered.
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final PlanOffer? offer = this.offer;
    final PlanOffer? autopay = offer != null && offer.recurring ? offer : null;
    final ({String pill, String line, String cta, String ctaNote})? card =
        autopay == null ? null : autopayCardCopy(autopay);

    final Widget action;
    if (autopayLive) {
      // UPI AutoPay is running: nothing to buy here, and the server would
      // refuse a second plan. Say where it is managed instead.
      action = const _AutopayLiveNote();
    } else if (offerFailed) {
      action = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              'We could not load your price. Try again in a moment.',
              textAlign: TextAlign.center,
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink88,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _BoardButton(
            label: retrying ? 'Trying again…' : 'Try again',
            busy: retrying,
            onPressed: retrying ? null : onRetry,
          ),
        ],
      );
    } else if (stateAsk != null) {
      action = Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: stateAsk,
      );
    } else {
      action = _BoardButton(
        label: busy
            ? 'Opening…'
            : offer == null
            ? 'Loading…'
            : card != null
            ? card.cta
            : 'Get the 30-day pass · ${offer.priceLabel}',
        busy: busy || offer == null,
        onPressed: offer == null || busy ? null : onCheckout,
      );
    }

    final String? terms = offer == null || autopayLive || offerFailed
        ? null
        : _terms(offer, autopay, card);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showName) ...<Widget>[
            Text(
              planDisplayName(plan),
              style: LandingType.mono(13, color: LandingColors.ink55),
            ),
            const SizedBox(height: 10),
          ],
          action,
          if (terms != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(terms, textAlign: TextAlign.center, style: LandingType.small),
          ],
        ],
      ),
    );
  }

  /// The terms as the board sets them under the button: where the price
  /// is from and its tax, how it is paid, the ₹1 that comes back, the first
  /// debit and Stop autopay — the web's sentence, part for part.
  String _terms(
    PlanOffer offer,
    PlanOffer? autopay,
    ({String pill, String line, String cta, String ctaNote})? card,
  ) {
    final PlanPricing? p = pricing;
    final String where = p != null && !p.isIndia
        ? 'Prices shown in ${p.currency} · 18% GST excluded'
        : 'India · GST included';
    final StringBuffer out = StringBuffer(
      '$where · ${card?.line ?? 'Paid once, no renewal'}.',
    );
    if (autopay != null && autopay.kind == MandateKind.deferred) {
      out.write(
        ' ₹${inr(autopay.registrationRupees)} today, '
        '${autopay.registrationRefunded ? 'refunded' : 'not refunded'}.',
      );
    }
    if (card != null && !busy) out.write(' ${card.ctaNote}.');
    if (card != null) out.write(' Stop autopay any time.');
    return out.toString();
  }
}

/// The board's white button: the page's one primary, 54px, full width.
class _BoardButton extends StatelessWidget {
  const _BoardButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 54),
    child: PrimaryButton(
      label: label,
      busy: busy,
      size: LandingButtonSize.lg,
      expand: true,
      onPressed: onPressed,
    ),
  );
}

/// The block's place while UPI AutoPay runs — the web's "UPI AutoPay is on",
/// whose "Settings → Billing" is a link to Plan & billing; here the note
/// opens it.
class _AutopayLiveNote extends StatelessWidget {
  const _AutopayLiveNote();

  @override
  Widget build(BuildContext context) {
    final TextStyle line = LandingType.body(
      14,
      height: 1.6,
      color: LandingColors.ink62,
    );
    return LandingPressable(
      onTap: () => context.push(ZaveRoutes.settingsBilling),
      semanticLabel:
          'UPI AutoPay is on. Your next payment and Stop autopay are in '
          'Settings → Billing.',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: LandingColors.glassLine),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'UPI AutoPay is on',
                textAlign: TextAlign.center,
                style: LandingType.body(16, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    const TextSpan(
                      text: 'Your next payment and Stop autopay are in ',
                    ),
                    TextSpan(
                      text: 'Settings → Billing',
                      style: line.copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: LandingColors.ink62,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
                textAlign: TextAlign.center,
                style: line,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One plan, priced for this user's country — the live extra under the
/// board: what the plan is, what it costs and how it is paid, and what it
/// includes (the web's plan panel, `Panel tone="ink"`).
///
/// The card no longer carries an XP figure. A plan used to credit 11,000
/// wallet XP; since 10 Nov 2026 it pays for every AI feature directly, up to
/// the allowances listed once under the cards.
///
/// The figure is the offer's once it is in — a running mandate's own monthly
/// price while UPI AutoPay is live, never the pass the offer falls back to.
/// Until the offer is in, the figure is a skeleton; when it cannot be worked
/// out, it is left out (the retry is on the button above).
class PlanCard extends StatelessWidget {
  const PlanCard({
    required this.plan,
    required this.pricing,
    required this.offer,
    this.offerFailed = false,
    this.autopayLive = false,
    this.liveMonthlyRupees,
    super.key,
  });

  final PricingPlan plan;

  /// Null while the prices are loading or could not be read.
  final PlanPricing? pricing;

  /// Null while the offer is loading, or when it could not be worked out.
  final PlanOffer? offer;
  final bool offerFailed;

  /// UPI AutoPay is running on this account (the personal plan).
  final bool autopayLive;

  /// The running mandate's monthly price, in rupees (the server's).
  final num? liveMonthlyRupees;

  @override
  Widget build(BuildContext context) {
    final PlanOffer? offer = this.offer;
    final PlanOffer? autopay = offer != null && offer.recurring ? offer : null;
    final ({String pill, String line, String cta, String ctaNote})? card =
        autopay == null ? null : autopayCardCopy(autopay);
    final String? kept = autopay == null || autopayLive
        ? null
        : keptFreeMonthLine(autopay);
    final PlanPricing? pricing = this.pricing;
    final String? taxLine = pricing == null
        ? null
        : 'Prices in ${pricing.currency} · ${pricing.taxNote}';

    final List<Widget> price;
    if (autopayLive) {
      final num? monthly = liveMonthlyRupees;
      price = <Widget>[
        if (monthly != null)
          _Figure(figure: '₹${inr(monthly)}', per: '/month', note: taxLine),
        const _PlanChip('UPI AutoPay'),
      ];
    } else if (offer != null) {
      price = <Widget>[
        _Figure(
          figure: '${offer.symbol}${inr(offer.price)}',
          per: autopay != null ? '/month' : '/30 days',
          note: taxLine,
        ),
        _PlanChip(card?.pill ?? '30-day pass'),
        // The owner rule of 21 Nov 2026: a free month kept after a stop,
        // and how to continue.
        if (kept != null)
          Text(
            kept,
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink88,
            ),
          ),
        // The competitor anchor is an INR comparison. Quoting rupees at
        // someone paying in dollars is noise, so the web gates it on India
        // and so does this.
        if (plan.comparator != null && pricing != null && pricing.isIndia)
          Text(
            'vs. ${plan.comparator!}',
            style: LandingType.body(
              13,
              height: 1.6,
              color: LandingColors.ink55,
            ),
          ),
      ];
    } else if (!offerFailed) {
      price = const <Widget>[
        LandingSkeletonGroup(
          label: 'Loading the price',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              LandingSkeleton(width: 144, height: 44, radius: 14),
              SizedBox(height: 8),
              LandingSkeleton(width: 112, height: 28, radius: 999),
            ],
          ),
        ),
      ];
    } else {
      price = const <Widget>[];
    }

    return LandingPanel(
      tone: PanelTone.ink,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              planDisplayName(plan),
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            plan.tagline,
            style: LandingType.body(
              14,
              height: 1.5,
              color: LandingColors.ink55,
            ),
          ),
          if (price.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            for (int i = 0; i < price.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 12),
              price[i],
            ],
          ],
          const SizedBox(height: 16),
          const DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: LandingColors.hairline)),
            ),
            child: SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < plan.features.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            if (plan.features[i] == PricingPlan.inheritanceRow)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  PricingPlan.inheritanceRow,
                  style: LandingType.mono(13, color: LandingColors.ink55),
                ),
              )
            else
              _FeatureRow(label: plan.features[i]),
          ],
          for (final String locked in plan.lockedFeatures) ...<Widget>[
            const SizedBox(height: 10),
            _FeatureRow(label: locked, locked: true),
          ],
        ],
      ),
    );
  }
}

/// The plan's price: Manrope 44 and its period beside it, and under it the
/// currency and its tax ([note] — the old page's geo pill, in words).
class _Figure extends StatelessWidget {
  const _Figure({required this.figure, required this.per, this.note});

  final String figure;
  final String per;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Flexible(
            child: Text(
              figure,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LandingType.display(
                44,
                weight: FontWeight.w800,
                em: -0.04,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(per, style: LandingType.body(15, color: LandingColors.ink62)),
        ],
      ),
      if (note != null) ...<Widget>[
        const SizedBox(height: 6),
        Text(note!, style: LandingType.small),
      ],
    ],
  );
}

/// How the plan is paid, as a glass chip ("First 30 days free", "30-day
/// pass", "UPI AutoPay").
class _PlanChip extends StatelessWidget {
  const _PlanChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Text(label, style: LandingType.body(14, weight: FontWeight.w600)),
    ),
  );
}

/// One feature line. Included features tick in lavender; locked ones are a
/// short rule and struck through at white/50, named as the Company plan's
/// for a screen reader, exactly as on the web.
class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.label, this.locked = false});

  final String label;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = LandingType.body(
      15,
      height: 1.45,
      color: locked ? LandingColors.ink50 : LandingColors.ink88,
    );
    return Semantics(
      label: locked ? '$label (Company plan only)' : label,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (locked)
            Container(
              width: 16,
              height: 1,
              margin: const EdgeInsets.only(top: 10.5),
              color: const Color(0x66FFFFFF),
            )
          else
            const Padding(
              padding: EdgeInsets.only(top: 3),
              child: LandingIcon(
                LandingIcons.check,
                size: 16,
                color: LandingColors.lavender,
              ),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: locked
                  ? style.copyWith(
                      decoration: TextDecoration.lineThrough,
                      decorationColor: LandingColors.ink50,
                    )
                  : style,
            ),
          ),
        ],
      ),
    );
  }
}
