import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/pricing/domain/autopay.dart';
import 'package:plexaverse/features/settings/domain/account_extras.dart';
import 'package:plexaverse/features/settings/domain/plan_billing.dart';

/// Plan & billing's pure rules — the web's billing/format.ts — and the
/// additive status and plan-facts fields they read.
void main() {
  test('the status reads the free month start, the mandate and a hold', () {
    final AutopayStatus s = AutopayStatus.fromJson(<String, dynamic>{
      'rail': 'token',
      'canStop': false,
      'trialStartsAt': '2026-11-16T04:30:00.000Z',
      'mandateSetUpAt': '2026-11-16T04:30:00.000Z',
      'mandateMaxPaise': 39900,
      'onHold': <String, dynamic>{
        'since': '2027-01-16T04:30:00.000Z',
        'debitAt': '2027-01-16T04:30:00.000Z',
        'amountPaise': 6000,
        'reason': 'mandate_ended',
      },
    });
    expect(s.trialStartsAt, DateTime.utc(2026, 11, 16, 4, 30));
    expect(s.mandateMaxPaise, 39900);
    expect(s.onHold?.reason, AutopayHoldReason.mandateEnded);
    expect(
      holdSummary(s.onHold!),
      "The 16 Jan debit of ₹60 was not taken. Your bank's reason: AutoPay was "
      'stopped or paused in your UPI app. Nothing was taken, so there is '
      'nothing to refund.',
    );
    // An older server: none of them.
    final AutopayStatus old = AutopayStatus.fromJson(<String, dynamic>{
      'rail': 'token',
      'onHold': 'yes',
    });
    expect(old.trialStartsAt, isNull);
    expect(old.onHold, isNull);
  });

  test('a hold the bank gave no reason for says only what we know', () {
    expect(
      holdSummary(AutopayHold(since: DateTime.utc(2027))),
      'Your last UPI AutoPay debit was not taken. Nothing was taken, so there '
      'is nothing to refund.',
    );
  });

  test('which hero is drawn', () {
    const AutopayStatus on = AutopayStatus(rail: 'token', canStop: true);
    const AutopayStatus off = AutopayStatus(rail: 'token');
    PlanFacts facts(bool? entitled, [String? reason]) =>
        PlanFacts(testAccount: false, entitled: entitled, reason: reason);
    expect(planKind(on, null), PlanKind.autopayOn);
    expect(planKind(off, null), PlanKind.autopayOff);
    expect(planKind(null, null), PlanKind.unknown);
    expect(planKind(null, facts(null)), PlanKind.unknown);
    expect(planKind(null, facts(false)), PlanKind.none);
    expect(planKind(null, facts(true, 'recent_purchase')), PlanKind.pass);
    expect(planKind(null, facts(true, 'granted')), PlanKind.given);
    expect(planKind(null, facts(true, 'subscription_active')), PlanKind.active);
  });

  test('the plan facts read the verdict and the pass start', () {
    final PlanFacts f = PlanFacts.fromJson(<String, dynamic>{
      'entitled': true,
      'reason': 'recent_purchase',
      'accessEndsAt': '2027-01-16T04:30:00.000Z',
      'pass': <String, dynamic>{
        'startsAt': '2026-12-17T04:30:00.000Z',
        'endsAt': '2027-01-16T04:30:00.000Z',
        'currency': 'INR',
      },
      'testAccount': false,
    });
    expect(f.entitled, isTrue);
    expect(f.reason, 'recent_purchase');
    expect(f.passStartsAt, DateTime.utc(2026, 12, 17, 4, 30));
  });

  test('an end at midnight IST belongs to the day before', () {
    // 00:00 IST on 9 Dec is 18:30 UTC on 8 Dec.
    expect(untilDay(DateTime.utc(2026, 12, 8, 18, 30)), '8 Dec');
    expect(untilDay(DateTime.utc(2026, 12, 9, 4, 30)), '9 Dec');
  });

  test('the bar clamps to its span and names its day', () {
    final DateTime a = DateTime.utc(2026, 11, 16);
    final DateTime b = DateTime.utc(2026, 12, 16);
    expect(progressBetween(a, b, now: DateTime.utc(2026, 12, 1)), (
      percent: 50,
      day: 15,
      days: 30,
    ));
    expect(progressBetween(a, b, now: DateTime.utc(2026, 10, 1))?.day, 1);
    expect(progressBetween(b, a), isNull);
  });

  test('what stopping keeps', () {
    final DateTime end = DateTime.utc(2026, 12, 16, 4, 30);
    expect(
      ifYouStopLine(AutopayStatus(inTrial: true, trialEndsAt: end)),
      'If you stop, you keep the free month to 16 Dec and no debit is taken.',
    );
    expect(
      ifYouStopLine(AutopayStatus(accessUntil: end)),
      'If you stop, you keep the plan to 16 Dec and nothing more is taken.',
    );
    expect(
      stoppedLine(AutopayStatus(accessUntil: end)),
      'You keep the plan to 16 Dec. Nothing more is taken.',
    );
  });
}
