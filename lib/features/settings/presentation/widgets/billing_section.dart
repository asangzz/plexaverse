import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../contest/application/contest_controllers.dart'
    show contestConsistencyProvider;
import '../../../contest/domain/contest_consistency.dart' show ConsistencyView;
import '../../../pricing/application/billing_state_controller.dart';
import '../../../pricing/application/consistency_reward_controller.dart';
import '../../../pricing/application/plan_checkout.dart';
import '../../../pricing/application/pricing_controller.dart';
import '../../../pricing/domain/consistency_reward.dart';
import '../../../pricing/domain/pricing_repository.dart';
import '../../../business_english/application/business_english_controllers.dart';
import '../../../business_english/domain/practice.dart';
import '../../../pricing/presentation/widgets/billing_state_picker.dart';
import '../../../pricing/presentation/widgets/consistency_reward_section.dart';
import '../../application/settings_controllers.dart';
import '../../domain/settings_repository.dart';
import '../../application/account_extras_controller.dart';
import '../../domain/account_extras.dart';
import '../../domain/plan_billing.dart';
import 'billing_state_row.dart';
import 'plan_billing_parts.dart';
import 'settings_section.dart';
import 'tax_documents_list.dart';

/// **Billing** — the plan, and the account's UPI AutoPay mandate with the
/// user's own **Stop autopay** (TOKEN_AUTOPAY_SPEC.md §4.3, §4.4, D17).
///
/// Plan status first: no XP balance (wallet XP was retired on 10 Nov 2026;
/// the plan pays for every AI feature, up to a per-feature allowance), and
/// the price from `GET /geo/pricing`, never recomputed here.
///
/// **Checkout lives on Pricing.** The `razorpay_flutter` sheet runs there and
/// in the onboarding plan step (`PlanCheckout`); this section links to it —
/// except while a mandate is live, when there is nothing to buy and the
/// server would refuse a second plan.
///
/// **Stop autopay is owed, not offered.** NPCI's UPI circular 14.21 requires
/// a merchant-side way to stop UPI AutoPay, so the 17 Nov "no cancellation"
/// rule was reversed for it on 21 Nov 2026. The control is the web's
/// `BillingPanel`, with the same two-step confirm, and the confirm says
/// exactly what happens (the owner rule of 21 Nov 2026):
///   - in the free month: they keep it to its end and nothing is charged;
///     after it, using the plan again means setting AutoPay up again with a
///     payment;
///   - after a payment: they keep the plan to the end of what they paid for,
///     and nothing more is taken.
/// The word is "stop", never "cancel any time".
///
/// **AutoPay off is never a dead end.** Once it is off — stopped here, in the
/// UPI app, at the bank — the section says how long the plan still runs and
/// offers the way back on the registration the server quotes now: for a kept
/// free month that is the ₹399 paid registration whose month starts where
/// the free month ends.
///
/// **The buyer's GST State** ([BillingStateRow]): shown and changeable for an
/// India account, and asked inline before the way back registers UPI
/// AutoPay when none is on record (source `checkout`).
///
/// **Tax invoices last** ([TaxDocumentsList], §5.9): the GST invoices, credit
/// notes and refund vouchers, each opened in the app. Nothing shows until
/// there is a document, so a dark rail leaves the section as it was.
class BillingSection extends ConsumerWidget {
  const BillingSection({
    required this.preferences,
    this.showAllowances = false,
    this.anchors = const <String, GlobalKey>{},
    this.fromNotice = false,
    this.invoicesFromNotice = false,
    this.focusNodes = const <String, FocusNode>{},
    super.key,
  });

  final UserPreferences preferences;

  /// Opened from an invoice's notice (`?section=invoices`): the newest
  /// document is marked "From your notice".
  final bool invoicesFromNotice;

  /// Focus nodes on the cards a notice can open the page at; the page moves
  /// focus to the named one once it is drawn (the web's `focus()`).
  final Map<String, FocusNode> focusNodes;

  /// Opened from the debit's notice (`?section=debit`, the web's `#debit`):
  /// the next debit is marked "From your notice".
  final bool fromNotice;

  /// Keys on the cards a notice can open the page at — `debit`, `allowances`,
  /// `invoices`, `gst` (the web's `#debit`, `#allowances`, `#invoices`,
  /// `#gst`). The page scrolls the named one into view.
  final Map<String, GlobalKey> anchors;

  Widget _anchor(String name, Widget child) {
    final GlobalKey? key = anchors[name];
    final FocusNode? node = focusNodes[name];
    final Widget focused = node == null
        ? child
        : Focus(focusNode: node, child: child);
    return key == null ? focused : KeyedSubtree(key: key, child: focused);
  }

  /// Draws the board's "What's left" list (a read of the plan's live
  /// allowances). On for the Plan & billing page; off where the section is
  /// placed on its own.
  final bool showAllowances;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AccountSnapshot> account = ref.watch(
      accountSnapshotProvider,
    );
    final AsyncValue<GeoPricing> pricing = ref.watch(geoPricingProvider);
    final AsyncValue<AutopayStatus> autopay = ref.watch(autopayStatusProvider);

    if (account.hasError) {
      return SectionError(
        message: "We couldn't load your plan.",
        onRetry: () => ref.invalidate(accountSnapshotProvider),
      );
    }

    final AccountSnapshot? snapshot = account.value;
    if (snapshot == null) {
      return const LandingSkeletonGroup(
        label: 'Loading your plan',
        child: LandingSkeleton(height: 220, radius: LandingSize.panelRadius),
      );
    }

