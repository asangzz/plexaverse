import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/platform/checkout.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../contest/application/contest_controllers.dart'
    show contestConsistencyProvider;
import '../../../contest/domain/contest_consistency.dart';
import '../../application/billing_state_controller.dart';
import '../../application/consistency_reward_controller.dart';
import '../../application/pricing_controller.dart';
import '../../domain/consistency_reward.dart';
import '../../domain/pricing_repository.dart';
import '../widgets/allowances_card.dart';
import '../widgets/billing_state_picker.dart';
import '../widgets/plan_card.dart';
import '../widgets/referral_card.dart';
import '../../../settings/presentation/widgets/gstin_section.dart';

/// **Pricing** — the board LandingPlan, as the web's `/pricing` draws it.
///
/// The board: Back and the plan's name in mono; "The same plan at every
/// price." with "Your consistency changes what you pay, never what you get.";
/// the meter card (this month's consistency and the next debit); "What a
/// month costs"; and at the foot the white button with the payment terms
/// under it ([PlanCta]). The live extras follow, in the board's language:
/// the plan ([PlanCard]), what every plan includes ([AllowancesCard]), the
/// free part, and the referral ([ReferralCard]).
///
/// ## Real figures only (the web's owner rule of 30 Nov 2026)
///
/// - The button is the server's own offer, never the board's "Start for ₹1",
///   and the terms under it are the offer's.
/// - The consistency reward — headline, meter, list — is drawn only where it
///   applies to this account: a live UPI AutoPay mandate whose
///   `consistencyReward` is `live` (`GET /autopay/status`). The list names
///   points on the rule ([_priceAt], the web's `quoteFor`), priced from the
///   mandate's own monthly price and the server's line; "you are here" and
///   the next debit are the server's figures for this account
///   (`GET /contest/consistency` → `price`), shown only with the reward
///   switched on. With no mandate it is drawn beside an autopay OFFER that
///   carries the reward (`tokenOffer.consistencyReward`), priced from the
///   offer's own plan price, as the web does. Everyone else reads that one
///   plan pays for the AI features.
/// - Billing words: no XP, level or game words on this page.
///
/// ## How a plan is bought
///
/// Each plan is decided by its [PlanOffer] — the web's `decidePlanOffer`,
/// from `GET /geo/pricing` and `GET /payment/config`: UPI AutoPay where the
/// server quoted it (India, the personal plan), the 30-day pass everywhere
/// else (TOKEN_AUTOPAY_SPEC.md §4.1, §4.3). The checkout is
/// `razorpay_flutter`'s native sheet, run by [PlanCheckout] — the same code the
/// onboarding plan step runs. While the token rail is dark the server sends
/// no offer, and every plan sells the pass.
///
/// A price or config that cannot be read, or an offer the server could not
/// work out, is a retry — never a fallback to the pass, because the server
/// may owe this person a free month. While UPI AutoPay is live the personal
/// plan sells nothing and says where the mandate is managed.
///
/// An India buyer with no GST State on record is asked it in the button's
/// place, before the checkout opens (source `checkout`); once it is saved the
/// same checkout runs. Asked once — the next tap goes straight through.
class PricingPage extends ConsumerWidget {
  const PricingPage({super.key});

