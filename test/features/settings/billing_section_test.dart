import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plexaverse/core/network/failure.dart';
import 'package:plexaverse/core/platform/checkout.dart';
import 'package:plexaverse/features/pricing/data/pricing_repositories.dart';
import 'package:plexaverse/features/pricing/domain/consistency_reward.dart';
import 'package:plexaverse/features/pricing/domain/pricing_repository.dart';
import 'package:plexaverse/features/settings/application/account_extras_controller.dart';
import 'package:plexaverse/features/settings/application/settings_controllers.dart';
import 'package:plexaverse/features/settings/domain/account_extras.dart';
import 'package:plexaverse/features/settings/domain/settings_repository.dart';
import 'package:plexaverse/features/settings/presentation/widgets/billing_section.dart';
import 'package:plexaverse/features/settings/presentation/widgets/billing_state_row.dart';

/// The Settings billing section: the plan's status, and — on a UPI AutoPay
/// account — the mandate with the user's own Stop autopay
/// (TOKEN_AUTOPAY_SPEC.md D17, §4.4). Wallet XP was retired on 10 Nov 2026,
/// so there is no balance, no "top up", and no "XP" anywhere. And the
/// buyer's GST State: shown, changeable, and asked before the way back pays.

/// The pricing backend for this section: the mandate's status as scripted,
/// the stop as the server answers it, and the offer the way back reads.
class _Billing extends FakePricingRepository {
  _Billing({
    this.status = const AutopayStatus(),
    this.after,
    this.offer,
    this.documents = const <TaxDocument>[],
  });

  /// The account's GST documents, newest first.
  final List<TaxDocument> documents;

  @override
  Future<List<TaxDocument>> fetchTaxDocuments() async => documents;

  AutopayStatus status;

  /// What the status reads once a stop has gone through.
  final AutopayStatus? after;

  /// The registration the server would open now (the way back).
  final TokenOffer? offer;

  StopAutopayResult stopResult = const StopAutopayResult(revokeConfirmed: true);

  /// The server's 500 sentence for the next stop, if any.
  String? stopFails;
  int stops = 0;
  int creates = 0;
  int configReads = 0;

  /// The next registration is refused with 400 AUTOPAY_DISABLED, and the
  /// config read after it offers no UPI AutoPay.
  bool closeRegistrations = false;

  @override
  Future<AutopayStatus> fetchAutopayStatus() async => status;

  @override
  Future<StopAutopayResult> stopAutopay() async {
    stops++;
    final String? fails = stopFails;
    if (fails != null) {
      final RequestOptions request = RequestOptions(path: '/autopay/stop');
      throw DioException(
        requestOptions: request,
        response: Response<dynamic>(requestOptions: request, statusCode: 500),
        error: ServerFailure(message: fails, errorCode: 'INTERNAL'),
      );
    }
    if (after != null) status = after!;
    return stopResult;
  }

  @override
  Future<PlanPricing> fetchPricing({String? countryCode}) async =>
      const PlanPricing(personalPrice: 399, companyPrice: 1199);

  @override
  Future<PaymentConfig> fetchPaymentConfig() async {
    configReads++;
    final TokenOffer? now = creates > 0 && closeRegistrations ? null : offer;
    return PaymentConfig(indiaTokenAutopay: now != null, tokenOffer: now);
  }

  @override
  Future<MandateIntent> createMandate({
    required String planType,
    required String countryCode,
    required String copyVersion,
  }) async {
    creates++;
    if (closeRegistrations) {
      final RequestOptions request = RequestOptions(path: '/autopay/create');
      throw DioException(
        requestOptions: request,
        response: Response<dynamic>(requestOptions: request, statusCode: 400),
        error: const ServerFailure(
          message:
              'Autopay is not available right now. You can pay for one month '
              'instead.',
          errorCode: 'AUTOPAY_DISABLED',
        ),
      );
    }
    return super.createMandate(
      planType: planType,
      countryCode: countryCode,
      copyVersion: copyVersion,
    );
  }
}

// 16 Dec 2026 and 16 Jan 2027, 10:00 IST.
final DateTime _dec16 = DateTime.utc(2026, 12, 16, 4, 30);
final DateTime _jan16 = DateTime.utc(2027, 1, 16, 4, 30);

