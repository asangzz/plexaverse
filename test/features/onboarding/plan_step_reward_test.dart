import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/router/auth_gate.dart';
import 'package:plexaverse/core/storage/session_store.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/auth/application/app_lock_controller.dart';
import 'package:plexaverse/features/auth/application/auth_controller.dart';
import 'package:plexaverse/features/auth/data/auth_repository_providers.dart';
import 'package:plexaverse/features/auth/domain/auth_repository.dart';
import 'package:plexaverse/features/pricing/application/pricing_controller.dart'
    show autopayStatusProvider;
import 'package:plexaverse/features/contest/application/contest_controllers.dart';
import 'package:plexaverse/features/contest/domain/contest_consistency.dart';
import 'package:plexaverse/features/auth/application/sign_out_controller.dart';
import 'package:plexaverse/features/pricing/application/consistency_reward_controller.dart';
import 'package:plexaverse/features/onboarding/presentation/widgets/plan_panel.dart';
import 'package:plexaverse/features/pricing/data/pricing_repositories.dart';
import 'package:plexaverse/features/pricing/domain/consistency_reward.dart';
import 'package:plexaverse/features/pricing/domain/pricing_repository.dart';
import 'package:plexaverse/features/pricing/presentation/pages/reward_rules_page.dart';
import 'package:plexaverse/features/pricing/presentation/widgets/consistency_reward_opt_in.dart';

/// The consistency reward on the plan step at sign-up (owner, 26 Nov 2026) —
/// the web's `ConsistencyRewardOptIn`: asked on the UPI AutoPay offer only,
/// while the offer's `consistencyReward` says it applies; the server's words;
/// un-ticked unless the server says yes; every tick saved at once; and a
/// choice, never a condition — the button never reads it or waits on it.

const String _note =
    'Optional — setting up AutoPay does not need it. You can change it later '
    'in Settings → Billing.';

Map<String, dynamic> _words({
  String headline = 'Consistency reward.',
  String why = 'We look only at your own record.',
}) => <String, dynamic>{
  'headline': headline,
  'label': 'Use my consistency to set my monthly price',
  'consentText': 'Use my consistency to set my monthly price: …',
  'why': why,
  'conditions': <String>[
    'At least 20 days of your consistency counted in the month.',
    '3 claims found not genuine in a month cancel that month’s reward.',
  ],
  'appliesFromNextLine':
      'Switching it on now applies from the debit after this one.',
  'planStepNote': _note,
};

ConsistencyRewardConsent _consent({
  bool consented = false,
  bool stale = false,
  String version = '2026-11-25',
  String headline = 'Consistency reward.',
  String why = 'We look only at your own record.',
}) => ConsistencyRewardConsent.fromJson(<String, dynamic>{
  'consented': consented,
  'staleConsent': stale,
  'wordsVersion': version,
  'words': _words(headline: headline, why: why),
});

/// The server's GET and PUT, as a fake.
class _Server extends FakePricingRepository {
  ConsistencyRewardConsent consent = _consent();
  bool unreadable = false;
  int reads = 0;

  /// The next yes is refused with 409: the words moved to this version.
  String? wordsMovedTo;

  /// The next save fails with this sentence.
  String? failNext;

  /// With [failNext]: the connection is gone, so the re-read fails too.
  bool offlineAfterFail = false;

  /// With [failNext]: the write lands and only the reply is lost.
  bool recordBeforeFail = false;

  /// The server answers a save with this instead of what was asked.
  bool? answerWith;

  int statusReads = 0;

  @override
  Future<AutopayStatus> fetchAutopayStatus() async {
    statusReads++;
    return const AutopayStatus();
  }

  /// Holds the next save open until completed.
  Completer<void>? hold;
  final List<Map<String, Object?>> puts = <Map<String, Object?>>[];

  @override
  Future<ConsistencyRewardConsent> fetchConsistencyReward() async {
    reads++;
    if (unreadable) throw const PricingUnavailable();
    return consent;
  }