  /// Runs the checkout the [offer] describes and says what happened.
  ///
  /// Silence on a closed sheet — backing out of a payment is a decision, and
  /// the same rule the browser hand-off and the image picker follow.
  static Future<void> _buy(
    BuildContext context,
    WidgetRef ref,
    PlanOffer offer,
  ) async {
    final String? note = await ref
        .read(checkoutControllerProvider.notifier)
        .buy(offer);
    if (note == null || !context.mounted) return;
    showLandingToast(context, note);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PlanPricing> pricing = ref.watch(planPricingProvider);
    final AsyncValue<String?> brandType = ref.watch(pricingBrandTypeProvider);
    final AsyncValue<ReferralSummary> referral = ref.watch(
      referralControllerProvider,
    );
    // Never errors (it falls back to the static table), so only loading needs
    // a placeholder.
    final AsyncValue<AllowanceTable> allowances = ref.watch(
      planAllowancesProvider,
    );
    final AsyncValue<PaymentConfig> config = ref.watch(
      pricingPaymentConfigProvider,
    );
    // A failed status read is not "no mandate"; it only means the page
    // cannot say "UPI AutoPay is on". The server still refuses a second plan.
    final AsyncValue<AutopayStatus> status = ref.watch(autopayStatusProvider);
    final AutopayStatus? mandate = status.value;
    final bool autopayLive = mandate?.live ?? false;
    // Never errors (a probe that cannot answer is the platform's answer);
    // null only while the device is being asked.
    final bool? onDevice = ref.watch(upiAutopayOnDeviceProvider).value;
    final String? buying = ref.watch(checkoutControllerProvider);
    // The plan waiting on the buyer's GST State, if any.
    final String? askingState = ref.watch(billingStateAskProvider);
    final BillingState? billingState = ref.watch(billingStateProvider).value;

    final List<PricingPlan> plans = PricingPlan.forBrand(brandType.value);
    final PlanPricing? prices = pricing.value;
    final PaymentConfig? answer = config.value;
    // Never decided on half an answer, and not until the device has said
    // whether it can register UPI AutoPay: a guess either way sells the wrong
    // thing.
    final bool decided = prices != null && answer != null && onDevice != null;
    PlanOffer? offerFor(PricingPlan plan) => !decided
        ? null
        : PlanOffer.decide(
            pricing: prices,
            config: answer,
            planType: plan.id,
            upiAutopayOnDevice: onDevice,
          );
    final bool readFailed = pricing.hasError || config.hasError;
    bool failedFor(PricingPlan plan) =>
        readFailed || (decided && offerFor(plan) == null);
    final bool retrying = pricing.isLoading || config.isLoading;
    void retry() {
      if (pricing.hasError) ref.invalidate(planPricingProvider);
      ref.invalidate(pricingPaymentConfigProvider);
    }

    // ── The consistency reward: only where it applies to this account ──
    final PricingPlan? personal = plans
        .where((PricingPlan p) => p.id == PricingPlan.personal.id)
        .firstOrNull;
    final PlanOffer? personalOffer = personal == null
        ? null
        : offerFor(personal);
    final bool liveMandate = autopayLive && personal != null;
    // Beside an autopay OFFER that carries the reward (`tokenOffer.
    // consistencyReward`, only while it applies to this account) as the web
    // does: the same list, priced from the offer's own plan price.
    final PlanOffer? autopayOffer =
        personalOffer != null && personalOffer.recurring ? personalOffer : null;
    final TokenOfferReward? offerReward = autopayOffer?.consistencyReward;
    final ConsistencyRewardStatus? reward =
        liveMandate && (mandate?.consistencyReward?.live ?? false)
        ? mandate!.consistencyReward
        : !autopayLive && offerReward != null
        ? ConsistencyRewardStatus(
            live: true,
            consented: offerReward.consented,
            staleConsent: offerReward.staleConsent,
            minDays: offerReward.minDays,
            thresholdPct: offerReward.thresholdPct > 0
                ? offerReward.thresholdPct
                : null,
          )
        : null;
    final AsyncValue<ConsistencyView>? consistency = reward == null
        ? null
        : ref.watch(contestConsistencyProvider);
    final ConsistencyView? view = consistency?.value;
    // The switch's own words (the server's): its label is quoted in the
    // line under the meter.
    final String? switchLabel = reward == null
        ? null
        : ref
              .watch(consistencyRewardConsentControllerProvider)
              .value
              ?.words
              .label;
    final bool meterShows =
        view != null &&
        view.state == ConsistencyState.measuring &&
        view.percent != null;
    final int? monthlyPaise = mandate?.monthlyPaise;
    final num? basePrice =
        autopayOffer?.price ??
        (monthlyPaise != null
            ? monthlyPaise / 100
            : prices?.subscriptionAmountInr[PricingPlan.personal.id]);
    final List<_Rung> rungs = reward == null || basePrice == null
        ? const <_Rung>[]
        : _ladder(
            basePrice: basePrice,
            thresholdPct: reward.thresholdPct ?? view?.threshold ?? 75,
            here: _hereOf(reward, view, meterShows),
          );

    final bool settled =
        (decided || readFailed) && !(status.isLoading && !status.hasValue);
    final String headerName = plans.length == 1
        ? planDisplayName(plans.single)
        : 'Plexaverse';

    final List<Widget> board = <Widget>[
      if (settled)
        _TitleBlock(
          title: reward != null
              ? 'The same plan at every price.'
              : 'One plan pays for the AI features.',
          lead: reward != null
              ? 'Your consistency changes what you pay, never what you get.'
              : '${liveMandate || (personalOffer?.recurring ?? false) ? 'Monthly, by UPI AutoPay' : 'A 30-day pass, paid once'}. '
                    'Each feature has an allowance that resets daily or '
                    'monthly.',
        )
      else
        const _TitleSkeleton(),
      // The meter's place is held while it loads, so the list and the button
      // do not jump.
      if (consistency != null && consistency.isLoading && !consistency.hasValue)
        const LandingSkeletonGroup(
          label: 'Loading your consistency',
          child: LandingSkeleton(height: 187, radius: LandingSize.panelRadius),
        ),
      if (reward != null && meterShows)
        _MeterCard(
          percent: view.percent!,
          price: view.price,
          consented: reward.consented,
          switchLabel: switchLabel,
          registered: autopayLive,
        ),
      if (rungs.isNotEmpty) _PriceLadder(rungs: rungs),
      for (final PricingPlan plan in plans)
        PlanCta(
          plan: plan,
          pricing: prices,
          offer: offerFor(plan),
          offerFailed: failedFor(plan),
          retrying: failedFor(plan) && retrying,
          onRetry: retry,
          autopayLive: autopayLive && plan.id == PricingPlan.personal.id,
          busy: buying == plan.id,
          showName: plans.length > 1,
          onCheckout: offerFor(plan) == null || buying != null
              ? null
              : () => _buy(context, ref, offerFor(plan)!),
          stateAsk: askingState == plan.id && offerFor(plan) != null
              ? BillingStateForm(
                  source: BillingStateSource.checkout,
                  showQuestion: true,
                  submitLabel: 'Save and continue',
                  onSaved: (SavedBillingState _) {
                    ref.read(billingStateAskProvider.notifier).clear();
                    _buy(context, ref, offerFor(plan)!);
                  },
                  onCancel: () =>
                      ref.read(billingStateAskProvider.notifier).clear(),
                )
              : null,
        ),
      // The optional buyer GSTIN beside an India payment (GstinCheckoutLine).
      if (askingState == null)
        GstinCheckoutLine(
          isIndia: billingState?.isIndia ?? false,
          stateCode: billingState?.stateCode,
        ),
    ];

    // ── Live extras, after the board: the plan, what it includes, the free
    // part, the referral.
    final List<Widget> extras = <Widget>[
      for (final PricingPlan plan in plans)
        PlanCard(
          plan: plan,
          pricing: prices,
          offer: offerFor(plan),
          offerFailed: failedFor(plan),
          autopayLive: autopayLive && plan.id == PricingPlan.personal.id,
          liveMonthlyRupees: monthlyPaise != null
              ? monthlyPaise / 100
              : prices?.subscriptionAmountInr[PricingPlan.personal.id],
        ),
      switch (allowances) {
        AsyncData<AllowanceTable>(:final AllowanceTable value) =>
          AllowancesCard(table: value),
        _ => const LandingSkeletonGroup(
          label: 'Loading what every plan includes',
          child: LandingSkeleton(height: 320, radius: LandingSize.panelRadius),
        ),
      },
      const _FreeCard(),
      referral.when(
        loading: () => const LandingSkeletonGroup(
          label: 'Loading your referral code',
          child: LandingSkeleton(height: 150, radius: 24),
        ),
        error: (Object e, StackTrace _) => _ReferralError(
          onRetry: () => ref.invalidate(referralControllerProvider),
        ),
        data: (ReferralSummary summary) => ReferralCard(
          summary: summary,
          onGenerate: () =>
              ref.read(referralControllerProvider.notifier).generate(),
        ),
      ),
    ];

    final List<Widget> blocks = <Widget>[...board, ...extras];

    return LandingScaffold(
      bottomSafe: true,
      header: _Header(name: headerName),
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.inkCardTop,
        onRefresh: () async {
          ref
            ..invalidate(planPricingProvider)
            ..invalidate(pricingBrandTypeProvider)
            ..invalidate(planAllowancesProvider)
            ..invalidate(pricingPaymentConfigProvider)
            ..invalidate(autopayStatusProvider)
            ..invalidate(upiAutopayOnDeviceProvider)
            ..invalidate(referralControllerProvider);
          if (reward != null) ref.invalidate(contestConsistencyProvider);
          await ref.read(planPricingProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          children: <Widget>[
            for (int i = 0; i < blocks.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 14),
              blocks[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Back, and the plan's name in mono (the board's header).
class _Header extends StatelessWidget {
  const _Header({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: <Widget>[
          LandingIconButton(
            glyph: LandingIcons.back,
            label: 'Back',
            iconSize: 18,
            onPressed: () {
              // A deep link opened the page: there is nothing to pop, so go
              // where the web's Back goes.
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(ZaveRoutes.profile);
              }
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
          ),
        ],
      ),
    );
  }
}

/// The board's title and the line under it.
class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.title, required this.lead});

  final String title;
  final String lead;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Semantics(
        header: true,
        child: Text(
          title,
          style: LandingType.display(
            30,
            weight: FontWeight.w800,
            em: -0.04,
            height: 1.06,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        lead,
        style: LandingType.body(15, height: 1.7, color: LandingColors.ink62),
      ),
    ],
  );
}

class _TitleSkeleton extends StatelessWidget {
  const _TitleSkeleton();

  @override
  Widget build(BuildContext context) => const LandingSkeletonGroup(
    label: 'Loading your price',
    child: FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: 0.8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LandingSkeleton(height: 36, radius: 14),
          SizedBox(height: 12),
          FractionallySizedBox(
            widthFactor: 0.75,
            child: LandingSkeleton(height: 20, radius: 999),
          ),
        ],
      ),
    ),
  );
}