void main() {
  late _Billing billing;

  Future<List<String>> pump(
    WidgetTester tester,
    SubscriptionState subscription, {
    _Billing? repo,
    PlanFacts? facts,
    Widget section = const BillingSection(preferences: UserPreferences()),
  }) async {
    billing = repo ?? _Billing();
    await tester.pumpWidget(
      ProviderScope(
        retry: (int _, Object _) => null,
        overrides: [
          pricingRepositoryProvider.overrideWithValue(billing),
          // No platform here: the device is taken to have a UPI app, and
          // the sheet is the mock flavour's.
          upiAppProbeProvider.overrideWithValue(const AssumeUpiApp()),
          checkoutProvider.overrideWithValue(const MockCheckout()),
          if (facts != null)
            planFactsProvider.overrideWith((Ref ref) async => facts),
          accountSnapshotProvider.overrideWith(
            (Ref ref) async => AccountSnapshot(
              user: const AccountIdentity(id: 'u1', name: 'A', email: 'a@b.c'),
              subscription: subscription,
            ),
          ),
          geoPricingProvider.overrideWith(
            (Ref ref) async =>
                const GeoPricing(personalPrice: 399, companyPrice: 1199),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: section)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    return texts(tester);
  }

  void expectNoXp(List<String> text) {
    for (final String line in text) {
      expect(RegExp(r'\bXP\b').hasMatch(line), isFalse, reason: line);
      expect(line.toLowerCase().contains('top up'), isFalse, reason: line);
      expect(line.toLowerCase().contains('top-up'), isFalse, reason: line);
    }
  }

  /// No promise of a way to cancel: the word for this control is "stop".
  void expectNoCancelPromise(List<String> text) {
    for (final String line in text) {
      expect(
        RegExp(
          r'cancel\s+any\s*time|cancel\s+from\s+settings',
          caseSensitive: false,
        ).hasMatch(line),
        isFalse,
        reason: line,
      );
    }
  }

  testWidgets('a recurring plan reads Active and renews', (
    WidgetTester tester,
  ) async {
    final List<String> text = await pump(
      tester,
      SubscriptionState(
        status: 'active',
        paymentMode: 'subscription',
        currentPeriodEnd: DateTime(2026, 12, 1),
      ),
    );
    expect(text, contains('Active'));
    expect(text.any((String l) => l.startsWith('Renews on')), isTrue);
    expectNoCancelPromise(text);
    expect(text, contains('What your plan includes'));
    expectNoXp(text);
  });

  testWidgets('a one-time purchase reads as a 30-day pass', (
    WidgetTester tester,
  ) async {
    final List<String> text = await pump(
      tester,
      SubscriptionState(
        status: 'active',
        paymentMode: 'onetime',
        currentPeriodEnd: DateTime(2026, 12, 1),
      ),
    );
    expect(text, contains('30-day pass'));
    expect(text.any((String l) => l.startsWith('Active until')), isTrue);
    // No mandate on the account: nothing to stop.
    expect(text, isNot(contains('Stop autopay')));
    expectNoXp(text);
  });

  testWidgets('no plan says what is free and offers plans', (
    WidgetTester tester,
  ) async {
    final List<String> text = await pump(tester, const SubscriptionState());
    expect(text, contains('No plan'));
    expect(text, contains('See plans'));
    // Without a server verdict a pass holder looks exactly like this, so the
    // caption must not claim AI features are unavailable.
    expect(text.any((String l) => l.contains('need a plan')), isFalse);
    expect(text.any((String l) => l.contains('may not show here yet')), isTrue);
    expectNoXp(text);
  });

  testWidgets('a cancelled subscriber is not told they have no plan', (
    WidgetTester tester,
  ) async {
    final List<String> text = await pump(
      tester,
      const SubscriptionState(status: 'cancelled', paymentMode: 'subscription'),
    );
    expect(text, contains('Not renewing'));
    expect(text, isNot(contains('No plan')));
    expectNoXp(text);
  });

  testWidgets('a pass holder the server calls entitled reads as active', (
    WidgetTester tester,
  ) async {
    // status stays 'inactive': a pass never writes it. The verdict decides.
    final List<String> text = await pump(
      tester,
      SubscriptionState(
        status: 'inactive',
        entitled: true,
        entitlementReason: 'recent_purchase',
        accessEndsAt: DateTime(2026, 12, 5),
      ),
    );
    expect(text, contains('30-day pass'));
    expect(text, isNot(contains('No plan')));
    expect(text.any((String l) => l.startsWith('Active until')), isTrue);
    expect(text, contains('What your plan includes'));
    expectNoXp(text);
  });

  testWidgets('given plan time reads as given, with its end date', (
    WidgetTester tester,
  ) async {
    final List<String> text = await pump(
      tester,
      SubscriptionState(
        entitled: true,
        entitlementReason: 'granted',
        accessEndsAt: DateTime(2026, 12, 10),
      ),
    );
    expect(text, contains('Plan time given'));
    expect(text.any((String l) => l.startsWith('Active until')), isTrue);
    expectNoXp(text);
  });

  testWidgets('a server "not entitled" says no plan plainly', (
    WidgetTester tester,
  ) async {
    final List<String> text = await pump(
      tester,
      const SubscriptionState(
        status: 'cancelled',
        entitled: false,
        entitlementReason: 'lapsed',
      ),
    );
    expect(text, contains('No plan'));
    expect(
      text.any((String l) => l.contains('may not show here yet')),
      isFalse,
    );
    expect(text, contains('See plans'));
    expectNoXp(text);
  });

  group('UPI AutoPay', () {
    const SubscriptionState trial = SubscriptionState(
      status: 'active',
      paymentMode: 'subscription',
      entitled: true,
      entitlementReason: 'subscription_trial',
    );

    AutopayStatus liveTrial() => AutopayStatus(
      rail: 'token',
      tokenStatus: 'confirmed',
      canStop: true,
      nextChargeAt: _dec16,
      nextChargeAmountPaise: 39900,
      monthlyPaise: 39900,
      accessUntil: _dec16,
      inTrial: true,
      trialEndsAt: _dec16,
    );

    testWidgets('the free month says the first payment, its amount and date, '
        'and links nowhere to buy', (WidgetTester tester) async {
      final List<String> text = await pump(
        tester,
        trial,
        repo: _Billing(status: liveTrial()),
      );
      expect(text, contains('Free month'));
      // The board's hero: the headline, the first debit's box and what
      // stopping keeps.
      expect(text, contains('Free until 16 Dec'));
      expect(text, contains('16 Dec · first debit'));
      expect(text, contains('₹399'));
      expect(
        text,
        contains('Including GST. We send you a notice before it is taken.'),
      );
      expect(
        text,
        contains(
          'If you stop, you keep the free month to 16 Dec and no debit is '
          'taken.',
        ),
      );
      expect(text, contains('Stop autopay'));
      // The 17 Nov sentence is false under the owner rule of 21 Nov 2026.
      expect(
        text,
        isNot(
          contains(
            'Cancelling the autopay ends your free month straight away.',
          ),
        ),
      );
      // No link to Pricing while a mandate is live.
      expect(text, isNot(contains('What your plan includes')));
      expect(text, isNot(contains('See plans')));
      expectNoCancelPromise(text);
      expectNoXp(text);
    });

    testWidgets('a debit notice lands on the next debit\'s own box, not the '
        'whole panel (the web\'s id="debit")', (WidgetTester tester) async {
      final GlobalKey debit = GlobalKey();
      await pump(
        tester,
        trial,
        repo: _Billing(status: liveTrial()),
        section: BillingSection(
          preferences: const UserPreferences(),
          anchors: <String, GlobalKey>{'debit': debit},
          fromNotice: true,
        ),
      );
      final Finder box = find.byKey(debit);
      expect(box, findsOneWidget);
      expect(
        find.descendant(of: box, matching: find.text('16 Dec · first debit')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: box, matching: find.text('From your notice')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: box, matching: find.text('Free until 16 Dec')),
        findsNothing,
      );
    });

    testWidgets('Stop autopay asks first, says the free month is kept, and '
        'stops only on the second press', (WidgetTester tester) async {
      final _Billing repo = _Billing(
        status: liveTrial(),
        after: AutopayStatus(
          rail: 'token',
          tokenStatus: 'cancelled',
          stopped: true,
          accessUntil: _dec16,
          inTrial: true,
          trialEndsAt: _dec16,
        ),
        offer: TokenOffer(
          kind: MandateKind.paid,
          registrationPaise: 39900,
          registrationRefunded: false,
          monthlyPaise: 39900,
          maxAmountPaise: 39900,
          freeDays: 0,
          copyVersion: kAutopayCheckoutCopyVersion,
          firstChargeAt: _dec16,
          keptTrialEndsAt: _dec16,
        ),
      );
      await pump(tester, trial, repo: repo);

      // Step one: the button opens the confirm and stops nothing.
      await tester.tap(find.text('Stop autopay'));
      await tester.pump();
      expect(repo.stops, 0);
      List<String> text = texts(tester);
      expect(text, contains('Stop autopay?'));
      expect(
        text,
        contains(
          'You keep your free month until 16 Dec, and nothing is charged. '
          'After it ends, using the plan again means setting up AutoPay with '
          'a payment of ₹399.',
        ),
      );
      expect(text, contains('Keep autopay'));

      // "Keep autopay" backs out without a call.
      await tester.tap(find.text('Keep autopay'));
      await tester.pump();
      expect(repo.stops, 0);
      expect(texts(tester), isNot(contains('Stop autopay?')));

      // Step two: confirm.
      await tester.tap(find.text('Stop autopay'));
      await tester.pump();
      await tester.tap(find.text('Stop autopay').last);
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(repo.stops, 1);
      text = texts(tester);
      expect(text, contains('AutoPay is stopped'));
      expect(
        text,
        contains('You keep the free month to 16 Dec. No debit is taken.'),
      );
      expect(text, contains('Your UPI app may take a few minutes to show it.'));
      // Not offered the way back in the same breath as the stop.
      expect(text, isNot(contains('Set up AutoPay with ₹399')));
      expect(text, isNot(contains('Stop autopay')));
      expectNoCancelPromise(text);
    });

    testWidgets('after a payment, the confirm keeps the plan to the end of '
        'the paid period', (WidgetTester tester) async {
      await pump(
        tester,
        const SubscriptionState(
          status: 'active',
          entitled: true,
          entitlementReason: 'subscription_active',
        ),
        repo: _Billing(
          status: AutopayStatus(
            rail: 'token',
            tokenStatus: 'confirmed',
            canStop: true,
            nextChargeAt: _jan16,
            nextChargeAmountPaise: 39900,
            accessUntil: _jan16,
          ),
        ),
      );
      expect(texts(tester), contains('Paid until 16 Jan'));
      expect(texts(tester), contains('16 Jan · next debit'));
      expect(texts(tester), contains('₹399'));
      // A token row says nothing generic about renewing: the panel does.
      expect(texts(tester).any((String l) => l.startsWith('Renews on')), false);

      await tester.tap(find.text('Stop autopay'));
      await tester.pump();
      expect(
        texts(tester),
        contains('You keep the plan until 16 Jan. Nothing more is taken.'),
      );
    });

    testWidgets('a stop with a debit already announced says it is refunded '
        'if it lands', (WidgetTester tester) async {
      final _Billing repo = _Billing(status: liveTrial())
        ..stopResult = const StopAutopayResult(debitInFlight: true);
      await pump(tester, trial, repo: repo);
      await tester.tap(find.text('Stop autopay'));
      await tester.pump();
      await tester.tap(find.text('Stop autopay').last);
      await tester.pump();
      await tester.pump();
      expect(
        texts(tester),
        contains(
          'A payment your UPI app already announced may still go through. If '
          'it does, we refund it in full.',
        ),
      );
    });

    testWidgets('a failed stop says why and keeps the confirm open', (
      WidgetTester tester,
    ) async {
      final _Billing repo = _Billing(status: liveTrial())
        ..stopFails =
            'We could not stop autopay just now. Try again, or stop it in '
            'your UPI app.';
      await pump(tester, trial, repo: repo);
      await tester.tap(find.text('Stop autopay'));
      await tester.pump();
      await tester.tap(find.text('Stop autopay').last);
      await tester.pump();
      await tester.pump();
      expect(repo.stops, 1);
      final List<String> text = texts(tester);
      expect(text, contains('Stop autopay?'));
      expect(
        text,
        contains(
          'We could not stop autopay just now. Try again, or stop it in your '
          'UPI app.',
        ),
      );
    });

    testWidgets('AutoPay off in a kept free month: how long it runs, and the '
        '₹399 way back', (WidgetTester tester) async {
      final DateTime soon = DateTime.now().add(const Duration(days: 10));
      final _Billing repo = _Billing(
        status: AutopayStatus(
          rail: 'token',
          tokenStatus: 'cancelled',
          stopped: true,
          accessUntil: soon,
          inTrial: true,
          trialEndsAt: soon,
        ),
        offer: TokenOffer(
          kind: MandateKind.paid,
          registrationPaise: 39900,
          registrationRefunded: false,
          monthlyPaise: 39900,
          maxAmountPaise: 39900,
          freeDays: 0,
          copyVersion: kAutopayCheckoutCopyVersion,
          firstChargeAt: soon,
          keptTrialEndsAt: soon,
        ),
      );
      final List<String> text = await pump(tester, trial, repo: repo);
      expect(
        text,
        contains(
          'AutoPay is off. Your free month ends on ${istDay(soon)} — set up '
          'AutoPay with ₹399 to continue.',
        ),
      );
      expect(text, contains('Set up AutoPay with ₹399'));
      expect(text, isNot(contains('Stop autopay')));
      // AutoPay is off, so Pricing may be linked again.
      expect(text, contains('What your plan includes'));
      expectNoCancelPromise(text);
    });

    testWidgets('the Stop confirm quotes the plan, never a ₹1 next charge', (
      WidgetTester tester,
    ) async {
      // A test lever brought the first debit forward at ₹1: that is the NEXT
      // payment, not what starting again costs.
      await pump(
        tester,
        trial,
        repo: _Billing(
          status: AutopayStatus(
            rail: 'token',
            tokenStatus: 'confirmed',
            canStop: true,
            nextChargeAt: _dec16,
            nextChargeAmountPaise: 100,
            monthlyPaise: 39900,
            accessUntil: _dec16,
            inTrial: true,
            trialEndsAt: _dec16,
          ),
        ),
      );
      expect(texts(tester), contains('16 Dec · first debit'));
      expect(texts(tester), contains('₹1'));
      await tester.tap(find.text('Stop autopay'));
      await tester.pump();
      final List<String> text = texts(tester);
      expect(
        text,
        contains(
          'You keep your free month until 16 Dec, and nothing is charged. '
          'After it ends, using the plan again means setting up AutoPay with '
          'a payment of ₹399.',
        ),
      );
      expect(text.any((String l) => l.contains('a payment of ₹1.')), isFalse);
    });

    testWidgets('a kept free month with no UPI AutoPay to offer back still '
        'says the ₹399 it takes to continue', (WidgetTester tester) async {
      final DateTime soon = DateTime.now().add(const Duration(days: 10));
      final List<String> text = await pump(
        tester,
        trial,
        // No offer: the rail is dark, so the way back reads as the pass.
        repo: _Billing(
          status: AutopayStatus(
            rail: 'token',
            tokenStatus: 'cancelled',
            stopped: true,
            monthlyPaise: 39900,
            accessUntil: soon,
            inTrial: true,
            trialEndsAt: soon,
          ),
        ),
      );
      expect(
        text,
        contains(
          'AutoPay is off. Your free month ends on ${istDay(soon)} — set up '
          'AutoPay with ₹399 to continue.',
        ),
      );
    });

    testWidgets('a way back refused as AUTOPAY_DISABLED reads the offer '
        'again instead of failing on every tap', (WidgetTester tester) async {
      final DateTime soon = DateTime.now().add(const Duration(days: 10));
      final _Billing repo = _Billing(
        status: AutopayStatus(
          rail: 'token',
          tokenStatus: 'cancelled',
          stopped: true,
          monthlyPaise: 39900,
          accessUntil: soon,
          inTrial: true,
          trialEndsAt: soon,
        ),
        offer: TokenOffer(
          kind: MandateKind.paid,
          registrationPaise: 39900,
          registrationRefunded: false,
          monthlyPaise: 39900,
          maxAmountPaise: 39900,
          freeDays: 0,
          copyVersion: kAutopayCheckoutCopyVersion,
          firstChargeAt: soon,
          keptTrialEndsAt: soon,
        ),
      )..closeRegistrations = true;
      // Declared in onboarding: the registration opens without a State ask.
      await repo.saveBillingState(
        stateCode: '29',
        source: BillingStateSource.onboarding,
      );
      await pump(tester, trial, repo: repo);
      expect(texts(tester), contains('Set up AutoPay with ₹399'));
      final int readsBefore = repo.configReads;

      await tester.tap(find.text('Set up AutoPay with ₹399'));
      for (int i = 0; i < 6; i++) {
        await tester.pump();
      }

      expect(repo.creates, 1);
      expect(repo.configReads, greaterThan(readsBefore));
      final List<String> text = texts(tester);
      // The button that can only fail is gone; the reason stays.
      expect(text, isNot(contains('Set up AutoPay with ₹399')));
      expect(
        text,
        contains(
          'Autopay is not available right now. You can pay for one month '
          'instead.',
        ),
      );
      expectNoCancelPromise(text);
    });

    testWidgets('an unreadable status says neither "Renews on" nor links to '
        'Pricing — a live mandate is as likely as not', (
      WidgetTester tester,
    ) async {
      final List<String> text = await pump(
        tester,
        SubscriptionState(
          status: 'active',
          paymentMode: 'subscription',
          entitled: true,
          entitlementReason: 'subscription_active',
          currentPeriodEnd: DateTime(2027, 1, 16),
        ),
        repo: _Unreadable(),
      );
      expect(text.any((String l) => l.startsWith('Renews on')), isFalse);
      expect(text, isNot(contains('What your plan includes')));
      expect(text, isNot(contains('See plans')));
    });

    testWidgets('an unreadable status still says where AutoPay can be '
        'stopped', (WidgetTester tester) async {
      final List<String> text = await pump(tester, trial, repo: _Unreadable());
      expect(
        text,
        contains(
          'We could not load your billing details. You can also stop your '
          'UPI AutoPay in your UPI app.',
        ),
      );
      expect(text, contains('Try again'));
    });
  });

  group('Plan & billing states', () {
    const SubscriptionState trial = SubscriptionState(
      status: 'active',
      paymentMode: 'subscription',
      entitled: true,
      entitlementReason: 'subscription_trial',
    );
    const SubscriptionState active = SubscriptionState(
      status: 'active',
      entitled: true,
      entitlementReason: 'subscription_active',
    );

    testWidgets('the free month draws its bar from the first day to the last', (
      WidgetTester tester,
    ) async {
      final DateTime now = DateTime.now();
      final DateTime start = now.subtract(const Duration(days: 10));
      final DateTime end = start.add(const Duration(days: 30));
      await pump(
        tester,
        trial,
        repo: _Billing(
          status: AutopayStatus(
            rail: 'token',
            tokenStatus: 'confirmed',
            canStop: true,
            nextChargeAt: end,
            nextChargeAmountPaise: 39900,
            monthlyPaise: 39900,
            accessUntil: end,
            inTrial: true,
            trialStartsAt: start,
            trialEndsAt: end,
            mandateSetUpAt: start,
            mandateMaxPaise: 39900,
          ),
        ),
      );
      final List<String> text = texts(tester);
      expect(text, contains('Free month'));
      expect(text.any((String l) => l.startsWith('Free until ')), isTrue);
      expect(text, contains('Today, ${istDay(now)}'));
      expect(
        find.bySemanticsLabel(RegExp(r'^Free month, day 1[01] of 30$')),
        findsOneWidget,
      );
      expect(
        text,
        contains(
          'Set up in your UPI app on ${istDay(start)}, for up to ₹399 a '
          'month.',
        ),
      );
      expectNoXp(text);
      expectNoCancelPromise(text);
    });

    testWidgets('a fixed price is exactly what is taken, with its breakdown', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        active,
        repo: _Billing(
          status: AutopayStatus(
            rail: 'token',
            tokenStatus: 'confirmed',
            canStop: true,
            nextChargeAt: _jan16,
            nextChargeAmountPaise: 6000,
            nextChargeBasePaise: 39900,
            nextChargePriceFixed: true,
            monthlyPaise: 39900,
            accessUntil: _jan16,
            consistencyReward: const ConsistencyRewardStatus(
              live: true,
              consented: true,
              pricing: 'consistency',
              breakdown: 'Plan ₹399 − consistency reward 85% = ₹60',
            ),
          ),
        ),
      );
      final List<String> text = texts(tester);
      expect(text, contains('UPI AutoPay on'));
      expect(text, contains('₹60'));
      expect(
        text,
        contains(
          'Including GST. Exactly this amount is taken, the same as in our '
          'notice.',
        ),
      );
      expect(text, contains('Plan ₹399 − consistency reward 85% = ₹60'));
      expect(text.any((String l) => l.startsWith('at most')), isFalse);
      // Let the reward card's read of the switch land.
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('after a payment, the last one paid and its invoice', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        active,
        repo: _Billing(
          status: AutopayStatus(
            rail: 'token',
            tokenStatus: 'confirmed',
            canStop: true,
            nextChargeAt: _jan16,
            nextChargeAmountPaise: 39900,
            monthlyPaise: 39900,
            accessUntil: _jan16,
          ),
          documents: <TaxDocument>[
            TaxDocument(
              id: 'cn1',
              kind: TaxDocumentKind.creditNote,
              number: 'PXC/2627/000002',
              issuedAt: _dec16,
              totalPaise: 1000,
            ),
            TaxDocument(
              id: 'inv1',
              kind: TaxDocumentKind.invoice,
              number: 'PX/2627/000009',
              issuedAt: _dec16,
              totalPaise: 6400,
            ),
          ],
        ),
      );
      await tester.pump();
      final List<String> text = texts(tester);
      expect(text, contains('Last paid · ₹64 on ${istDay(_dec16)}'));
      expect(text, contains('GST invoice PX/2627/000009'));
      expect(find.bySemanticsLabel('View PX/2627/000009'), findsOneWidget);
      expect(text.any((String l) => l.contains('PXC/')), isTrue);
      // Let the reward card's read of the switch land.
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('before the fix with the reward live, the debit is at most '
        'the plan', (WidgetTester tester) async {
      await pump(
        tester,
        active,
        repo: _Billing(
          status: AutopayStatus(
            rail: 'token',
            tokenStatus: 'confirmed',
            canStop: true,
            nextChargeAt: _jan16,
            nextChargeAmountPaise: 39900,
            monthlyPaise: 39900,
            accessUntil: _jan16,
            consistencyReward: const ConsistencyRewardStatus(live: true),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final List<String> text = texts(tester);
      expect(text, contains('at most ₹399'));
      expect(
        text,
        contains(
          'Including GST. We fix the amount 3 days before and send you a '
          'notice that day.',
        ),
      );
      expectNoXp(text);
    });

    testWidgets('a debit not taken puts the plan on hold, with the bank\'s '
        'reason and the way back', (WidgetTester tester) async {
      await pump(
        tester,
        const SubscriptionState(status: 'halted', entitled: false),
        repo: _Billing(
          status: AutopayStatus(
            rail: 'token',
            tokenStatus: 'confirmed',
            monthlyPaise: 39900,
            onHold: AutopayHold(
              since: _jan16,
              debitAt: _jan16,
              amountPaise: 6000,
              reason: AutopayHoldReason.insufficientFunds,
            ),
          ),
          offer: TokenOffer(
            kind: MandateKind.paid,
            registrationPaise: 39900,
            registrationRefunded: false,
            monthlyPaise: 39900,
            maxAmountPaise: 39900,
            freeDays: 0,
            copyVersion: kAutopayCheckoutCopyVersion,
          ),
        ),
      );
      await tester.pump();
      final List<String> text = texts(tester);
      expect(text, contains('On hold'));
      expect(text, contains('Your plan is on hold'));
      expect(
        text,
        contains(
          "The 16 Jan debit of ₹60 was not taken. Your bank's reason: not "
          'enough money in the account. Nothing was taken, so there is '
          'nothing to refund.',
        ),
      );
      expect(text, contains('Still open'));
      expect(text, contains('Stopped until you restart'));
      expect(text, contains('Set up AutoPay with ₹399'));
      expect(
        text,
        contains(
          '₹399 including GST, taken now by your UPI app. Your plan restarts '
          'once it goes through.',
        ),
      );
      expect(text, isNot(contains('Stop autopay')));
      expectNoXp(text);
      expectNoCancelPromise(text);
    });

    testWidgets('a 30-day pass says when it ends, that nothing renews, and how '
        'to continue with UPI AutoPay', (WidgetTester tester) async {
      final DateTime start = DateTime.now().subtract(const Duration(days: 5));
      final DateTime end = start.add(const Duration(days: 30));
      await pump(
        tester,
        const SubscriptionState(
          status: 'active',
          paymentMode: 'one_time',
          entitled: true,
          entitlementReason: 'recent_purchase',
        ),
        repo: _Billing(
          offer: TokenOffer(
            kind: MandateKind.paid,
            registrationPaise: 39900,
            registrationRefunded: false,
            monthlyPaise: 39900,
            maxAmountPaise: 39900,
            freeDays: 0,
            copyVersion: kAutopayCheckoutCopyVersion,
          ),
          documents: <TaxDocument>[
            TaxDocument(
              id: 'inv1',
              kind: TaxDocumentKind.invoice,
              number: 'PX/2627/000010',
              issuedAt: start,
              totalPaise: 39900,
            ),
          ],
        ),
        facts: PlanFacts(
          testAccount: false,
          entitled: true,
          reason: 'recent_purchase',
          accessEndsAt: end,
          passStartsAt: start,
          passEndsAt: end,
          passCurrency: 'INR',
        ),
      );
      await tester.pump();
      final List<String> text = texts(tester);
      expect(text, contains('Your pass ends on ${istDay(end)}'));
      expect(
        text,
        contains(
          '₹399 paid on ${istDay(start)}, including GST. Nothing renews by '
          'itself.',
        ),
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^30-day pass, day [56] of 30$')),
        findsOneWidget,
      );
      expect(text, contains('Continue after ${istDay(end)} with UPI AutoPay'));
      expect(
        text,
        contains('You choose; nothing happens unless you set it up.'),
      );
      expectNoXp(text);
    });

    testWidgets('given plan time says nothing is taken for it', (
      WidgetTester tester,
    ) async {
      final DateTime end = DateTime.now().add(const Duration(days: 20));
      await pump(
        tester,
        const SubscriptionState(
          status: 'active',
          entitled: true,
          entitlementReason: 'granted',
        ),
        facts: PlanFacts(
          testAccount: false,
          entitled: true,
          reason: 'granted',
          accessEndsAt: end,
        ),
      );
      await tester.pump();
      final List<String> text = texts(tester);
      expect(text, contains('Plan time given'));
      expect(text, contains('Your plan runs until ${istDay(end)}'));
      expect(
        text,
        contains('Plan time given to you. Nothing is taken for it.'),
      );
    });
  });

  group('the buyer\'s GST State', () {
    const SubscriptionState trial = SubscriptionState(
      status: 'active',
      paymentMode: 'subscription',
      entitled: true,
      entitlementReason: 'subscription_trial',
    );

    /// Past the fake backend's latency and the sheet's slide.
    Future<void> step(WidgetTester tester) async {
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    testWidgets('an India account with none sees it is not set, and adds it '
        'from Settings', (WidgetTester tester) async {
      final _Billing repo = _Billing();
      List<String> text = await pump(
        tester,
        const SubscriptionState(),
        repo: repo,
      );
      expect(text, contains('GST State'));
      expect(text, contains('Not set yet'));
      // The web's GstDetailsPanel: the reason while none is on record.
      expect(text, contains('It is printed on your GST invoices.'));

      // The invoices' empty state and the GSTIN card sit below it now.
      await tester.ensureVisible(find.text('Add your State'));
      await tester.tap(find.text('Add your State'));
      await step(tester);
      // The web's StatePickerDialog: "Your GST State", the region's
      // suggestion first and selected; nothing saved yet.
      expect(find.text('Your GST State'), findsOneWidget);
      expect(find.text('Maharashtra (27)'), findsOneWidget);
      expect(find.text('Suggested from your region'), findsOneWidget);
      expect((await repo.fetchBillingState()).stateCode, isNull);

      // A different choice, found by name.
      await tester.enterText(
        find.descendant(
          of: find.byType(GstStateSheet),
          matching: find.byType(EditableText),
        ),
        'bih',
      );
      await tester.pump();
      await tester.tap(find.text('Bihar (10)'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await step(tester);

      final BillingState saved = await repo.fetchBillingState();
      expect(saved.stateCode, '10');
      expect(saved.source, BillingStateSource.settings);
      text = texts(tester);
      expect(find.byType(GstStateSheet), findsNothing);
      expect(text, contains('Bihar (10)'));
      expect(
        text,
        contains(
          'Printed on your invoices. A change applies to future invoices '
          'only.',
        ),
      );
      expect(text, contains('Saved. Invoices from now on show Bihar (10).'));
      expect(text, contains('Change'));
    });

    testWidgets('a buyer abroad with no State is shown none', (
      WidgetTester tester,
    ) async {
      final List<String> text = await pump(
        tester,
        const SubscriptionState(),
        repo: _Abroad(),
      );
      expect(text, isNot(contains('GST State')));
      expect(text, isNot(contains('Add your State')));
    });

    testWidgets('the way back asks the State first, then opens the '
        'registration — once', (WidgetTester tester) async {
      final DateTime soon = DateTime.now().add(const Duration(days: 10));
      final _Billing repo = _Billing(
        status: AutopayStatus(
          rail: 'token',
          tokenStatus: 'cancelled',
          stopped: true,
          monthlyPaise: 39900,
          accessUntil: soon,
          inTrial: true,
          trialEndsAt: soon,
        ),
        offer: TokenOffer(
          kind: MandateKind.paid,
          registrationPaise: 39900,
          registrationRefunded: false,
          monthlyPaise: 39900,
          maxAmountPaise: 39900,
          freeDays: 0,
          copyVersion: kAutopayCheckoutCopyVersion,
          firstChargeAt: soon,
          keptTrialEndsAt: soon,
        ),
      );
      await pump(tester, trial, repo: repo);

      await tester.tap(find.text('Set up AutoPay with ₹399'));
      await step(tester);
      expect(repo.creates, 0);
      expect(find.text('Which State are you in?'), findsOneWidget);
      expect(find.text('Set up AutoPay with ₹399'), findsNothing);

      await tester.tap(find.text('Save and continue'));
      await step(tester);
      final BillingState saved = await repo.fetchBillingState();
      expect(saved.stateCode, '27');
      expect(saved.source, BillingStateSource.checkout);
      expect(repo.creates, 1);
      expect(find.text('Which State are you in?'), findsNothing);
    });
  });
}

/// An account outside India, with no State on record.
class _Abroad extends _Billing {
  @override
  Future<BillingState> fetchBillingState() async =>
      const BillingState(isIndia: false);
}

class _Unreadable extends _Billing {
  @override
  Future<AutopayStatus> fetchAutopayStatus() async =>
      throw const PricingUnavailable();
}

/// Every string on screen.
List<String> texts(WidgetTester tester) => <String>[
  for (final Text t in tester.widgetList<Text>(find.byType(Text)))
    t.data ?? t.textSpan?.toPlainText() ?? '',
];