  @override
  Future<ConsistencyRewardConsent> setConsistencyReward({
    required bool consented,
    String? wordsVersion,
  }) async {
    puts.add(<String, Object?>{
      'consented': consented,
      'wordsVersion': wordsVersion,
    });
    final Completer<void>? h = hold;
    if (h != null) await h.future;
    final String? moved = wordsMovedTo;
    if (consented && moved != null) {
      wordsMovedTo = null;
      if (offlineAfterFail) unreadable = true;
      consent = _consent(
        version: moved,
        headline: 'New words.',
        why: 'New words.',
      );
      throw const ConsistencyRewardUpdateRequired(
        'The words have changed — read them again below, then switch it on.',
      );
    }
    final String? fail = failNext;
    if (fail != null) {
      failNext = null;
      if (offlineAfterFail) unreadable = true;
      if (recordBeforeFail) {
        consent = _consent(consented: consented, version: consent.wordsVersion);
      }
      throw ConsistencyRewardFailure(fail);
    }
    consent = _consent(
      consented: answerWith ?? consented,
      version: consent.wordsVersion,
    );
    return consent;
  }
}

/// A keychain with nothing in it, for the sign-out.
class _Session implements SessionStore {
  @override
  Future<void> clear() async {}

  @override
  Future<void> writeTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used here');
}

/// Any sign-in succeeds; sign-out is local.
class _Auth implements AuthRepository {
  @override
  Future<SignInResult> signIn({
    required String email,
    required String password,
  }) async => const SignInSuccess(
    tokens: AuthTokens(accessToken: 'a', refreshToken: 'r'),
    user: AuthUser(id: 'u2', name: 'B', email: 'b@example.test'),
  );

  @override
  Future<void> signOut() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used here');
}

class _Unlocked extends AppLock {
  @override
  Future<bool> build() async => false;
}

const PlanPricing _india = PlanPricing(personalPrice: 399, companyPrice: 1199);

TokenOffer _token({TokenOfferReward? reward}) => TokenOffer(
  kind: MandateKind.trial,
  registrationPaise: 100,
  registrationRefunded: true,
  monthlyPaise: 39900,
  maxAmountPaise: 39900,
  freeDays: 30,
  copyVersion: 'v1',
  firstChargeAt: DateTime.utc(2026, 12, 26, 4, 30),
  consistencyReward: reward,
);

const TokenOfferReward _reward = TokenOfferReward(
  consented: false,
  minDays: 20,
  thresholdPct: 75,
);

PlanOffer _autopay({TokenOfferReward? reward = _reward}) => PlanOffer.decide(
  pricing: _india,
  config: PaymentConfig(tokenOffer: _token(reward: reward)),
  planType: 'personal',
)!;

Map<String, dynamic> _wireOffer({Object? reward, bool withReward = true}) =>
    <String, dynamic>{
      'kind': 'trial',
      'registrationPaise': 100,
      'registrationRefunded': true,
      'monthlyPaise': 39900,
      'maxAmountPaise': 39900,
      'freeDays': 30,
      'copyVersion': 'v1',
      'firstChargeAt': '2026-12-26T04:30:00.000Z',
      'mandateExpiresAt': '2029-11-26T04:30:00.000Z',
      'keptTrialEndsAt': null,
      'summary': 'A free month.',
      if (withReward) 'consistencyReward': reward,
    };

/// The box, as a screen reader finds it: ticked or not.
bool _ticked(WidgetTester tester) {
  final SemanticsNode box = tester.getSemantics(
    find.byKey(const Key('plan-step-reward-box')),
  );
  if (isSemantics(
    hasCheckedState: true,
    isChecked: true,
  ).matches(box, <Object?, Object?>{})) {
    return true;
  }
  expect(box, isSemantics(hasCheckedState: true, isChecked: false));
  return false;
}