// ─── The consistency reward ─────────────────────────────────────────────────

/// The least a discounted month costs, in rupees — the web's
/// `MIN_CHARGE_INR` (lib/consistency-price.ts).
const int _kMinChargeInr = 1;

/// A month's price at [pct] consistency (no days in a row added), by the
/// rule itself — the web's `priceAt` over `quoteFor`: under the line the
/// plan price; at or over it the discount IS the consistency, capped at 100,
/// never under ₹1 and never above the plan.
int _priceAt(int pct, int basePrice, int thresholdPct) {
  if (pct < thresholdPct) return basePrice;
  final int discountPct = math.min(100, pct);
  final int discounted = (basePrice * (100 - discountPct) / 100).round();
  return math.min(basePrice, math.max(_kMinChargeInr, discounted));
}

/// WHY the account's month costs what it costs — the server's own reason, so
/// "you are here" never contradicts the meter above it (the web's
/// `HereReason`).
enum _HereReason { discounted, belowLine, minDays, planPrice }

/// Where this account is, from the server's own figures.
class _Here {
  const _Here({
    required this.percent,
    required this.price,
    required this.reason,
    required this.minDays,
  });

  final int? percent;
  final int price;
  final _HereReason reason;

  /// 0 when the server did not say.
  final int minDays;
}

