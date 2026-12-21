import '../../../core/platform/file_picking.dart' show PickedFile;
import '../../pricing/domain/autopay.dart';
import '../domain/public_profile.dart';
import '../domain/public_profile_words.dart';

// The Profile page's pure rules — the web's components/profile/account/
// format.ts, line for line: how a URL, a count, a date and the plan are
// said. Kept apart from the widgets so the tests read them without a screen.
// Billing copy: no XP, level or game words.

/// `https://www.plexaverse.com/asha` → `plexaverse.com/asha`, as the board
/// prints it.
String displayUrl(String url) => url
    .replaceFirst(RegExp(r'^https?://', caseSensitive: false), '')
    .replaceFirst(RegExp(r'^www\.', caseSensitive: false), '')
    .replaceFirst(RegExp(r'/+$'), '');

/// `1,284` — every count on the page, grouped in threes (`en-US`).
String grouped(num n) {
  final int v = n.round();
  final String digits = v.abs().toString();
  final StringBuffer out = StringBuffer(v < 0 ? '-' : '');
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

const List<String> _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// `16 Dec`, on India time — the billing clock, and every date on this page.
String istDay(DateTime when) {
  final DateTime ist = when.toUtc().add(const Duration(hours: 5, minutes: 30));
  return '${ist.day} ${_months[ist.month - 1]}';
}

/// Rupees as `en-IN` writes them (`1,199`, `1,00,000`, `99.5`), from paise,
/// else [fallback].
String rupees(int? paise, num fallback) {
  final int total = paise ?? (fallback * 100).round();
  final int whole = total.abs() ~/ 100;
  final int cents = total.abs() % 100;
  final String fraction = cents == 0
      ? ''
      : cents % 10 == 0
      ? '.${cents ~/ 10}'
      : '.${cents.toString().padLeft(2, '0')}';
  final String digits = whole.toString();
  String body = digits;
  if (digits.length > 3) {
    String rest = digits.substring(0, digits.length - 3);
    final List<String> parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    body = '${parts.join(',')},${digits.substring(digits.length - 3)}';
  }
  return '${total < 0 ? '-' : ''}$body$fraction';
}

/// The Personal plan's monthly price in India (the web's `INR_PERSONAL`):
/// what a line says when the status carries no amount of its own.
const int kPlanRupees = 399;

// ── The hero ─────────────────────────────────────────────────────────────────

/// One of the hero's counts.
class HeroStat {
  const HeroStat({required this.value, required this.label});
  final String value;
  final String label;
}

/// The counts that exist, in the board's order, with the phone's labels. A
/// count never read is left out rather than drawn as 0.
List<HeroStat> heroStats({int? followers, int? connections, int? posts}) =>
    <HeroStat>[
      if (followers != null)
        HeroStat(value: grouped(followers), label: 'followers'),
      if (connections != null)
        HeroStat(value: grouped(connections), label: 'connections'),
      if (posts != null) HeroStat(value: grouped(posts), label: 'posts'),
    ];

/// "Your CV is a plain, single-column PDF…" — the board's sentence, from the
/// one copy of its words.
String cvLine() =>
    'Your CV is ${kCvDownloadLine[0].toLowerCase()}'
    '${kCvDownloadLine.substring(1)}';

/// "23 followers" / "1 follower".
String followersLine(int n) =>
    '${grouped(n)} ${n == 1 ? 'follower' : 'followers'}';

// ── The plan ─────────────────────────────────────────────────────────────────

/// What the server says about the plan the user HAS (`/auth/me`'s
/// `subscription.entitled` / `entitlementReason` / `accessEndsAt` — the
/// web's `PlanFacts`). Null when the server did not say.
class PlanFacts {
  const PlanFacts({
    required this.entitled,
    required this.reason,
    this.accessEndsAt,
  });

  final bool entitled;

  /// `subscription | subscription_trial | recent_purchase | granted |
  /// lapsed | none`.
  final String? reason;
  final DateTime? accessEndsAt;
}

/// Where a plan card's pill goes.
enum PlanAction { billing, plans }

/// What the plan card says — the web's `PlanCardView`.
class PlanCardView {
  const PlanCardView({
    required this.title,
    required this.line,
    required this.canStop,
    required this.action,
    required this.actionLabel,
  });

  final String title;
  final String line;

  /// Stop autopay is offered (the mandate can still debit).
  final bool canStop;
  final PlanAction action;
  final String actionLabel;
}

/// The card when neither the UPI AutoPay status nor the entitlement describes
/// the plan: it claims nothing and points where plans are.
const PlanCardView kPlanUnknownView = PlanCardView(
  title: 'Your plan',
  line: 'What each plan includes, and how to pay for it, is on the plans page.',
  canStop: false,
  action: PlanAction.plans,
  actionLabel: 'See plans',
);

/// What the plan card says. A UPI AutoPay row is described from its own
/// status; anything else from the entitlement — a 30-day pass, granted time,
/// a legacy subscription, or no plan. Never a new-customer offer to someone
/// who has a plan. With neither, [kPlanUnknownView].
///
/// The web's "Plan on hold" state reads `onHold`, which the app's status does
/// not carry yet: such an account reads as AutoPay off here.
PlanCardView planCardView(AutopayStatus? status, PlanFacts? facts) {
  if (status != null && status.isToken) {
    final String monthly = rupees(status.monthlyPaise, kPlanRupees);
    final DateTime? trialEnd = status.trialEndsAt;
    final DateTime? until = status.accessUntil;
    final String line;
    if (status.canStop) {
      line = status.inTrial && trialEnd != null
          ? 'Free month until ${istDay(trialEnd)}, then ₹$monthly a month by '
                'UPI AutoPay.'
          : '₹$monthly a month by UPI AutoPay.';
    } else if (status.inTrial && trialEnd != null) {
      line =
          'AutoPay is off. Your free month ends on ${istDay(trialEnd)}. '
          'Nothing more is taken.';
    } else if (until != null) {
      line =
          'AutoPay is off. You keep your plan until ${istDay(until)}. '
          'Nothing more is taken.';
    } else {
      line = 'AutoPay is off and your plan has ended. Nothing more is taken.';
    }
    return PlanCardView(
      title: 'Plexaverse Personal',
      line: line,
      canStop: status.canStop,
      action: PlanAction.billing,
      actionLabel: 'Manage billing',
    );
  }
  if (facts == null) return kPlanUnknownView;
  final String? until = facts.accessEndsAt == null
      ? null
      : istDay(facts.accessEndsAt!);
  if (facts.entitled) {
    final String line = switch (facts.reason) {
      'recent_purchase' =>
        'Your 30-day pass runs until ${until ?? 'the end of its 30 days'}. '
            'It does not renew on its own.',
      'granted' => 'Free plan time until ${until ?? 'its end'}.',
      _ => 'Your plan is active.',
    };
    return PlanCardView(
      title: facts.reason == 'recent_purchase' ? '30-day pass' : 'Your plan',
      line: line,
      canStop: false,
      action: PlanAction.plans,
      actionLabel: 'See plans',
    );
  }
  final bool lapsed = facts.reason == 'lapsed';
  return PlanCardView(
    title: lapsed ? 'Your plan has ended' : 'No plan yet',
    line: lapsed
        ? 'Pick a plan to pick up where you left off.'
        : 'A plan pays for the AI features: your posts, images and voice '
              'practice.',
    canStop: false,
    action: PlanAction.plans,
    actionLabel: 'See plans',
  );
}

/// Which card the phone draws: lavender while the plan runs (AutoPay that
/// can debit, a pass, given time); the dark card when AutoPay is off or
/// there is no plan.
bool planCompactLavender(AutopayStatus? status, PlanFacts? facts) {
  if (status != null && status.isToken) return status.canStop;
  if (facts != null) return facts.entitled;
  return false;
}

/// What Stop autopay's confirm promises — the server keeps exactly this.
/// "stop", never "cancel any time".
String stopConsequence(AutopayStatus status) {
  final String price = rupees(null, kPlanRupees);
  final DateTime? trialEnd = status.trialEndsAt;
  final DateTime? until = status.accessUntil;
  if (status.inTrial && trialEnd != null) {
    final bool runsPast = until != null && until.isAfter(trialEnd);
    return runsPast
        ? 'You keep your free month until ${istDay(trialEnd)} and your plan '
              'until ${istDay(until)}, and nothing is charged. After that, '
              'using the plan again means setting up AutoPay with a payment '
              'of ₹$price.'
        : 'You keep your free month until ${istDay(trialEnd)}, and nothing '
              'is charged. After it ends, using the plan again means setting '
              'up AutoPay with a payment of ₹$price.';
  }
  return until != null
      ? 'You keep the plan until ${istDay(until)}. Nothing more is taken.'
      : 'Nothing more is taken.';
}

/// One row of Stop autopay's timeline.
class StopStep {
  const StopStep(this.when, this.what);
  final String when;
  final String what;
}

/// Stop autopay's sheet: what happens, in order. A row whose date the status
/// does not carry is left out.
List<StopStep> stopTimeline(AutopayStatus status) {
  final String price = rupees(status.monthlyPaise, kPlanRupees);
  final DateTime? trialEnd = status.inTrial ? status.trialEndsAt : null;
  final DateTime? until = status.accessUntil;
  final bool runsPast =
      trialEnd != null && until != null && until.isAfter(trialEnd);
  return <StopStep>[
    const StopStep(
      'Today',
      'AutoPay stops. Your UPI app may take a few minutes to show it.',
    ),
    if (trialEnd != null) ...<StopStep>[
      StopStep(
        'To ${istDay(trialEnd)}',
        'You keep the rest of your first month.',
      ),
      if (runsPast)
        StopStep('To ${istDay(until)}', 'You keep your plan to here.'),
    ] else if (until != null)
      StopStep(
        'To ${istDay(until)}',
        'You keep your plan to the end of the month you paid for.',
      ),
    if (status.nextChargeAt != null)
      StopStep(
        istDay(status.nextChargeAt!),
        trialEnd != null ? 'No debit is taken.' : 'Nothing more is taken.',
      )
    else
      const StopStep('After', 'Nothing more is taken.'),
    StopStep(
      'Later',
      'To use the plan again, you set up AutoPay with ₹$price including GST.',
    ),
  ];
}

// ── The LinkedIn PDF ─────────────────────────────────────────────────────────

/// What `/ai/parse-cv` reads at most: 5 MB.
const int kPdfMaxBytes = 5 * 1024 * 1024;

/// Why a PDF was not read, as the board's alert says it.
class PdfProblem {
  const PdfProblem(this.title, this.detail);
  final String title;
  final String detail;
}

/// "7.2 MB" — one decimal under ten, whole above.
String megabytes(int bytes) {
  final double mb = bytes / (1024 * 1024);
  return mb < 10
      ? '${mb.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '')} MB'
      : '${mb.round()} MB';
}

/// Refused before anything is sent: not a PDF, or larger than the reader
/// takes. Null when it can go.
PdfProblem? pdfFileProblem(PickedFile file) {
  if (file.extension != 'pdf') {
    return const PdfProblem(
      'That file isn’t a PDF',
      'Choose the PDF LinkedIn made, or type your role instead.',
    );
  }
  if (file.bytes.length > kPdfMaxBytes) {
    return PdfProblem(
      'That file is too large',
      'It is ${megabytes(file.bytes.length)}, and we can read up to 5 MB. '
          'LinkedIn’s own PDF is usually far smaller: save it again from '
          'LinkedIn, or type your role instead.',
    );
  }
  return null;
}

/// What a failed read says: too many tries, nothing usable in it, or no text
/// at all.
PdfProblem pdfReadProblem(Object? error) => switch (error) {
  ProfileTooManyTries() => const PdfProblem(
    'Too many tries just now',
    'Wait a minute, then choose the PDF again — or type your role instead.',
  ),
  ProfilePdfEmpty(:final String message) => PdfProblem(
    'Nothing to fill in from that PDF',
    '$message Choose LinkedIn’s own PDF, or type your role instead.',
  ),
  _ => const PdfProblem(
    'We couldn’t read the text in that PDF',
    'It may be a scan or a photo of a page. Choose LinkedIn’s own PDF, or '
        'type your role instead.',
  ),
};

// ── Edit my page ─────────────────────────────────────────────────────────────

/// "SQL, Power BI ,, sql" → ["SQL", "Power BI"]: trimmed, empties dropped,
/// duplicates (any case) once, at most 50.
List<String> parseSkills(String text) {
  final Set<String> seen = <String>{};
  final List<String> out = <String>[];
  for (final String raw in text.split(',')) {
    final String s = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (s.isEmpty || s.length > 60) continue;
    if (!seen.add(s.toLowerCase())) continue;
    out.add(s);
  }
  return out.take(50).toList();
}