    final SubscriptionState subscription = snapshot.subscription;
    final bool isCompany = preferences.isCompany;
    final GeoPricing? prices = pricing.value;
    final AutopayStatus? mandate = autopay.value;
    // Nothing below that depends on the mandate is decided before the status
    // has answered — not while it loads, and not when it failed.
    final bool statusAnswered = autopay.hasValue && !autopay.hasError;
    // A UPI AutoPay account speaks through the mandate panel below, which
    // knows whether anything renews; the generic line would say "Renews on"
    // about a mandate that was stopped (a stopped row with paid time left
    // still reads `subscription_active`).
    final bool onToken = mandate?.isToken ?? false;
    final bool live = mandate?.live ?? false;
    // Pricing is linked only once the status has answered and says no
    // mandate is live. Not while loading — a live mandate must not flash a
    // link to buy a second plan — and not on a failed read, where a live
    // mandate is as likely as not (the web shows no link there either).
    final bool linkPricing = statusAnswered && !live;
    final DateTime? until = subscription.isRecurring
        ? subscription.currentPeriodEnd
        : subscription.endsAt;

    // A pass or given time, from the plan facts (the web's PlanBillingPage):
    // its own hero, and "Continue after … with UPI AutoPay" when the server
    // would register AutoPay now. Only once the status has answered and says
    // there is no UPI AutoPay row.
    final PlanFacts? facts = statusAnswered && !onToken
        ? ref.watch(planFactsProvider).value
        : null;
    final PlanKind kind = planKind(statusAnswered ? mandate : null, facts);
    final DateTime? factsUntil = facts?.accessEndsAt;
    final bool passOrGiven =
        (kind == PlanKind.pass || kind == PlanKind.given) && factsUntil != null;
    final PlanOffer? continueOffer = passOrGiven
        ? ref.watch(autopayRestartOfferProvider).value
        : null;
    // The chip, where the UPI AutoPay row says more than the plan's status.
    final String? chip = switch (mandate) {
      final AutopayStatus m when m.isToken && m.canStop && !m.inTrial =>
        'UPI AutoPay on',
      final AutopayStatus m
          when m.isToken &&
              !m.canStop &&
              m.onHold != null &&
              !m.debitInFlight =>
        'On hold',
      _ => null,
    };

    // The hero's head: the plan's state and price (the board's chip and mono
    // note), then what the plan does or does not include.
    final Widget head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _StatusPill(subscription: subscription, label: chip),
        const SizedBox(height: 12),
        // A skeleton, not an em-dash: geo-pricing is a second request, so
        // this is the state the panel opens in.
        if (prices == null && !pricing.hasError)
          const LandingSkeleton(width: 180, height: 16)
        else if (prices != null)
          Text(
            '${isCompany ? 'Company' : 'Personal'} plan · ${prices.symbol}'
            '${prices.priceFor(isCompany: isCompany)} / month · '
            '${prices.currency} · ${prices.taxNote}',
            style: LandingType.mono(
              13,
              lineHeight: 19,
              color: LandingColors.ink62,
            ),
          ),
        if (pricing.hasError) ...<Widget>[
          const SizedBox(height: 12),
          const UnavailableNote(
            message:
                'We could not read the price for your region just now. It '
                'has not changed — this is a read that failed.',
          ),
        ],
        if (passOrGiven) ...<Widget>[
          const SizedBox(height: 12),
          _PassOrGiven(
            kind: kind,
            facts: facts!,
            until: factsUntil,
            offer: continueOffer != null && continueOffer.recurring
                ? continueOffer
                : null,
          ),
        ] else if (statusAnswered &&
            !onToken &&
            subscription.isActive &&
            until != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            subscription.isRecurring
                ? 'Renews on ${DateFormat.yMMMd().format(until)}'
                : 'Active until ${DateFormat.yMMMd().format(until)}',
            style: LandingType.display(24, em: -0.04, lineHeight: 28),
          ),
        ],
        if (!subscription.isActive) ...<Widget>[
          const SizedBox(height: 12),
          SettingsPara(
            // Hedged while the server sends no entitlement verdict: a 30-day
            // pass and given plan time never set `status`, so this branch
            // also holds people whose AI features work. Telling them they
            // "need a plan" would be false.
            subscription.isUnknown
                ? 'Your roadmap, lessons and calendar are free. AI writing, '
                      'posters and the rest come with a plan. A 30-day pass '
                      'or plan time given to you may not show here yet.'
                : 'Your roadmap, lessons and calendar are free. AI writing, '
                      'posters and the rest come with a plan.',
          ),
        ],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The mandate, Stop autopay, and the way back once it is off — or,
        // with no UPI AutoPay, the plan on its own.
        // A debit notice lands on the next debit's own box (the web's
        // `id="debit"` on NextDebitBox), never the whole panel; with no
        // debit drawn there is nothing to land on, as on the web.
        if (mandate != null && onToken)
          AutopayPanel(
            status: mandate,
            header: head,
            fromNotice: fromNotice,
            wrapDebit: (Widget box) => _anchor('debit', box),
          )
        else
          LandingPanel(
            tone: PanelTone.night,
            padding: const EdgeInsets.all(20),
            child: head,
          ),
        // An unreadable status still says where to go: the UPI app always
        // works.
        if (autopay.hasError && !autopay.isLoading) ...<Widget>[
          const SizedBox(height: 12),
          const UnavailableNote(
            message:
                'We could not load your billing details. You can also stop '
                'your UPI AutoPay in your UPI app.',
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: SettingsPillButton(
              label: 'Try again',
              onPressed: () => ref.invalidate(autopayStatusProvider),
            ),
          ),
        ],

        // What's left of the plan's allowances — only for an account on a
        // plan, and only from the live table (never the fallback limits).
        if (showAllowances && subscription.isActive)
          _anchor('allowances', const _AllowancesLeft()),

        // Pricing owns the plan cards, what each plan includes, and the
        // checkout sheet. Never while a mandate is live: there is nothing to
        // buy, and the way to manage it is right here.
        if (linkPricing) ...<Widget>[
          const SizedBox(height: 22),
          GhostButton(
            label: subscription.isActive
                ? 'What your plan includes'
                : 'See plans',
            expand: true,
            onPressed: () => context.push(ZaveRoutes.pricing),
          ),
        ],

        // The GST documents — nothing at all until there is one.
        _anchor('invoices', TaxDocumentsList(fromNotice: invoicesFromNotice)),

        // The State every GST invoice names — India only.
        _anchor('gst', const BillingStateRow()),

        if (mandate != null && onToken) ...<Widget>[
          SizedBox(height: SettingsSection.gap),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const BillingMonoTitle('Other ways to stop'),
              const SizedBox(height: 8),
              Text(
                'You can also stop AutoPay in your UPI app, at your bank, or '
                'by writing to us. Stopping it in your UPI app or at your '
                'bank ends it here too.',
                style: LandingType.body(
                  14,
                  height: 1.6,
                  color: LandingColors.ink62,
                ),
              ),
              const _RefundPolicyLink(),
            ],
          ),
        ],
      ],
    );
  }
}