/// The account's position, or null: only with the reward switched on, and
/// only from a price the server sent (fixed, or an estimate).
_Here? _hereOf(
  ConsistencyRewardStatus reward,
  ConsistencyView? view,
  bool meterShows,
) {
  final ConsistencyPrice? p = view?.price;
  if (!reward.consented || p == null || !p.live) return null;
  final FixedDebitPrice? fixed = p.fixed;
  final int? paise = fixed?.amountPaise ?? p.estimate?.amountPaise;
  if (paise == null) return null;
  final _HereReason reason;
  if (fixed != null) {
    // A fixed price says how it was priced on the mandate's status; a
    // server that did not say is read from the price against the plan.
    final String? pricing = reward.pricing;
    final int? base = fixed.basePaise;
    final bool discounted = pricing != null
        ? pricing == 'consistency'
        : base != null && fixed.amountPaise < base;
    reason = discounted ? _HereReason.discounted : _HereReason.planPrice;
  } else {
    reason = switch (p.estimate?.reason) {
      'discounted' => _HereReason.discounted,
      'below_line' => _HereReason.belowLine,
      'min_days' => _HereReason.minDays,
      _ => _HereReason.planPrice,
    };
  }
  return _Here(
    percent: meterShows ? view!.percent : null,
    price: (paise / 100).round(),
    reason: reason,
    minDays: p.minDays,
  );
}

