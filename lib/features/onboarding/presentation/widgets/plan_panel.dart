import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../pricing/domain/plan_offer.dart';
import '../../../pricing/presentation/widgets/consistency_reward_opt_in.dart';
import 'onboarding_chrome.dart';
import 'onboarding_glyphs.dart';

/// The plan step — the web's `components/onboarding/PlanStep.tsx`, drawn as
/// the Landing boards draw it (LandingOnbPlan, LandingOnbPayFailed,
/// LandingOnbPayInterrupted; the web's states where the phone boards draw
/// none): the night plan card — "Free / for 30 days", the "Your payments"
/// timeline, what the plan includes — the green-glow reward card, then the
/// one white button and "Secured by Razorpay."
///
/// **The buyer's State comes first.** Onboarding asks it as its own step just
/// before this one. Should an India buyer still reach the button without one
/// — the step stepped aside because a read failed — the checkout answers
/// that, and [stateAsk] (the picker) takes the button's place until it is
/// saved; then the checkout opens. Never a wall: an unreadable State lets
/// the payment go ahead, and its invoice is flagged instead.
///
/// **What is offered is the server's call.** The panel renders the UPI
/// AutoPay registration `/payment/config` quoted for this user
/// (TOKEN_AUTOPAY_SPEC.md §3.2, §4.1): a free month for ₹1 (refunded), a ₹1
/// registration whose first debit waits for a plan they already have, or ₹399
/// that IS month 1 for someone whose free month is spent. No offer — the rail
/// is dark, the company plan, outside India — and it is the 30-day pass. The
/// words for each are the web's (`autopay_copy.dart`); the timeline's rows
/// are the plan's own sentences, word for word ([paymentTimeline]).
///
/// **One control, and no skip.** That is the point of the step. A "maybe
/// later" would put a user into the product with no plan, where every feature
/// refuses them — worse than being asked plainly, once.
///
/// **The ₹1 is said out loud.** Setting up UPI AutoPay takes a ₹1 payment,
/// refunded automatically — the timeline's TODAY row, or its own line.
///
/// **Stop autopay exists, and the panel says what stopping does.** It never
/// says "cancel any time": the word is "stop".
///
/// **The consistency reward is asked beside it, and asked only** (owner, 26
/// Nov 2026). On the UPI AutoPay offer, while the reward applies to the
/// account (the offer's `consistencyReward`), its card sits under the plan.
/// It is a choice, never a condition: the button below works the same ticked
/// or not and never waits on its save.
///
/// **The states** (the web's, one for one): the offer loading (the card's
/// shape, nothing priced); an offer that could not be read (a retry, never
/// the pass); a registration that set nothing up ("AutoPay wasn’t set up",
/// the verify sentence); a sheet closed before approving ("Your UPI app
/// closed before you approved."); and a registration still confirming with
/// the bank ("Confirming with your bank", "Carry on with setup").
class PlanPanel extends StatelessWidget {
  const PlanPanel({
    required this.offer,
    required this.failed,
    required this.busy,
    required this.error,
    required this.onStart,
    required this.onRetry,
    this.sheetUnfinished = false,
    this.confirming = false,
    this.onCarryOn,
    this.company = false,
    this.stateAsk,
    this.gstinLine,
    super.key,
  });

  /// The optional buyer GSTIN line beside an India payment (the web's
  /// `GstinCheckoutLine`), under the button. Never while the State is asked.
  final Widget? gstinLine;

  /// The buyer's GST State, asked in place of the button before the
  /// checkout opens. Null when it is not being asked.
  final Widget? stateAsk;

  /// Null while the region and the autopay switch are still being read.
  final PlanOffer? offer;

  /// They could not be read. Only a retry is offered.
  final bool failed;

  /// The sheet is open, or its result is being verified.
  final bool busy;

  /// Why the last attempt did not finish.
  final String? error;

  /// A checkout sheet was opened and did not finish (closed or failed).
  final bool sheetUnfinished;