/// The board's "What's left" — the web's `AllowancesCard`: the leading
/// allowances with what is left in each one's own period ("2 of 14 left this
/// week"), and, opened in place, every allowance grouped by when it resets,
/// with the Business English calls (their own cap, any 24 hours).
///
/// Limits count on India time for everyone, so the card says "India time".
/// A feature an admin set to unmetered says "No limit".
class _AllowancesLeft extends ConsumerStatefulWidget {
  const _AllowancesLeft();

  @override
  ConsumerState<_AllowancesLeft> createState() => _AllowancesLeftState();
}

/// The web's `LEADING_ALLOWANCES`, in the board's order.
const List<String> _leadingAllowances = <String>[
  'ai_generate_post',
  'ai_generate_image',
  'ai_refine_post',
  'ai_news_search',
];

class _AllowancesLeftState extends ConsumerState<_AllowancesLeft> {
  /// "Show all N allowances" is open (UI only).
  bool _all = false;

  static String _left(Allowance a, {required bool withLeft}) {
    if (!a.enabled) return 'No limit';
    final int left = (a.remaining ?? a.limit).clamp(0, a.limit);
    if (!withLeft) return '$left of ${a.limit}';
    final String phrase = switch (a.period) {
      AllowancePeriod.month => 'this month',
      AllowancePeriod.week => 'this week',
      AllowancePeriod.day => 'today',
    };
    return '$left of ${a.limit} left $phrase';
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<AllowanceTable> read = ref.watch(planAllowancesProvider);
    final PracticeOverview? english = ref
        .watch(practiceOverviewControllerProvider)
        .value;
    final PracticeOverview? calls = english != null && english.configured
        ? english
        : null;

    final AllowanceTable? table = read.value;
    final Widget body;
    if (table != null && !table.live) {
      // The read failed (the static fallback stands in on Pricing): never a
      // count the server did not give.
      body = Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SettingsNote('We could not load what is left.'),
            QuietButton(
              label: 'Try again',
              onPressed: () => ref.invalidate(planAllowancesProvider),
            ),
          ],
        ),
      );
    } else if (table == null) {
      body = const ExcludeSemantics(
        child: _AllowanceBox(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  LandingSkeleton(height: 16),
                  SizedBox(height: 8),
                  LandingSkeleton(height: 16),
                  SizedBox(height: 8),
                  LandingSkeleton(width: 180, height: 16),
                ],
              ),
            ),
          ],
        ),
      );
    } else if (!_all) {
      final Map<String, Allowance> byKey = <String, Allowance>{
        for (final Allowance a in table.rows) a.key: a,
      };
      final List<Allowance> lead = <Allowance>[
        for (final String k in _leadingAllowances) ?byKey[k],
      ];
      final int total = table.rows.length + (calls != null ? 1 : 0);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _AllowanceBox(
            label: "What's left",
            children: <Widget>[
              for (final Allowance a in lead)
                _AllowanceLine(label: a.label, value: _left(a, withLeft: true)),
            ],
          ),
          if (total > lead.length)
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(
                label: 'Show all $total allowances',
                onPressed: () => setState(() => _all = true),
              ),
            ),
        ],
      );
    } else {
      final List<Allowance> rows = table.rows;
      List<Allowance> of(AllowancePeriod p) => <Allowance>[
        for (final Allowance a in rows)
          if (a.period == p) a,
      ];
      final List<Allowance> day = of(AllowancePeriod.day);
      final List<Allowance> week = of(AllowancePeriod.week);
      final List<Allowance> month = of(AllowancePeriod.month);
      final DateTime? monthReset = month.isEmpty ? null : month.first.resetsAt;
      Widget group(String title) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 10),
        child: Text(
          title,
          style: LandingType.mono(13, height: 1.45, color: LandingColors.ink62),
        ),
      );
      Widget box(String label, List<Allowance> list) => _AllowanceBox(
        label: label,
        children: <Widget>[
          for (final Allowance a in list)
            _AllowanceLine(label: a.label, value: _left(a, withLeft: false)),
        ],
      );
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (day.isNotEmpty) ...<Widget>[
            group('Every day · resets 12:00 am'),
            box('Every day', day),
          ],
          if (week.isNotEmpty) ...<Widget>[
            group('Every week · resets Sunday 12:00 am'),
            box('Every week', week),
          ],
          if (month.isNotEmpty) ...<Widget>[
            group(
              'Every month'
              '${monthReset != null ? ' · resets ${istDay(monthReset)}' : ''}',
            ),
            box('Every month', month),
          ],
          if (calls != null) ...<Widget>[
            group('Business English · any 24 hours'),
            _AllowanceBox(
              label: 'Business English',
              children: <Widget>[
                _AllowanceLine(
                  label: 'Calls with Plexa',
                  value: '${calls.callsLeft} of ${calls.dailyLimit}',
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          const SettingsNote(
            'Counts show what is left. A try that fails is never counted.',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: QuietButton(
              label: 'Show fewer',
              onPressed: () => setState(() => _all = false),
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.only(top: SettingsSection.gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              BillingMonoTitle(
                _all ? 'What your plan includes' : "What's left",
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'India time',
                  textAlign: TextAlign.right,
                  style: LandingType.mono(
                    13,
                    height: 1.45,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          body,
        ],
      ),
    );
  }
}

/// The rows' glass box: 20px radius, 16 in, rows split by a hairline.
class _AllowanceBox extends StatelessWidget {
  const _AllowanceBox({required this.children, this.label});

  final List<Widget> children;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    container: label != null,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        border: Border.all(color: LandingColors.glassLine),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < children.length; i++)
            DecoratedBox(
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : const Border(
                        top: BorderSide(color: LandingColors.hairline),
                      ),
              ),
              child: children[i],
            ),
        ],
      ),
    ),
  );
}