/// One point the list names.
class _Rung {
  _Rung(this.label, this.price, {this.here = false, this.best = false});

  String label;
  final int price;

  /// The account's own position (a server figure).
  bool here;

  /// The lavender row: every day, the floor.
  final bool best;
}

/// The points the list names, and — when known — where this account is.
/// The web's `ladderRows`, line for line.
///
/// The rule is continuous, not a set of tiers, so the list names POINTS on
/// it — under the line, at the line, at 90%, every day — each priced by
/// [_priceAt], never typed in. Placed by the server's REASON first, then its
/// price: under the line marks "Under N%"; too few days counted and any other
/// plan-price month get a row of their own right after it; a discounted
/// month marks the row of its price (₹1 is "Every day, 100%") or is placed
/// among them by price.
List<_Rung> _ladder({
  required num basePrice,
  required int thresholdPct,
  _Here? here,
}) {
  final int base = math.max(0, basePrice.round());
  final int t = thresholdPct.clamp(1, 100);
  final List<_Rung> rows = <_Rung>[
    _Rung('Under $t%', _priceAt(t - 1, base, t)),
    if (t < 100) _Rung('At $t%', _priceAt(t, base, t)),
    if (t < 90) _Rung('At 90%', _priceAt(90, base, t)),
    _Rung('Every day, 100%', _priceAt(100, base, t), best: true),
  ];
  final _Here? h = here;
  if (h == null) return rows;

  void mark(_Rung row) {
    row.here = true;
    row.label = '${row.label} · you are here';
  }

  _Rung own(String label) =>
      _Rung('$label · you are here', h.price, here: true);

  if (h.reason == _HereReason.belowLine) {
    mark(rows.first);
  } else if (h.reason == _HereReason.minDays) {
    rows.insert(
      1,
      own(
        h.minDays > 0
            ? 'Fewer than ${h.minDays} days counted'
            : 'Too few days counted',
      ),
    );
  } else if (h.reason == _HereReason.planPrice || h.price >= base) {
    rows.insert(1, own('Plan price this month'));
  } else if (h.price <= _kMinChargeInr) {
    mark(rows.last);
  } else {
    final _Rung? same = rows
        .where((_Rung r) => r.price == h.price && !r.best)
        .firstOrNull;
    if (same != null) {
      mark(same);
    } else {
      final int at = rows.indexWhere((_Rung r) => r.price < h.price);
      rows.insert(
        at == -1 ? rows.length : at,
        _Rung(
          h.percent != null ? '${h.percent}% · you are here' : 'You are here',
          h.price,
          here: true,
        ),
      );
    }
  }
  return rows;
}

/// The meter card (Panel night): this month's consistency and the next
/// debit — only while the meter has a figure.
class _MeterCard extends StatelessWidget {
  const _MeterCard({
    required this.percent,
    required this.price,
    required this.consented,
    required this.switchLabel,
    this.registered = true,
  });

  final int percent;
  final ConsistencyPrice? price;
  final bool consented;
  final String? switchLabel;

  /// A UPI AutoPay mandate is running (Settings → Billing has the switch).
  final bool registered;