void main() {
  group('the offer', () {
    test('consistencyReward is read when it is there', () {
      final TokenOffer t = TokenOffer.parse(
        _wireOffer(
          reward: <String, dynamic>{
            'consented': true,
            'staleConsent': false,
            'minDays': 20,
            'thresholdPct': 75,
          },
        ),
      )!;
      expect(t.consistencyReward?.consented, isTrue);
      expect(t.consistencyReward?.minDays, 20);
      expect(t.consistencyReward?.thresholdPct, 75);
    });

    test('absent, null or malformed asks nothing — and never breaks the '
        'offer', () {
      for (final Map<String, dynamic> wire in <Map<String, dynamic>>[
        _wireOffer(withReward: false),
        _wireOffer(),
        _wireOffer(reward: 'yes'),
        _wireOffer(reward: <String, dynamic>{'consented': 'yes'}),
        _wireOffer(reward: <String, dynamic>{'minDays': 20}),
      ]) {
        final PaymentConfig config = PaymentConfig.fromJson(<String, dynamic>{
          'indiaTokenAutopay': true,
          'tokenOffer': wire,
        });
        expect(config.tokenOfferUnavailable, isFalse, reason: '$wire');
        expect(config.tokenOffer, isNotNull, reason: '$wire');
        expect(config.tokenOffer!.consistencyReward, isNull, reason: '$wire');
      }
    });

    test('stale is read; odd figures fall back to 0', () {
      final TokenOfferReward r = TokenOfferReward.tryParse(<String, dynamic>{
        'consented': false,
        'staleConsent': true,
        'minDays': 'twenty',
        'thresholdPct': double.nan,
      })!;
      expect(r.staleConsent, isTrue);
      expect(r.minDays, 0);
      expect(r.thresholdPct, 0);
    });

    test('it rides on the UPI AutoPay offer only, never the pass', () {
      expect(_autopay().consistencyReward, isNotNull);
      // Company gets the pass, even with a reward on the token offer.
      final PlanOffer company = PlanOffer.decide(
        pricing: _india,
        config: PaymentConfig(tokenOffer: _token(reward: _reward)),
        planType: 'company',
      )!;
      expect(company.recurring, isFalse);
      expect(company.consistencyReward, isNull);
      // A device that cannot register UPI AutoPay sells the pass.
      final PlanOffer noUpi = PlanOffer.decide(
        pricing: _india,
        config: PaymentConfig(tokenOffer: _token(reward: _reward)),
        planType: 'personal',
        upiAutopayOnDevice: false,
      )!;
      expect(noUpi.consistencyReward, isNull);
    });

    test('the words carry the plan-step note; an older server sends none', () {
      expect(_consent().words.planStepNote, _note);
      final Map<String, dynamic> older = _words()..remove('planStepNote');
      expect(ConsistencyRewardWords.tryParse(older)!.planStepNote, isEmpty);
    });
  });

  group('the box', () {
    late _Server server;
    late int starts;

    setUp(() {
      server = _Server();
      starts = 0;
    });

    /// The plan step, in the app's own container setup (no automatic
    /// retries, as in bootstrap.dart). [shown] false takes the step away and
    /// true brings it back, in the same container.
    Future<void> pump(
      WidgetTester tester,
      PlanOffer offer, {
      ValueNotifier<bool>? shown,
    }) async {
      final ValueNotifier<bool> visible = shown ?? ValueNotifier<bool>(true);
      await tester.pumpWidget(
        ProviderScope(
          retry: (int _, Object _) => null,
          overrides: [pricingRepositoryProvider.overrideWithValue(server)],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ValueListenableBuilder<bool>(
                  valueListenable: visible,
                  builder: (BuildContext context, bool on, Widget? _) => on
                      ? PlanPanel(
                          offer: offer,
                          failed: false,
                          busy: false,
                          error: null,
                          onStart: () => starts++,
                          onRetry: () {},
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      );
      for (int i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    Finder button() => find.byType(PrimaryButton);

    Future<void> openRules(WidgetTester tester) async {
      await tester.ensureVisible(
        find.byKey(const Key('plan-step-reward-rules')),
      );
      await tester.tap(find.byKey(const Key('plan-step-reward-rules')));
      await tester.pumpAndSettle();
    }

    Future<void> tapBox(WidgetTester tester) async {
      await tester.ensureVisible(find.byKey(const Key('plan-step-reward-box')));
      await tester.tap(find.byKey(const Key('plan-step-reward-box')));
      for (int i = 0; i < 6; i++) {
        await tester.pump();
      }
    }

    testWidgets('hidden when the offer carries no consistencyReward', (
      WidgetTester tester,
    ) async {
      await pump(tester, _autopay(reward: null));
      expect(find.byType(ConsistencyRewardOptIn), findsNothing);
      expect(server.reads, 0);
    });

    testWidgets('hidden on the pass', (WidgetTester tester) async {
      final PlanOffer pass = PlanOffer.decide(
        pricing: _india,
        config: PaymentConfig(tokenOffer: _token(reward: _reward)),
        planType: 'company',
      )!;
      await pump(tester, pass);
      expect(find.byType(ConsistencyRewardOptIn), findsNothing);
      expect(server.reads, 0);
    });

    testWidgets('shows the server\'s words, un-ticked, under what the plan '
        'includes and above the button', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester, _autopay());
      expect(find.byKey(const Key('plan-step-reward')), findsOneWidget);
      expect(find.text(kPlanRewardTitle), findsOneWidget);
      expect(find.text(rewardBoundsLine(399)), findsOneWidget);
      expect(
        find.text('Use my consistency to set my monthly price'),
        findsOneWidget,
      );
      expect(find.text(_note), findsOneWidget);
      // The rule in full is one tap away, in the server's own words.
      expect(find.text('We look only at your own record.'), findsNothing);
      expect(_ticked(tester), isFalse);
      expect(find.text(kPlanStepStaleConsentLine), findsNothing);

      final double box = tester
          .getTopLeft(find.byKey(const Key('plan-step-reward')))
          .dy;
      expect(
        tester.getTopLeft(find.text(PlanPanel.included.last)).dy,
        lessThan(box),
      );
      expect(tester.getTopLeft(button()).dy, greaterThan(box));
      semantics.dispose();
    });

    testWidgets('How it works and the rules opens the rule in the server\'s '
        'words, and Got it comes back to the step', (
      WidgetTester tester,
    ) async {
      await pump(tester, _autopay());
      await openRules(tester);
      expect(find.byType(RewardRulesPage), findsOneWidget);
      expect(find.text('How the consistency reward works'), findsOneWidget);
      expect(find.text('We look only at your own record.'), findsOneWidget);
      expect(find.textContaining('At least 20 days'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.byType(RewardRulesPage), findsNothing);
      expect(find.byKey(const Key('plan-step-reward-box')), findsOneWidget);
      expect(starts, 0);
    });

    testWidgets('ticked when the server already has a yes', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      server.consent = _consent(consented: true);
      await pump(tester, _autopay());
      expect(_ticked(tester), isTrue);
      semantics.dispose();
    });

    testWidgets('an earlier yes under changed words: un-ticked, and says why', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      server.consent = _consent(stale: true);
      await pump(
        tester,
        _autopay(
          reward: const TokenOfferReward(consented: false, staleConsent: true),
        ),
      );
      expect(_ticked(tester), isFalse);
      expect(find.text(kPlanStepStaleConsentLine), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a tick saves a yes with the words\' version, an untick a '
        'no — and the box shows the server\'s answer', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester, _autopay());

      await tapBox(tester);
      expect(server.puts.last, <String, Object?>{
        'consented': true,
        'wordsVersion': '2026-11-25',
      });
      expect(_ticked(tester), isTrue);

      await tapBox(tester);
      expect(server.puts.last, <String, Object?>{
        'consented': false,
        'wordsVersion': null,
      });
      expect(_ticked(tester), isFalse);
      expect(server.puts, hasLength(2));
      expect(starts, 0);
      semantics.dispose();
    });

    testWidgets('the box shows the server\'s answer, not the request', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester, _autopay());
      // A 200 to a yes that did not record a current yes.
      server.answerWith = false;
      await tapBox(tester);
      expect(server.puts.last['consented'], isTrue);
      expect(_ticked(tester), isFalse);
      semantics.dispose();
    });

    testWidgets('the button works without ticking, and never waits on a save', (
      WidgetTester tester,
    ) async {
      await pump(tester, _autopay());
      await tester.ensureVisible(button());
      await tester.tap(button());
      await tester.pump();
      expect(starts, 1);
      expect(server.puts, isEmpty);

      // A save still in flight: the button is not held up.
      server.hold = Completer<void>();
      await tapBox(tester);
      expect(server.puts, hasLength(1));
      expect(tester.widget<PrimaryButton>(button()).onPressed, isNotNull);
      await tester.ensureVisible(button());
      await tester.tap(button());
      await tester.pump();
      expect(starts, 2);
      server.hold!.complete();
      server.hold = null;
      for (int i = 0; i < 6; i++) {
        await tester.pump();
      }
    });

    testWidgets('a 409 shows why and reads the words again', (
      WidgetTester tester,
    ) async {
      await pump(tester, _autopay());
      server.wordsMovedTo = '2026-12-01';
      await tapBox(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text(
          'The words have changed — read them again below, then switch it on.',
        ),
        findsOneWidget,
      );
      expect(server.reads, 2);
      await openRules(tester);
      expect(find.text('New words.'), findsOneWidget);
    });

    testWidgets('a failed save shows its sentence under the box, and nothing '
        'else changes', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester, _autopay());
      server.failNext = 'We could not save that just now. Try again.';
      await tapBox(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.descendant(
          of: find.byKey(const Key('plan-step-reward')),
          matching: find.text('We could not save that just now. Try again.'),
        ),
        findsOneWidget,
      );
      expect(_ticked(tester), isFalse);
      expect(tester.widget<PrimaryButton>(button()).onPressed, isNotNull);
      semantics.dispose();
    });

    testWidgets('offline — the save and the read-back both fail: the box '
        'stays as it was, with the sentence, and the step goes on', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester, _autopay());
      server
        ..failNext = 'No internet connection.'
        ..offlineAfterFail = true;
      await tapBox(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(server.reads, 2);
      expect(find.byKey(const Key('plan-step-reward-box')), findsOneWidget);
      expect(_ticked(tester), isFalse);
      expect(find.text('No internet connection.'), findsOneWidget);
      semantics.dispose();
      await tester.ensureVisible(button());
      await tester.tap(button());
      await tester.pump();
      expect(starts, 1);
    });

    testWidgets('a reply lost after the write landed: the box shows the yes, '
        'and no "try again" that would undo it', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester, _autopay());
      server
        ..failNext = kRewardSaveFailed
        ..recordBeforeFail = true;
      await tapBox(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(server.reads, 2);
      expect(_ticked(tester), isTrue);
      expect(find.text(kRewardSaveFailed), findsNothing);
      semantics.dispose();
    });

    testWidgets('a box drawn afresh forgets an older refusal', (
      WidgetTester tester,
    ) async {
      final ValueNotifier<bool> shown = ValueNotifier<bool>(true);
      await pump(tester, _autopay(), shown: shown);
      server.failNext = kRewardSaveFailed;
      await tapBox(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(kRewardSaveFailed), findsOneWidget);

      // The step goes away and comes back (a later visit, or the next
      // account in the same app session): no error nobody tapped for.
      shown.value = false;
      await tester.pump();
      shown.value = true;
      await tester.pump();
      // Not even for the one frame before the post-frame dismiss() lands.
      expect(find.text(kRewardSaveFailed), findsNothing);
      for (int i = 0; i < 6; i++) {
        await tester.pump();
      }
      expect(find.byKey(const Key('plan-step-reward-box')), findsOneWidget);
      expect(find.text(kRewardSaveFailed), findsNothing);
    });

    testWidgets('…even while the words stay loaded elsewhere', (
      WidgetTester tester,
    ) async {
      final ValueNotifier<bool> shown = ValueNotifier<bool>(true);
      await pump(tester, _autopay(), shown: shown);
      // Another screen holds the words, so they are not read again.
      final ProviderSubscription<Object?> held = ProviderScope.containerOf(
        tester.element(find.byType(PlanPanel)),
      ).listen(consistencyRewardConsentControllerProvider, (_, _) {});
      addTearDown(held.close);
      server.failNext = kRewardSaveFailed;
      await tapBox(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(kRewardSaveFailed), findsOneWidget);

      shown.value = false;
      await tester.pump();
      shown.value = true;
      await tester.pump();
      expect(find.byKey(const Key('plan-step-reward-box')), findsOneWidget);
      expect(find.text(kRewardSaveFailed), findsNothing);
      for (int i = 0; i < 6; i++) {
        await tester.pump();
      }
      expect(find.text(kRewardSaveFailed), findsNothing);
    });

    testWidgets('a 409 whose re-read of the words fails: the sentence on its '
        'own, no box beside words that may be refused', (
      WidgetTester tester,
    ) async {
      await pump(tester, _autopay());
      server
        ..wordsMovedTo = '2026-12-01'
        ..offlineAfterFail = true;
      await tapBox(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('plan-step-reward-box')), findsNothing);
      expect(
        find.text(
          'The words have changed — read them again below, then switch it on.',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(button());
      await tester.tap(button());
      await tester.pump();
      expect(starts, 1);
    });

    testWidgets('words that cannot be read: no box, and the step goes on', (
      WidgetTester tester,
    ) async {
      server.unreadable = true;
      await pump(tester, _autopay());
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('plan-step-reward')), findsNothing);
      await tester.ensureVisible(button());
      await tester.tap(button());
      await tester.pump();
      expect(starts, 1);
    });

    testWidgets('an older server\'s words: the note is still said', (
      WidgetTester tester,
    ) async {
      server.consent = ConsistencyRewardConsent.fromJson(<String, dynamic>{
        'consented': false,
        'staleConsent': false,
        'wordsVersion': '2026-11-25',
        'words': _words()..remove('planStepNote'),
      });
      await pump(tester, _autopay());
      expect(find.text(kRewardPlanStepNote), findsOneWidget);
    });
  });

  group('the save, across the app', () {
    late _Server server;
    late ProviderContainer c;
    late int meterReads;

    setUp(() async {
      server = _Server();
      meterReads = 0;
      c = ProviderContainer(
        retry: (int _, Object _) => null,
        overrides: [
          envProvider.overrideWithValue(Env.mock),
          pricingRepositoryProvider.overrideWithValue(server),
          authRepositoryProvider.overrideWithValue(_Auth()),
          sessionStoreProvider.overrideWithValue(_Session()),
          authGateProvider.overrideWith(
            (Ref ref) async => const AuthGate(signedIn: false),
          ),
          appLockProvider.overrideWith(_Unlocked.new),
          contestConsistencyProvider.overrideWith((Ref ref) async {
            meterReads++;
            return const ConsistencyView();
          }),
        ],
      );
      addTearDown(c.dispose);
      c
        ..listen(consistencyRewardConsentControllerProvider, (_, _) {})
        ..listen(consistencyRewardSaveControllerProvider, (_, _) {})
        ..listen(contestConsistencyProvider, (_, _) {})
        ..listen(autopayStatusProvider, (_, _) {});
      await c.read(consistencyRewardConsentControllerProvider.future);
      await c.read(contestConsistencyProvider.future);
      await c.read(autopayStatusProvider.future);
    });

    Future<void> tap(bool on) => c
        .read(consistencyRewardSaveControllerProvider.notifier)
        .set(on, surface: RewardSurface.planStep);

    RewardSave save() => c.read(consistencyRewardSaveControllerProvider);

    test('signing out forgets the last account\'s refusal', () async {
      server.failNext = kRewardSaveFailed;
      await tap(true);
      expect(save().error, isNotNull);

      await c.read(signOutControllerProvider.notifier).signOut();
      expect(save().error, isNull);
    });

    test('so does signing in, however the last session ended (a forced '
        'sign-out never passes through Log out)', () async {
      server.failNext = kRewardSaveFailed;
      await tap(true);
      expect(save().error, isNotNull);

      final ProviderSubscription<Object?> keep = c.listen(
        authControllerProvider,
        (_, _) {},
      );
      addTearDown(keep.close);
      await c
          .read(authControllerProvider.notifier)
          .signIn(email: 'demo@plexaverse.com', password: 'password123');
      expect(save().error, isNull);
    });

    test('a save that never arrived re-reads only the switch — not the '
        'meter or the billing status, which offline would blank', () async {
      server
        ..failNext = 'No internet connection.'
        ..offlineAfterFail = true;
      await tap(true);
      await pumpEventQueue();
      expect(save().error, 'No internet connection.');
      // The words were not re-read into an error that would hide the box.
      expect(
        c.read(consistencyRewardConsentControllerProvider).hasError,
        isFalse,
      );
      expect(meterReads, 1);
      expect(server.statusReads, 1);
      // The switch is still drawn, as the server last had it.
      expect(
        c.read(consistencyRewardConsentControllerProvider).value?.consented,
        isFalse,
      );
    });

    test('a reply lost after the write landed: settled at once, and the '
        'sentence never comes back later', () async {
      server
        ..failNext = kRewardSaveFailed
        ..recordBeforeFail = true;
      await tap(true);
      await pumpEventQueue();
      expect(save().error, isNull);
      expect(
        c.read(consistencyRewardConsentControllerProvider).value?.consented,
        isTrue,
      );
      // Everything a landed write moves is read again.
      expect(meterReads, 2);
      expect(server.statusReads, 2);

      // Withdrawn somewhere else later (Your data & consent, the web): the
      // switch goes off with no word about a save that worked.
      server.consent = _consent();
      c.invalidate(consistencyRewardConsentControllerProvider);
      await c.read(consistencyRewardConsentControllerProvider.future);
      expect(save().errorFor(RewardSurface.planStep, consented: false), isNull);
    });
  });

  test('the box\'s own lines carry no game words', () {
    final RegExp game = RegExp(
      r'\b(xp|levels?|streaks?|points?|scores?|games?|play|plays|win|wins|prizes?)\b',
      caseSensitive: false,
    );
    for (final String line in <String>[
      kRewardPlanStepNote,
      kPlanStepStaleConsentLine,
      kRewardSaveFailed,
    ]) {
      expect(game.hasMatch(line), isFalse, reason: line);
    }
  });

  test('the fallback note is the web\'s REWARD_PLAN_STEP_NOTE', () {
    final File web = File('../../lib/consistency-reward-copy.ts');
    if (!web.existsSync()) {
      markTestSkipped('web repo not beside this checkout');
      return;
    }
    expect(
      web.readAsStringSync(),
      contains("REWARD_PLAN_STEP_NOTE = '$kRewardPlanStepNote'"),
    );
  });
}