/// One allowance: its name (15, ink 88) and what is left (15 / 700).
class _AllowanceLine extends StatelessWidget {
  const _AllowanceLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: LandingType.body(15, color: LandingColors.ink88),
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: LandingType.body(15, weight: FontWeight.w700)),
        ],
      ),
    ),
  );
}

/// The account's UPI AutoPay mandate — the web's `BillingPanel`. Its invoice
/// list is [TaxDocumentsList], at the foot of [BillingSection], so a mandate
/// read that fails (which hides this panel) does not hide the documents.
///
/// Shows the next payment (amount and date, from `GET /autopay/status`), how
/// long the plan runs, and Stop autopay with its two-step confirm while the
/// mandate can still debit (`canStop`). Once AutoPay is off it offers the
/// way back — but not straight after a stop made here, which would offer to
/// undo, in the same breath, what the user just chose.
///
/// The way back asks the buyer's GST State first when none is on record
/// (they finished onboarding before it was asked): the picker takes the
/// button's place, and the registration opens once it is saved.
class AutopayPanel extends ConsumerStatefulWidget {
  const AutopayPanel({
    required this.status,
    this.header,
    this.fromNotice = false,
    this.wrapDebit,
    super.key,
  });

  final AutopayStatus status;

  /// Opened from the debit's notice: the next debit is marked.
  final bool fromNotice;

  /// Wraps the next debit's box — the page's anchor and focus for a debit
  /// notice.
  final Widget Function(Widget box)? wrapDebit;

  /// Drawn at the top of the hero panel — the plan's state and price.
  final Widget? header;

  @override
  ConsumerState<AutopayPanel> createState() => _AutopayPanelState();
}

class _AutopayPanelState extends ConsumerState<AutopayPanel> {
  bool _confirming = false;
  StopAutopayResult? _stopped;

  /// The way back's result: a set-up mandate, or one confirming with the bank.
  String? _restarted;
  String? _restartError;
  bool _restarting = false;

  /// The web's `#e5484d` — the one red this product uses for "this did not
  /// work", as the plan step's errors do.
  static const Color _alert = Color(0xFFE5484D);

  /// This panel's key on [BillingStateAsk].
  static const String _stateAskKey = 'settings:restart';

  Future<void> _stop() async {
    final StopAutopayResult? result = await ref
        .read(stopAutopayControllerProvider.notifier)
        .stop();
    if (!mounted || result == null) return;
    // The plan the account reads changes with the mandate.
    ref.invalidate(accountSnapshotProvider);
    setState(() {
      _stopped = result;
      _confirming = false;
    });
  }