  @override
  Widget build(BuildContext context) {
    final int pct = percent.clamp(0, 100);
    final Widget? debit = _debitLine();
    return LandingPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Your consistency this month',
                    style: LandingType.mono(14, color: LandingColors.ink62),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$pct%',
                style: LandingType.display(
                  32,
                  weight: FontWeight.w800,
                  em: -0.03,
                  height: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          MeterTicks(percent: pct.toDouble(), count: 46, height: 40),
          if (debit != null) ...<Widget>[const SizedBox(height: 12), debit],
        ],
      ),
    );
  }

  static final TextStyle _line = LandingType.body(
    14,
    height: 1.6,
    color: LandingColors.ink88,
  );

  /// The account's next debit under the meter, or what stands in its place
  /// (the web's `DebitLine`).
  Widget? _debitLine() {
    final ConsistencyPrice? p = price;
    if (consented && p != null && p.live && p.nextDebitAt != null) {
      final RewardDebit? debit = RewardDebit.of(
        nextDebitAt: p.nextDebitAt,
        fixed: p.fixed,
        estimate: p.estimate,
        consented: true,
        fixing: p.fixing,
        minDays: p.minDays,
        estimateConsented: p.consented,
      );
      if (debit != null) {
        final FixedDebitPrice? fixed = p.fixed;
        if (fixed != null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _bold('${debit.line}.', rupeesFromPaise(fixed.amountPaise)),
              if (debit.note != null)
                Text(
                  debit.note!,
                  style: LandingType.body(
                    13,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
            ],
          );
        }
        final EstimatedDebitPrice? estimate = p.estimate;
        if (!p.fixing && estimate != null) {
          return _bold(
            '${debit.line}. ${debit.note ?? ''}'.trimRight(),
            rupeesFromPaise(estimate.amountPaise),
          );
        }
        return Text(debit.line, style: _line);
      }
    }
    // The switch's words come from the server; without them nothing is
    // quoted.
    final String? label = switchLabel;
    if (label == null) return null;
    if (consented) return Text('“$label” is on.', style: _line);
    return Text(
      '“$label” is off, so a month is the plan price. '
      '${registered ? 'Switch it on in ' : 'Set up UPI AutoPay, then switch it on in '}'
      'Settings → Billing.',
      style: _line,
    );
  }

  /// [line] with [amount] in bold, as the board sets "₹100".
  Widget _bold(String line, String amount) {
    final int at = line.indexOf(amount);
    if (at == -1) return Text(line, style: _line);
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(text: line.substring(0, at)),
          TextSpan(
            text: amount,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          TextSpan(text: line.substring(at + amount.length)),
        ],
      ),
      style: _line,
    );
  }
}

/// "What a month costs": the rule's points, and this account's place when
/// known.
class _PriceLadder extends StatelessWidget {
  const _PriceLadder({required this.rungs});

  final List<_Rung> rungs;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'What a month costs',
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < rungs.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            _RungRow(rung: rungs[i]),
          ],
        ],
      ),
    );
  }
}

class _RungRow extends StatelessWidget {
  const _RungRow({required this.rung});

  final _Rung rung;

  @override
  Widget build(BuildContext context) {
    final String price = '₹${inr(rung.price)}';
    if (rung.best) {
      return LandingPanel(
        tone: PanelTone.lavender,
        radius: 20,
        child: _row(
          label: Text(
            rung.label,
            style: LandingType.body(
              15,
              weight: FontWeight.w700,
              color: LandingColors.lavenderInk,
            ),
          ),
          price: Text(
            price,
            style: LandingType.display(15, color: LandingColors.lavenderInk),
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: rung.here ? LandingColors.glass : null,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: rung.here ? LandingColors.glassLine : LandingColors.hairline,
        ),
      ),
      child: _row(
        dot: rung.here,
        label: Text(
          rung.label,
          style: LandingType.body(
            15,
            color: rung.here ? LandingColors.white : LandingColors.ink62,
          ),
        ),
        price: Text(price, style: LandingType.display(15)),
      ),
    );
  }

  Widget _row({
    required Widget label,
    required Widget price,
    bool dot = false,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: <Widget>[
            if (dot) ...<Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: LandingColors.live,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(child: label),
            const SizedBox(width: 12),
            price,
          ],
        ),
      ),
    );
  }
}

// ─── Live extras ────────────────────────────────────────────────────────────

/// What is free without a plan — said plainly, with no CTA.
///
/// There used to be a 2,500 XP welcome grant here. Wallet XP was retired and
/// the grant with it, so this states what never needed a plan — anyone on
/// this screen is signed in and already has it.
class _FreeCard extends StatelessWidget {
  const _FreeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Free', style: LandingType.mono(13, color: LandingColors.ink62)),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              'Roadmap, lessons and calendar',
              style: LandingType.body(16, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Free without a card. AI writing, AI images and the rest need a '
            'plan.',
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReferralError extends StatelessWidget {
  const _ReferralError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ReferralFrame(
      children: <Widget>[
        Semantics(
          liveRegion: true,
          child: Text(
            "Your referral code didn't load.",
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink88,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: GhostButton(label: 'Try again', onPressed: onRetry),
        ),
      ],
    );
  }
}
