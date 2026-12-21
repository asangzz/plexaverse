/// Plan & billing's pure rules — the web's
/// `components/settings/billing/format.ts` (the "Landing style" billing
/// boards LandingBilling / LandingBillingStatus / LandingBillingAutopayOff):
/// which hero is drawn, the free-month bar, the plan's last day, what Stop
/// autopay does, and the plan on hold.
///
/// BILLING COPY. No XP, level or game words where a price is shown, and
/// never "cancel any time": the control is Stop autopay.
library;

import '../../pricing/domain/autopay.dart';
import '../../pricing/domain/autopay_copy.dart' show inr, istDay;
import 'account_extras.dart';

/// Which hero Plan & billing draws. `autopayOn` / `autopayOff` read the UPI
/// AutoPay row; the rest the plan facts (a pass, given time, a plan on the
/// retired rail, none). `unknown`: neither could be read — claim nothing.
enum PlanKind { autopayOn, autopayOff, pass, given, active, none, unknown }

/// The web's `planKind`.
PlanKind planKind(AutopayStatus? status, PlanFacts? facts) {
  if (status?.isToken ?? false) {
    return status!.canStop ? PlanKind.autopayOn : PlanKind.autopayOff;
  }
  final bool? entitled = facts?.entitled;
  if (facts == null || entitled == null) return PlanKind.unknown;
  if (!entitled) return PlanKind.none;
  if (facts.reason == 'recent_purchase') return PlanKind.pass;
  if (facts.reason == 'granted') return PlanKind.given;
  return PlanKind.active;
}

/// A bar between two instants: the share elapsed (0–100) and the day count
/// for its name ("Free month, day 17 of 30"). Null for a broken span.
({int percent, int day, int days})? progressBetween(
  DateTime from,
  DateTime to, {
  DateTime? now,
}) {
  final int a = from.millisecondsSinceEpoch;
  final int b = to.millisecondsSinceEpoch;
  if (b <= a) return null;
  const int dayMs = 86400000;
  final int at = (now ?? DateTime.now()).millisecondsSinceEpoch;
  final int t = at.clamp(a, b);
  final int days = ((b - a) / dayMs).round().clamp(1, 1 << 30);
  final int day = ((t - a) / dayMs).ceil().clamp(1, days);
  return (percent: (((t - a) / (b - a)) * 100).round(), day: day, days: days);
}

/// The last day a plan runs, for "Free until 8 Dec": an end at exactly
/// midnight IST belongs to the day before.
String untilDay(DateTime end) {
  final DateTime ist = end.toUtc().add(const Duration(hours: 5, minutes: 30));
  final bool midnight =
      ist.hour == 0 &&
      ist.minute == 0 &&
      ist.second == 0 &&
      ist.millisecond == 0;
  return istDay(midnight ? end.subtract(const Duration(milliseconds: 1)) : end);
}

/// Under Stop autopay: "If you stop, you keep the free month to 8 Dec and no
/// debit is taken."
String ifYouStopLine(AutopayStatus s) {
  final DateTime? trialEnds = s.trialEndsAt;
  if (s.inTrial && trialEnds != null) {
    return 'If you stop, you keep the free month to ${untilDay(trialEnds)} '
        'and no debit is taken.';
  }
  final DateTime? access = s.accessUntil;
  if (access != null) {
    return 'If you stop, you keep the plan to ${untilDay(access)} and '
        'nothing more is taken.';
  }
  return 'If you stop, nothing more is taken.';
}

/// The headline's line once AutoPay has just been stopped here.
String stoppedLine(AutopayStatus s) {
  final DateTime? trialEnds = s.trialEndsAt;
  if (s.inTrial && trialEnds != null) {
    return 'You keep the free month to ${untilDay(trialEnds)}. No debit is '
        'taken.';
  }
  final DateTime? access = s.accessUntil;
  if (access != null) {
    return 'You keep the plan to ${untilDay(access)}. Nothing more is taken.';
  }
  return 'Nothing more is taken.';
}

/// "The 9 Jan debit of ₹60 was not taken. Your bank's reason: not enough
/// money in the account. Nothing was taken, so there is nothing to refund."
///
/// The board's "We tried 3 times" is not said: Razorpay's retry count is
/// not recorded anywhere we hold (the web's `holdSummary`).
String holdSummary(AutopayHold hold) {
  final int? paise = hold.amountPaise;
  final String amount = paise == null ? '' : ' of ₹${inr(paise / 100)}';
  final DateTime? at = hold.debitAt;
  final String debit = at != null
      ? 'The ${istDay(at)} debit$amount'
      : 'Your last UPI AutoPay debit$amount';
  final String reason = switch (hold.reason) {
    AutopayHoldReason.insufficientFunds =>
      " Your bank's reason: not enough money in the account.",
    AutopayHoldReason.mandateEnded =>
      " Your bank's reason: AutoPay was stopped or paused in your UPI app.",
    AutopayHoldReason.declined => ' Your bank declined it.',
    null => '',
  };
  return '$debit was not taken.$reason Nothing was taken, so there is '
      'nothing to refund.';
}

/// Under the way back on a held plan, for a paid registration.
String holdRestartLine(num registrationRupees) =>
    '₹${inr(registrationRupees)} including GST, taken now by your UPI app. '
    'Your plan restarts once it goes through.';