  Future<void> _restart(PlanOffer offer) async {
    setState(() {
      _restarting = true;
      _restartError = null;
    });
    final PlanCheckoutOutcome outcome = await ref
        .read(planCheckoutProvider)
        .registerAutopay(planType: 'personal', countryCode: offer.countryCode);
    if (!mounted) return;
    String? done;
    String? error;
    bool offerStale = false;
    bool askedState = false;
    switch (outcome) {
      case PlanCheckoutStateNeeded():
        // Nothing was opened: the State is asked in the button's place.
        askedState = true;
        ref.read(billingStateAskProvider.notifier).ask(_stateAskKey);
      case PlanCheckoutDismissed():
        break;
      case PlanCheckoutFailed(:final String message, offerStale: final bool s):
        error = message;
        offerStale = s;
      case PlanCheckoutDone():
        done = 'Autopay is set up.';
      case PlanCheckoutPending():
        done = AutopayCheckoutCopy.requested;
      case PlanCheckoutAlreadyActive():
        break;
    }
    setState(() {
      _restarting = false;
      _restarted = done;
      _restartError = error;
    });
    if (offerStale) {
      // AUTOPAY_DISABLED: what this panel offers is out of date. Read it
      // again, so the button turns into what the server sells now instead of
      // failing the same way on every tap.
      ref
        ..invalidate(autopayRestartOfferProvider)
        ..invalidate(pricingPaymentConfigProvider);
    }
    if (error == null && !askedState) {
      ref
        ..invalidate(autopayStatusProvider)
        ..invalidate(autopayRestartOfferProvider)
        ..invalidate(pricingPaymentConfigProvider)
        ..invalidate(planAllowancesProvider)
        ..invalidate(accountSnapshotProvider)
        // A paid registration is invoiced in the transaction that applies it.
        ..invalidate(taxDocumentsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AutopayStatus data = widget.status;
    final StopAutopayResult? stopped = _stopped;
    final AsyncValue<StopAutopayResult?> stopState = ref.watch(
      stopAutopayControllerProvider,
    );
    final bool askingState = ref.watch(billingStateAskProvider) == _stateAskKey;

    // AutoPay is off: what the server would register now (the way back),
    // read only then.
    final bool autopayOff = data.isToken && !data.canStop && stopped == null;
    final AsyncValue<PlanOffer?>? restartOffer = autopayOff
        ? ref.watch(autopayRestartOfferProvider)
        : null;
    final PlanOffer? offer = restartOffer?.value;
    final PlanOffer? restart = offer != null && offer.recurring ? offer : null;

    // The NEXT payment: one period's frozen amount (a test lever's ₹1, a
    // discounted debit). Never what starting again costs.
    final int? amountPaise = data.nextChargeAmountPaise;
    final String? amount = amountPaise == null
        ? null
        : rupeesFromPaise(amountPaise);
    // What setting AutoPay up again costs: the plan, from the server.
    final int? planPaise = data.monthlyPaise;
    final String? planAmount = planPaise == null
        ? null
        : rupeesFromPaise(planPaise);
    final DateTime? trialEnds = data.trialEndsAt;
    final DateTime? access = data.accessUntil;
    // A pass or a grant that runs past the free month (a referral month, an
    // admin grant): the plan does not end with the free month, and neither
    // the summary nor the confirm may say it does.
    final bool runsPastFreeMonth =
        data.inTrial &&
        trialEnds != null &&
        access != null &&
        access.isAfter(trialEnds);

    final String summary = _summary(
      data,
      stopped: stopped,
      restart: restart,
      amount: amount,
      planAmount: planAmount,
      runsPastFreeMonth: runsPastFreeMonth,
    );
    final bool planOver = !data.canStop && !data.inTrial && access == null;
    // AutoPay off with a debit already announced: the way back waits for it
    // to settle (the pass and a new registration are both refused until
    // then), so the section says that instead of offering a dead button.
    final bool settling = autopayOff && data.debitInFlight;
    final bool inFlight = stopped?.debitInFlight ?? false;
    final bool canStop = stopped == null && data.canStop;
    // The free month's bar, from its first day (additive on the status).
    final DateTime? trialStarts = data.trialStartsAt;
    final ({int percent, int day, int days})? freeMonthBar =
        canStop && data.inTrial && trialStarts != null && trialEnds != null
        ? progressBetween(trialStarts, trialEnds)
        : null;
    // Plan on hold: a debit was not taken and the plan stopped. Not while a
    // debit is still settling, which says so instead.
    final AutopayHold? onHold = autopayOff && !data.debitInFlight
        ? data.onHold
        : null;

    final Color alert = _alert;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LandingPanel(
          tone: PanelTone.night,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (widget.header != null) widget.header!,
              if (widget.header != null) const SizedBox(height: 16),
              if (canStop) ...<Widget>[
                PlanHeadline(
                  data.inTrial && trialEnds != null
                      ? 'Free until ${untilDay(trialEnds)}'
                      : access != null
                      ? 'Paid until ${untilDay(access)}'
                      : 'UPI AutoPay is on',
                ),
                if (freeMonthBar != null) ...<Widget>[
                  const SizedBox(height: 14),
                  PlanBar(
                    percent: freeMonthBar.percent,
                    label:
                        'Free month, day ${freeMonthBar.day} of '
                        '${freeMonthBar.days}',
                    start: istDay(data.trialStartsAt!),
                    today: 'Today, ${istDay(DateTime.now())}',
                    end: untilDay(trialEnds!),
                  ),
                ],
                if (data.nextChargeAt != null) ...<Widget>[
                  const SizedBox(height: 16),
                  (widget.wrapDebit ?? (Widget w) => w)(
                    NextDebitBox(status: data, fromNotice: widget.fromNotice),
                  ),
                ],
                if (!data.inTrial) ...<Widget>[
                  const SizedBox(height: 12),
                  const LastPaidRow(),
                ],
              ] else if (stopped != null) ...<Widget>[
                Semantics(
                  liveRegion: true,
                  label: 'AutoPay is stopped. ${stoppedLine(data)}',
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const PlanHeadline('AutoPay is stopped'),
                        const SizedBox(height: 10),
                        Text(
                          stoppedLine(data),
                          style: LandingType.body(
                            16,
                            lineHeight: 25,
                            color: LandingColors.ink88,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const SettingsNote(
                  'Your UPI app may take a few minutes to show it.',
                ),
              ] else if (onHold != null) ...<Widget>[
                PlanOnHold(hold: onHold),
              ] else ...<Widget>[
                Text(
                  'UPI AutoPay',
                  style: LandingType.mono(
                    13,
                    lineHeight: 19,
                    color: LandingColors.ink55,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  summary,
                  style: LandingType.display(22, em: -0.035, lineHeight: 27),
                ),
              ],
              if (canStop && data.tokenStatus == 'paused') ...<Widget>[
                const SizedBox(height: 10),
                const SettingsNote(
                  'AutoPay is paused in your UPI app. Nothing is taken while '
                  'it is paused.',
                ),
              ],
              if (inFlight || settling) ...<Widget>[
                const SizedBox(height: 12),
                UnavailableNote(
                  message:
                      'A payment your UPI app already announced may still go '
                      'through. If it does, we refund it in full.'
                      '${settling ? ' You can continue once it has settled.' : ''}',
                ),
              ],
              if (canStop && !_confirming) ...<Widget>[
                const SizedBox(height: 16),
                GhostButton(
                  label: 'Stop autopay',
                  size: LandingButtonSize.lg,
                  expand: true,
                  onPressed: () {
                    ref.read(stopAutopayControllerProvider.notifier).reset();
                    setState(() => _confirming = true);
                  },
                ),
                const SizedBox(height: 10),
                SettingsNote(ifYouStopLine(data)),
                if (data.mandateSetUpAt != null &&
                    data.mandateMaxPaise != null) ...<Widget>[
                  const SizedBox(height: 2),
                  SettingsNote(
                    'Set up in your UPI app on ${istDay(data.mandateSetUpAt!)}, '
                    'for up to ${rupeesFromPaise(data.mandateMaxPaise!)} a '
                    'month.',
                  ),
                ],
              ],
              if (canStop && _confirming) ...<Widget>[
                const SizedBox(height: 16),
                _StopConfirm(
                  consequence: _consequence(
                    data,
                    planAmount: planAmount,
                    runsPastFreeMonth: runsPastFreeMonth,
                  ),
                  busy: stopState.isLoading,
                  error: stopState.hasError
                      ? stopAutopayErrorMessage(stopState.error!)
                      : null,
                  onStop: _stop,
                  onKeep: () => setState(() => _confirming = false),
                ),
              ],
              if (autopayOff && _restarted != null) ...<Widget>[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _restarted!,
                    style: LandingType.body(
                      15,
                      weight: FontWeight.w700,
                      lineHeight: 21,
                    ),
                  ),
                ),
              ],
              if (autopayOff &&
                  _restarted == null &&
                  restart != null &&
                  !settling) ...<Widget>[
                const SizedBox(height: 12),
                SettingsNote(autopayTerms(restart)),
                if (registrationLine(restart) != null) ...<Widget>[
                  const SizedBox(height: 4),
                  SettingsNote(registrationLine(restart)!),
                ],
                if (_restartError != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: SettingsNote(_restartError!, color: alert),
                  ),
                ],
                const SizedBox(height: 14),
                if (askingState)
                  BillingStateForm(
                    source: BillingStateSource.checkout,
                    showQuestion: true,
                    submitLabel: 'Save and continue',
                    onSaved: (SavedBillingState _) {
                      ref.read(billingStateAskProvider.notifier).clear();
                      _restart(restart);
                    },
                    onCancel: () =>
                        ref.read(billingStateAskProvider.notifier).clear(),
                  )
                else
                  PrimaryButton(
                    label: _restarting ? 'Opening' : _restartLabel(restart),
                    size: LandingButtonSize.lg,
                    expand: true,
                    busy: _restarting,
                    onPressed: _restarting ? null : () => _restart(restart),
                  ),
                if (onHold != null &&
                    !_restarting &&
                    restart.kind == MandateKind.paid) ...<Widget>[
                  const SizedBox(height: 8),
                  SettingsNote(holdRestartLine(restart.registrationRupees)),
                ],
              ],
              // A way back the server refused as out of date
              // (AUTOPAY_DISABLED): the offer is read again and may no longer
              // be UPI AutoPay, but the sentence saying why stays.
              if (autopayOff &&
                  _restarted == null &&
                  restart == null &&
                  _restartError != null) ...<Widget>[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: SettingsNote(_restartError!, color: alert),
                ),
              ],
              if (autopayOff &&
                  _restarted == null &&
                  (restartOffer?.hasError ?? false) &&
                  !(restartOffer?.isLoading ?? false)) ...<Widget>[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SettingsPillButton(
                    label: 'We could not load how to continue. Try again',
                    onPressed: () =>
                        ref.invalidate(autopayRestartOfferProvider),
                  ),
                ),
              ],
              // No autopay offer (the rail is off, or not India) and nothing
              // left: the 30-day pass. Never while a mandate is live.
              if (autopayOff &&
                  _restarted == null &&
                  !settling &&
                  (planOver || onHold != null) &&
                  offer != null &&
                  !offer.recurring) ...<Widget>[
                const SizedBox(height: 8),
                const SettingsNote('Get a 30-day pass to keep using the plan.'),
              ],
            ],
          ),
        ),

