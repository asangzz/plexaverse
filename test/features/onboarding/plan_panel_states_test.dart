import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/onboarding/presentation/widgets/plan_panel.dart';
import 'package:plexaverse/features/pricing/domain/plan_offer.dart';
import 'package:plexaverse/features/pricing/domain/pricing.dart';

/// The plan step's states (LandingOnbPlan, LandingOnbPayFailed,
/// LandingOnbPayInterrupted), one for one with the web's PlanStep.
void main() {
  const PlanPricing india = PlanPricing(personalPrice: 399, companyPrice: 1199);
  final PlanOffer autopay = PlanOffer.decide(
    pricing: india,
    config: PaymentConfig(
      tokenOffer: TokenOffer(
        kind: MandateKind.trial,
        registrationPaise: 100,
        registrationRefunded: true,
        monthlyPaise: 39900,
        maxAmountPaise: 39900,
        freeDays: 30,
        copyVersion: kAutopayCheckoutCopyVersion,
        firstChargeAt: DateTime.utc(2026, 12, 9, 4, 30),
      ),
    ),
    planType: 'personal',
  )!;
  final PlanOffer pass = PlanOffer.decide(
    pricing: india,
    config: const PaymentConfig(),
    planType: 'personal',
  )!;

  Future<void> show(
    WidgetTester tester, {
    PlanOffer? offer,
    bool failed = false,
    String? error,
    bool unfinished = false,
    bool confirming = false,
    VoidCallback? onCarryOn,
    VoidCallback? onRetry,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PlanPanel(
            offer: offer,
            failed: failed,
            busy: false,
            error: error,
            sheetUnfinished: unfinished,
            confirming: confirming,
            onCarryOn: onCarryOn,
            onStart: () {},
            onRetry: onRetry ?? () {},
          ),
        ),
      ),
    ),
  );

  test('the timeline is the plan\'s own sentences, word for word', () {
    final ({List<PaymentRow> rows, String after})? t = paymentTimeline(
      autopay,
      now: DateTime.utc(2026, 11, 9),
    );
    expect(t, isNotNull);
    expect(t!.rows.map((PaymentRow r) => r.when), <String>[
      'TODAY',
      'TILL 8 DEC',
      '9 DEC',
    ]);
    expect(
      t.rows[0].what,
      'To set up autopay your UPI app takes ₹1 now, and we refund it '
      'automatically.',
    );
    expect('${t.rows[0].what} ${t.rows[1].what}', registrationLine(autopay));
    expect(
      '${t.rows[2].what} ${t.after}',
      autopayTerms(autopay, now: DateTime.utc(2026, 11, 9)),
    );
    expect(paymentTimeline(pass), isNull);
  });

  testWidgets('the free month: Free, the timeline, the button', (
    WidgetTester tester,
  ) async {
    await show(tester, offer: autopay);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('for 30 days'), findsOneWidget);
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('Start my free month'), findsOneWidget);
    expect(find.text('Secured by Razorpay.'), findsOneWidget);
  });

  testWidgets('the offer loading draws the card, nothing priced', (
    WidgetTester tester,
  ) async {
    await show(tester);
    expect(find.text('Loading your plan…'), findsOneWidget);
    expect(find.byType(PrimaryButton), findsNothing);
  });

  testWidgets('an unreadable offer is a retry, never the pass', (
    WidgetTester tester,
  ) async {
    int retries = 0;
    await show(tester, failed: true, onRetry: () => retries++);
    expect(find.text('We couldn’t load your plan'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });

  testWidgets('a registration that set nothing up gets its own card', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      offer: autopay,
      error: AutopayRefusals.failed,
      unfinished: true,
    );
    expect(find.text('AutoPay wasn’t set up'), findsOneWidget);
    expect(find.text('Nothing was taken'), findsOneWidget);
    expect(find.text(AutopayRefusals.failed), findsOneWidget);
  });

  testWidgets('a closed sheet: nothing was taken, and the way out', (
    WidgetTester tester,
  ) async {
    await show(tester, offer: autopay, unfinished: true);
    expect(
      find.text('Your UPI app closed before you approved.'),
      findsOneWidget,
    );
    expect(find.text(PlanPanel.wayOut), findsOneWidget);
    await show(tester, offer: pass, unfinished: true);
    expect(
      find.text('The payment window closed before you paid.'),
      findsOneWidget,
    );
    expect(find.text(PlanPanel.wayOut), findsNothing);
  });

  testWidgets('the bank still confirming: carry on, never pay again', (
    WidgetTester tester,
  ) async {
    int carried = 0;
    await show(
      tester,
      offer: autopay,
      confirming: true,
      onCarryOn: () => carried++,
    );
    expect(find.text('Confirming with your bank'), findsOneWidget);
    expect(
      find.text('Free for 30 days, then ₹399 a month including GST'),
      findsOneWidget,
    );
    expect(find.text('Start my free month'), findsNothing);
    expect(
      find.text('Your free month starts when your bank confirms.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Carry on with setup'));
    expect(carried, 1);
  });
}