  /// The UPI app took the registration and the bank is still confirming it.
  final bool confirming;

  /// "Carry on with setup", while [confirming].
  final VoidCallback? onCarryOn;

  /// The company plan (the loading card's label).
  final bool company;

  final VoidCallback onStart;
  final VoidCallback onRetry;

  /// What a closed UPI AutoPay sheet is followed by. On the autopay path
  /// only: the pass needs no UPI app. The web's checkout offers a QR code any
  /// phone's UPI app can scan, which is the way through for a phone whose UPI
  /// app never opened.
  static final String wayOut = sheetClosedCopy(autopay: true).body;

  /// What the plan pays for — the web's `INCLUDED` (the board's second line
  /// named video scripts; they left the week on 25 Nov 2026, so the web's
  /// true line takes its slot).
  static const List<String> included = <String>[
    'Posts written and published for you',
    'Your weekly plan and Thursday’s newsletter article',
    'Business English practice with Plexa',
  ];

  static TextStyle get _alertStyle => LandingType.body(
    14,
    weight: FontWeight.w600,
    height: 1.6,
    color: LandingColors.error,
  );

  @override
  Widget build(BuildContext context) {
    final PlanOffer? offer = this.offer;
    final PlanOffer? autopay = offer != null && offer.recurring ? offer : null;

    if (confirming) return _confirmingCard(autopay);
    if (offer == null && !failed) return _loadingCard();
    if (failed) return _unreadableCard();

    final DateTime now = DateTime.now();
    final ({String figure, String caption})? headline = autopay == null
        ? null
        : autopayHeadline(autopay);
    final String? kept = autopay == null
        ? null
        : keptFreeMonthLine(autopay, now: now);
    final ({List<PaymentRow> rows, String after})? timeline = autopay == null
        ? null
        : paymentTimeline(autopay, now: now);
    final String? oneRupee = autopay == null ? null : registrationLine(autopay);
    // verify's sentence for a registration that set nothing up
    // (LandingOnbPayFailed "AutoPay wasn't set up"): its own card.
    final String? refused = autopay != null && AutopayRefusals.isRefusal(error)
        ? error
        : null;
    final bool windowClosed =
        sheetUnfinished && !busy && error == null && stateAsk == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        LandingPanel(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 37),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 10,
                runSpacing: 4,
                children: <Widget>[
                  Text(
                    headline?.figure ?? offer!.priceLabel,
                    style: LandingType.display(32, em: -0.035, height: 1)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      headline?.caption ?? 'for one month',
                      style: LandingType.body(
                        15,
                        height: 1,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ),
                ],
              ),
              // The owner rule of 21 Nov 2026: a free month kept after a stop
              // is said wherever the plan is offered, with how to continue.
              if (kept != null) ...<Widget>[
                const SizedBox(height: 16),
                Text(kept, style: LandingType.body(15, lineHeight: 24)),
              ],
              if (timeline != null) ...<Widget>[
                const SizedBox(height: 16),
                _Timeline(rows: timeline.rows),
              ] else ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  _terms(offer!),
                  style: LandingType.body(
                    15,
                    lineHeight: 24,
                    color: LandingColors.ink88,
                  ),
                ),
                // The registration payment (₹1), and whether it comes back.
                // Not on the pass (no mandate), and not on a ₹399
                // registration, which is the plan itself.
                if (oneRupee != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    oneRupee,
                    style: LandingType.body(
                      14,
                      height: 1.6,
                      color: LandingColors.ink62,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 21),
              Semantics(
                label: 'What the plan includes',
                container: true,
                explicitChildNodes: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < included.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          const ExcludeSemantics(
                            child: LandingIcon(
                              LandingIcons.check,
                              size: 16,
                              color: LandingColors.ink62,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              included[i],
                              style: LandingType.body(
                                14,
                                lineHeight: 21,
                                color: LandingColors.ink88,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              // The rest of the terms, word for word: how to stop autopay
              // (NPCI UPI circular 14.21) and what a stop in the free month
              // does (owner rule, 21 Nov 2026), in the board's small print.
              if (timeline != null && timeline.after.isNotEmpty) ...<Widget>[
                const SizedBox(height: 20),
                Text(
                  timeline.after,
                  style: LandingType.body(
                    13,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ],
          ),
        ),
        // The consistency reward: on the UPI AutoPay offer only, while it
        // applies to the account. A choice beside the registration, never a
        // condition of it — the button below does not read it.
        if (autopay?.consistencyReward != null) ...<Widget>[
          const SizedBox(height: 12),
          // Keyed: one box for the whole step, never remounted (a fresh box
          // forgets the last refusal).
          ConsistencyRewardOptIn(
            key: const ValueKey<String>('reward'),
            planRupees: autopay!.price,
          ),
        ],
        if (refused != null) ...<Widget>[
          const SizedBox(height: 12),
          _StateCard(
            glyph: LandingIcons.alert,
            title: 'AutoPay wasn’t set up',
            chip: 'Nothing was taken',
            body: refused,
            alert: true,
          ),
        ] else if (windowClosed) ...<Widget>[
          const SizedBox(height: 12),
          _StateCard(
            glyph: OnboardingGlyphs.phone,
            title: sheetClosedCopy(autopay: autopay != null).title,
            chip: 'Nothing was taken',
            body: sheetClosedCopy(autopay: autopay != null).body,
          ),
        ],
        const SizedBox(height: 18),
        // The commitment, under a hairline, as the board's foot draws it.
        Container(
          key: const Key('plan-step-footer'),
          padding: const EdgeInsets.only(top: 10),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: LandingColors.hairline)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (error != null && refused == null) ...<Widget>[
                Semantics(
                  liveRegion: true,
                  child: Text(error!, style: _alertStyle),
                ),
                const SizedBox(height: 8),
              ],
              if (stateAsk != null)
                stateAsk!
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: LandingSize.hitLarge,
                  ),
                  child: PrimaryButton(
                    label: busy
                        ? 'Opening'
                        : autopay != null
                        ? autopayCta(autopay)
                        : 'Pay ${offer!.priceLabel} for this month',
                    size: LandingButtonSize.lg,
                    expand: true,
                    busy: busy,
                    onPressed: onStart,
                  ),
                ),
              if (stateAsk == null && gstinLine != null) ...<Widget>[
                const SizedBox(height: 4),
                gstinLine!,
              ],
              const SizedBox(height: 4),
              Text(
                // No "cancel from Settings": the control is Stop autopay
                // (Settings → Billing), and the terms say what stopping does
                // in the free month.
                autopay != null
                    ? 'Secured by Razorpay.'
                    : 'Secured by Razorpay. One payment — nothing recurring.',
                textAlign: TextAlign.center,
                style: LandingType.body(
                  13,
                  height: 1.5,
                  color: LandingColors.ink55,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The offer is still being read (the web's "Loading your plan"): the
  /// card's shape, with nothing priced in it yet.
  Widget _loadingCard() {
    return LandingPanel(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            company ? 'Company plan' : 'Personal plan',
            style: LandingType.mono(
              14,
              lineHeight: 20,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Row(
              children: <Widget>[
                const OnboardingRing(),
                const SizedBox(width: 10),
                Text(
                  'Loading your plan…',
                  style: LandingType.body(
                    15,
                    weight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                FractionallySizedBox(
                  widthFactor: 0.6,
                  child: LandingSkeleton(height: 32, radius: 12),
                ),
                SizedBox(height: 12),
                FractionallySizedBox(
                  widthFactor: 0.9,
                  child: LandingSkeleton(height: 14, radius: 999),
                ),
                SizedBox(height: 12),
                FractionallySizedBox(
                  widthFactor: 0.75,
                  child: LandingSkeleton(height: 14, radius: 999),
                ),
                SizedBox(height: 12),
                LandingSkeleton(height: 52, radius: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// India's offer could not be worked out (LandingOnbPayFailed "The plan
  /// could not load"). A retry, never the pass, and never a dead end.
  Widget _unreadableCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const _StateCard(
          glyph: LandingIcons.alert,
          title: 'We couldn’t load your plan',
          body:
              'Check your connection, then try again. Nothing has been set up '
              'or taken.',
          alert: true,
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hitLarge),
          child: PrimaryButton(
            label: 'Try again',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: onRetry,
          ),
        ),
      ],
    );
  }

  /// The UPI app took the registration and the bank is still confirming it
  /// (LandingOnbPayInterrupted "Bank still confirming").
  Widget _confirmingCard(PlanOffer? autopay) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (autopay != null) ...<Widget>[
          LandingPanel(
            tone: PanelTone.glass,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  planSummaryLine(autopay),
                  style: LandingType.body(
                    15,
                    weight: FontWeight.w700,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Paid by UPI AutoPay',
                  style: LandingType.body(
                    14,
                    height: 1.5,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        const _StateCard(
          working: true,
          title: 'Confirming with your bank',
          body:
              'You don’t need to pay again. The answer shows here and in '
              'Notifications, usually within a few minutes. You can carry on '
              'with setup meanwhile.',
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hitLarge),
          child: PrimaryButton(
            label: 'Carry on with setup',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: onCarryOn,
          ),
        ),
        if (autopay?.kind == MandateKind.trial) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            'Your free month starts when your bank confirms.',
            textAlign: TextAlign.center,
            style: LandingType.body(
              13,
              height: 1.5,
              color: LandingColors.ink55,
            ),
          ),
        ],
      ],
    );
  }

  /// The line under the price, per path.
  static String _terms(PlanOffer offer) {
    if (offer.recurring) return autopayTerms(offer);
    // India gets the pass whenever UPI Autopay is not offered (switched off,
    // or not this plan). "Not in your country" would be untrue there.
    if (offer.isIndia) {
      return 'One month of everything below, paid once. Autopay is not '
          'available right now, so nothing renews — come back and pay again '
          'when the month is up.';
    }
    return 'One month of everything below. We cannot set up autopay in your '
        'country yet, so there is nothing to cancel — come back and pay '
        'again when the month is up.';
  }
}

/// The board's "Your payments" rows: an 86px column of TODAY / TILL / the
/// day, then the plan's own sentence.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.rows});

  final List<PaymentRow> rows;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Your payments',
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 12),
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 87,
                    child: Text(
                      rows[i].when,
                      style: LandingType.body(
                        14,
                        weight: FontWeight.w600,
                        lineHeight: 21,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rows[i].what,
                      style: LandingType.body(
                        14,
                        lineHeight: 21,
                        color: LandingColors.ink88,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A state card (the web's `StateCard` on a phone): the night panel, a 36px
/// glass tile with its icon (or the working ring), the title at 20px, an
/// optional chip, and the body.
class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.title,
    required this.body,
    this.glyph,
    this.chip,
    this.alert = false,
    this.working = false,
  });

  final String title;
  final String body;
  final LandingGlyph? glyph;
  final String? chip;
  final bool alert;
  final bool working;

  @override
  Widget build(BuildContext context) {
    final Widget? mark = working
        ? const SizedBox(
            width: 24,
            height: 36,
            child: Center(child: OnboardingRing()),
          )
        : glyph == null
        ? null
        : Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LandingColors.glass,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: LandingColors.glassLine),
            ),
            child: LandingIcon(glyph!, size: 18, color: LandingColors.ink88),
          );
    return OnboardingPanel(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (mark != null) ...<Widget>[
              ExcludeSemantics(child: mark),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: LandingType.display(20, em: -0.03, height: 1.2),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (chip != null)
          Align(
            alignment: Alignment.centerLeft,
            child: LandingChip(label: chip!),
          ),
        Semantics(
          liveRegion: alert || working,
          child: Text(
            body,
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
        ),
      ],
    );
  }
}