        // The consistency reward, under a live mandate with a debit coming,
        // and only while it applies to the account (the web's
        // RewardInBilling). Nothing about a discount otherwise.
        if (canStop &&
            data.nextChargeAt != null &&
            data.consistencyReward?.live == true) ...<Widget>[
          const SizedBox(height: 22),
          _RewardInBilling(status: data),
        ],
      ],
    );
  }

  /// The line under "UPI AUTOPAY" — the web's `BillingPanel` summary.
  static String _summary(
    AutopayStatus data, {
    required StopAutopayResult? stopped,
    required PlanOffer? restart,
    required String? amount,
    required String? planAmount,
    required bool runsPastFreeMonth,
  }) {
    if (stopped != null) {
      return 'Autopay is stopped. Your UPI app may take a few minutes to show '
          'it.';
    }
    final DateTime? next = data.nextChargeAt;
    final DateTime? trialEnds = data.trialEndsAt;
    final DateTime? access = data.accessUntil;
    final String payment = amount == null ? 'payment' : 'payment of $amount';
    if (data.canStop) {
      // The reward is live and the price not fixed yet: the plan price is the
      // most it can be, and the reward's estimate below says what it is
      // heading for — never the same debit as two certain amounts.
      final bool atMost =
          amount != null &&
          data.consistencyReward?.live == true &&
          !data.nextChargePriceFixed;
      if (data.inTrial && trialEnds != null) {
        if (next == null) return 'Free month until ${istDay(trialEnds)}.';
        return atMost
            ? 'Free month until ${istDay(trialEnds)}. First payment on '
                  '${istDay(next)}, at most $amount.'
            : 'Free month until ${istDay(trialEnds)}. First $payment on '
                  '${istDay(next)}.';
      }
      if (next == null) return 'UPI AutoPay is on.';
      return atMost
          ? 'Next payment on ${istDay(next)}, at most $amount.'
          : 'Next $payment on ${istDay(next)}.';
    }
    if (data.inTrial && trialEnds != null) {
      if (runsPastFreeMonth) {
        return 'AutoPay is off. Your free month ends on ${istDay(trialEnds)}, '
            'and your plan runs until ${istDay(access!)}. Nothing more is '
            'taken.';
      }
      final String? kept = restart == null ? null : keptFreeMonthLine(restart);
      // The owner rule's own words, with the plan's price from the status.
      return kept ??
          'AutoPay is off. Your free month ends on ${istDay(trialEnds)} — set '
              'up AutoPay${planAmount == null ? '' : ' with $planAmount'} to '
              'continue.';
    }
    if (access != null) {
      return 'AutoPay is off. You keep your plan until ${istDay(access)}. '
          'Nothing more is taken.';
    }
    if (restart != null) {
      // Nothing left: the kept free month (or the paid time) has run out.
      return keptFreeMonthLine(restart) ??
          'AutoPay is off and your plan has ended. Set up AutoPay with '
              '${restart.priceLabel} to continue.';
    }
    return 'AutoPay is off. Nothing more is taken.';
  }

  /// What the confirm promises — the server keeps exactly this.
  ///
  /// [planAmount] is the plan a new registration is for (`monthlyPaise`):
  /// starting again is the ₹399 paid registration, whatever the next
  /// period's charge happens to be frozen at.
  static String _consequence(
    AutopayStatus data, {
    required String? planAmount,
    required bool runsPastFreeMonth,
  }) {
    final DateTime? trialEnds = data.trialEndsAt;
    final DateTime? access = data.accessUntil;
    final String again = planAmount == null
        ? 'setting up AutoPay again'
        : 'setting up AutoPay with a payment of $planAmount';
    if (data.inTrial && trialEnds != null) {
      return runsPastFreeMonth
          ? 'You keep your free month until ${istDay(trialEnds)} and your '
                'plan until ${istDay(access!)}, and nothing is charged. After '
                'that, using the plan again means $again.'
          : 'You keep your free month until ${istDay(trialEnds)}, and nothing '
                'is charged. After it ends, using the plan again means $again.';
    }
    if (access != null) {
      return 'You keep the plan until ${istDay(access)}. Nothing more is '
          'taken.';
    }
    return 'Nothing more is taken.';
  }

  /// The way back's button: the registration's own amount for `paid`.
  static String _restartLabel(PlanOffer o) {
    if (o.kind == MandateKind.paid) {
      return 'Set up AutoPay with ₹${inr(o.registrationRupees)}';
    }
    if (o.kind == MandateKind.trial && o.registrationRefunded) {
      return 'Start my free month';
    }
    return 'Set up AutoPay';
  }
}

/// The reward under a live mandate. The fixed price and its breakdown come
/// from the billing status (the charge row); the estimate before the fix from
/// the consistency meter, read only while the price is not fixed and the
/// switch is on — the web's `RewardInBilling`.
class _RewardInBilling extends ConsumerStatefulWidget {
  const _RewardInBilling({required this.status});

  final AutopayStatus status;

  @override
  ConsumerState<_RewardInBilling> createState() => _RewardInBillingState();
}

class _RewardInBillingState extends ConsumerState<_RewardInBilling> {
  @override
  void initState() {
    super.initState();
    // Fetched on open: the levels card may have held the switch's read since
    // the app started, and it may have been switched off on the web since.
    // Only when it is already held — otherwise the section's own watch is
    // this open's one read. After the frame: no provider changes in build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.exists(consistencyRewardConsentControllerProvider)) {
        ref.invalidate(consistencyRewardConsentControllerProvider);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AutopayStatus status = widget.status;
    final ConsistencyRewardStatus reward = status.consistencyReward!;
    final bool fixed = status.nextChargePriceFixed;
    final bool consented =
        ref
            .watch(consistencyRewardConsentControllerProvider)
            .value
            ?.consented ??
        reward.consented;
    // The meter, only while it can add something (an estimate before the
    // fix, with the switch on) — and never a failed re-read's stale value.
    final AsyncValue<ConsistencyView>? meter = !fixed && consented
        ? ref.watch(contestConsistencyProvider)
        : null;
    final ConsistencyPrice? price = meter == null || meter.hasError
        ? null
        : meter.value?.price;
    final int? amount = status.nextChargeAmountPaise;
    return ConsistencyRewardSection(
      nextDebitAt: status.nextChargeAt,
      fixed: fixed && amount != null
          ? FixedDebitPrice(amountPaise: amount, breakdown: reward.breakdown)
          : null,
      estimate: !fixed && price?.live == true ? price!.estimate : null,
      estimateConsented: price?.consented,
      fixesAt: price?.fixesAt,
      fixing: !fixed && price?.fixing == true,
      minDays: reward.minDays,
    );
  }
}

/// The second step of Stop autopay — the web's alert dialog, inline.
class _StopConfirm extends StatelessWidget {
  const _StopConfirm({
    required this.consequence,
    required this.busy,
    required this.error,
    required this.onStop,
    required this.onKeep,
  });

  final String consequence;
  final bool busy;
  final String? error;
  final VoidCallback onStop;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        border: Border.all(color: LandingColors.glassLine),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Semantics(
        container: true,
        label: 'Stop autopay?',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Stop autopay?',
              style: LandingType.display(20, em: -0.035, lineHeight: 24),
            ),
            const SizedBox(height: 6),
            SettingsPara(consequence),
            if (error != null) ...<Widget>[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: _AutopayPanelState._alert),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    error!,
                    style: LandingType.body(
                      14,
                      weight: FontWeight.w600,
                      lineHeight: 20,
                      color: const Color(0xFFFF8B8F),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            PrimaryButton(
              label: busy ? 'Stopping…' : 'Stop autopay',
              expand: true,
              busy: busy,
              onPressed: busy ? null : onStop,
            ),
            const SizedBox(height: 10),
            GhostButton(
              label: 'Keep autopay',
              expand: true,
              onPressed: busy ? null : onKeep,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.subscription, this.label});

  final SubscriptionState subscription;

  /// What the UPI AutoPay row says, where it says more ("UPI AutoPay on",
  /// "On hold").
  final String? label;

  @override
  Widget build(BuildContext context) {
    final String? fromRow = this.label;
    if (fromRow != null) {
      return LandingChip(
        label: fromRow,
        dot: fromRow == 'On hold' ? LandingColors.xp : LandingColors.live,
      );
    }
    if (subscription.isActive) {
      // Saying which kind of active this is tells the user whether they will
      // be charged again: a 30-day pass and given plan time do not renew.
      final String label;
      if (subscription.isTrial) {
        label = 'Free month';
      } else if (subscription.isRecurring) {
        label = 'Active';
      } else if (subscription.isGranted) {
        label = 'Plan time given';
      } else {
        label = '30-day pass';
      }
      return LandingChip(label: label, dot: LandingColors.live);
    }
    // Not "failed" — a user who has never paid is waiting, not broken.
    //
    // "No plan" only when it is safe to say: the server said so, or the
    // status is the never-paid / ended default. A cancelled subscriber may
    // still hold a pass we cannot see, so that reads as what we do know.
    final String label;
    if (subscription.entitled == false ||
        subscription.status == null ||
        subscription.status == 'inactive') {
      label = 'No plan';
    } else {
      label = 'Not renewing';
    }
    return LandingChip(label: label, dot: LandingColors.xp);
  }
}

/// A 30-day pass or plan time given — the web's pass and given heroes: when
/// it ends, the pass's bar, that nothing renews, and the way to continue with
/// UPI AutoPay when the server would register it now.
class _PassOrGiven extends StatelessWidget {
  const _PassOrGiven({
    required this.kind,
    required this.facts,
    required this.until,
    required this.offer,
  });

  final PlanKind kind;
  final PlanFacts facts;
  final DateTime until;
  final PlanOffer? offer;

  @override
  Widget build(BuildContext context) {
    final TextStyle body = LandingType.body(
      16,
      lineHeight: 25,
      color: LandingColors.ink88,
    );
    final List<Widget> children;
    if (kind == PlanKind.pass) {
      // The pass's own dates — [until] is the latest of all access, and runs
      // past the pass when time was given after it.
      final DateTime passEnd = facts.passEndsAt ?? until;
      final DateTime start =
          facts.passStartsAt ?? passEnd.subtract(const Duration(days: 30));
      final ({int percent, int day, int days})? bar = progressBetween(
        start,
        passEnd,
      );
      children = <Widget>[
        PlanHeadline('Your pass ends on ${untilDay(passEnd)}'),
        if (bar != null) ...<Widget>[
          const SizedBox(height: 14),
          PlanBar(
            percent: bar.percent,
            label: '30-day pass, day ${bar.day} of ${bar.days}',
            start: istDay(start),
            end: untilDay(passEnd),
          ),
        ],
        const SizedBox(height: 12),
        PassPaidLine(since: start, style: body),
        if (until.isAfter(passEnd)) ...<Widget>[
          const SizedBox(height: 6),
          Text('Your plan runs until ${untilDay(until)}.', style: body),
        ],
      ];
    } else {
      children = <Widget>[
        PlanHeadline('Your plan runs until ${untilDay(until)}'),
        const SizedBox(height: 12),
        Text('Plan time given to you. Nothing is taken for it.', style: body),
      ];
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ...children,
        if (offer != null) ...<Widget>[
          const SizedBox(height: 14),
          ContinueWithAutopay(until: until, offer: offer!),
        ],
      ],
    );
  }
}

/// The refund & cancellation policy, which names every way to stop AutoPay.
const String _refundPolicyUrl = 'https://www.plexaverse.com/refund-policy';

/// The web's "Refund & Cancellation Policy" link under "Other ways to stop":
/// 15 semibold white, underlined, a 44px target; opens the policy.
class _RefundPolicyLink extends ConsumerWidget {
  const _RefundPolicyLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    link: true,
    child: LandingPressable(
      isButton: false,
      onTap: () => openLinkAndReport(context, ref, _refundPolicyUrl),
      builder: (BuildContext context, bool pressed) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: Text(
            'Refund & Cancellation Policy',
            style:
                LandingType.body(
                  15,
                  weight: FontWeight.w600,
                  color: LandingColors.white,
                ).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: LandingColors.white.withValues(alpha: 0.4),
                ),
          ),
        ),
      ),
    ),
  );
}
