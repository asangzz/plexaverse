import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:dio/dio.dart' show DioException;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/network/failure.dart';

import '../../../core/access/company_brand.dart';
import '../../../core/platform/checkout.dart';
import '../../contest/domain/levels_words.dart';
import '../../preferences/application/preferences_controller.dart';
import '../../pricing/application/billing_state_controller.dart';
import '../../pricing/application/plan_checkout.dart';
import '../../pricing/data/pricing_repositories.dart';
import '../../pricing/domain/pricing_repository.dart';
import '../../settings/data/settings_repositories.dart';
import '../../settings/domain/settings_repository.dart';
import '../data/adult_declaration_repository.dart';
import '../data/finish_draft_store.dart';
import '../data/onboarding_repositories.dart';
import '../domain/cv_read_failure.dart';
import '../domain/onboarding_repository.dart';
import 'onboarding_chat_state.dart';
import '../../../core/platform/file_picking.dart';
import '../../../core/platform/image_picking.dart';

export 'onboarding_chat_state.dart';

part 'onboarding_chat_controller.g.dart';

/// Drives the onboarding conversation.
///
/// The web's `OnboardingChat` keeps all of this inside the component; here the
/// conversation is a controller so the screen is a pure function of
/// [OnboardingChatState] and the script can be exercised without a widget tree.
///
/// ## The generation counter is not optional
///
/// Every bot line is a timer. A line parked in a timer belongs to the step that
/// started it, and a user who taps faster than the cadence moves the thread on
/// underneath it. [_generation] is bumped on EVERY step transition, and a line
/// whose generation has moved on simply never lands. The web learned this the
/// hard way — its CTA used to be far enough from the thread that nobody tapped
/// fast enough to notice.
///
/// The bump lives on the transition, not on step entry, for the same reason it
/// does there: a line sent immediately AFTER an advance (the finalise failure
/// message) must capture the post-bump generation or it is swallowed, and that
/// message is the only explanation the user gets.
@riverpod
class OnboardingChatController extends _$OnboardingChatController {
  /// Web `BOT_DELAY_MS`.
  static const Duration _botDelay = Duration(milliseconds: 700);

  /// Web `SEQ_FIRST_MS` / `SEQ_NEXT_MS` — a multi-line answer lands faster on
  /// its first line and slower on the rest, so it reads as one thought being
  /// finished rather than two separate ones.
  static const Duration _seqFirst = Duration(milliseconds: 600);
  static const Duration _seqNext = Duration(milliseconds: 950);

  /// The shortest writing sample that tells us anything. Web: `< 20` is
  /// rejected with a nudge rather than saved.
  static const int _minVoiceSample = 20;

  int _generation = 0;
  bool _disposed = false;
  final math.Random _random = math.Random();

  @override
  OnboardingChatState build() {
    ref.onDispose(() => _disposed = true);
    // The greeting and the first line cannot be produced during build — a
    // notifier may not write its own state while building — so both are
    // scheduled onto the next microtask.
    Future<void>.microtask(_open);
    return const OnboardingChatState();
  }

  OnboardingRepository get _repo => ref.read(onboardingRepositoryProvider);

  /// The connect step borrows the Settings slice's browser hand-off rather
  /// than duplicating it — see [connectLinkedin].
  SettingsRepository get _settings => ref.read(settingsRepositoryProvider);

  PricingRepository get _pricing => ref.read(pricingRepositoryProvider);

  /// Prefilled into the payment sheet. Read with the plan check.
  String? _planEmail;

  /// What the State step read on its way to the plan: the offer (null when
  /// the region could not be read). The plan step that follows uses it
  /// rather than reading again, so the State question and the plan are
  /// decided on the same answer about where the buyer is — the web's shared
  /// `usePlanOffer`. Null when nothing was carried; used once.
  ({PlanOffer? offer})? _carried;

  /// True while the state this code is about to write is still the state the
  /// screen is showing.
  bool _current(int generation) => !_disposed && generation == _generation;

  Future<void> _open() async {
    unawaited(_readStyleLearning());
    final (String? name, String? accountId) = await (
      _repo.fetchDisplayName(),
      _repo.fetchAccountId(),
    ).wait;
    if (_disposed) return;
    _accountId = accountId;
    if (name != null && name.trim().isNotEmpty) {
      state = state.copyWith(firstName: name.trim().split(' ').first);
    }
    if (await _resume()) return;
    if (_disposed) return;
    await _enter(OnboardingStep.welcome);
  }

  /// Whether the connect line may promise to learn from existing posts. Never
  /// awaited: the hello does not wait on the consent ledger, and a ledger
  /// that cannot be read keeps the shorter line.
  Future<void> _readStyleLearning() async {
    try {
      final ConsentLedger ledger = await _settings.fetchConsents();
      if (_disposed) return;
      final bool yes = ledger.purposes.any(
        (ConsentPurposeState p) =>
            p.purpose == 'style_learning' && p.granted && !p.stale,
      );
      if (yes) state = state.copyWith(learnsFromPosts: true);
    } on Object {
      // Unreadable: the shorter line.
    }
  }

  /// The signed-in account, which keys the answers kept on this phone.
  String? _accountId;

  FinishDraftStore get _drafts => ref.read(finishDraftStoreProvider);

  /// The two ways back in (`onboarding_resume.dart`, the web's resume
  /// effect). True when one was taken; everyone else gets the hello.
  ///
  /// 1. A finish that failed and was kept on this phone opens at Finishing
  ///    up and saves the same answers again.
  /// 2. An account whose declaration, personal LinkedIn and plan are all
  ///    behind it opens at the profile import with "Done so far" — after the
  ///    GST State, when an India buyer has none on record.
  ///
  /// Any read that fails is the ordinary hello: nothing is asked twice that
  /// matters, since a plan already held is skipped anyway.
  Future<bool> _resume() async {
    final String first = state.firstName ?? 'there';
    final String? id = _accountId;
    final FinishDraft? draft = id == null ? null : await _drafts.read(id);
    if (_disposed) return true;
    if (draft != null) {
      state = state.copyWith(
        answers: draft.answers,
        resumeDone: const <String>[],
      );
      _push(
        ChatMessage(
          id: _newId(),
          role: ChatRole.bot,
          text:
              'Welcome back, $first. Your answers were kept on this device, '
              'so I’m finishing your setup now.',
        ),
      );
      await _enter(OnboardingStep.finish);
      return true;
    }

    final PlanHolder holder = await _repo.fetchPlanHolder();
    if (_disposed || !holder.hasPlan) return _disposed;
    bool adult = false;
    String? linkedinName;
    try {
      final (bool declared, List<LinkedinAccount> accounts) = await (
        ref.read(adultDeclarationRepositoryProvider).declared(),
        _settings.fetchLinkedinAccounts(),
      ).wait;
      adult = declared;
      linkedinName = accounts
          .where((LinkedinAccount a) => a.appType != 'company')
          .firstOrNull
          ?.profileName;
    } on Object {
      return false;
    }
    if (_disposed) return true;
    if (!canResumeAtProfile(
      adultDeclared: adult,
      linkedinName: linkedinName,
      hasPlan: true,
    )) {
      return false;
    }
    final (BillingState? onRecord, AutopayStatus? status) = await (
      _readBillingState(),
      _readAutopayStatus(),
    ).wait;
    if (_disposed) return true;
    final String? code = onRecord?.stateCode;
    final bool owesState =
        onRecord != null && onRecord.isIndia && !onRecord.declared;
    _planEmail = holder.email;
    state = state.copyWith(
      answers: state.answers.copyWith(brand: BrandChoice.personal),
      linkedinName: linkedinName,
      resumeDone: doneSoFar(
        ResumeFacts(
          adultDeclared: true,
          linkedinName: linkedinName,
          hasPlan: true,
          stateLabel: onRecord != null && onRecord.declared && code != null
              ? '${onRecord.stateName ?? code} ($code)'
              : null,
          planLine: planLineFrom(status),
        ),
      ),
    );
    _push(
      ChatMessage(
        id: _newId(),
        role: ChatRole.bot,
        text: owesState
            ? 'Welcome back, $first. Your plan is saved. One thing first, '
                  'your State for your GST invoices, then we carry on with '
                  'your LinkedIn PDF (or your CV) and your current role.'
            : 'Welcome back, $first. Everything up to your plan is saved, so '
                  'we carry on with your LinkedIn PDF (or your CV) and your '
                  'current role.',
      ),
    );
    if (!owesState) {
      await _enter(OnboardingStep.cvUpload);
      return true;
    }
    // The State step, asked directly: [_askBillingState] steps past it for
    // an account with a plan. Its save goes on to the plan, which this
    // account has, and so on to the profile.
    _generation += 1;
    state = state.copyWith(
      step: OnboardingStep.billingState,
      isBotTyping: false,
      billingStatePreset: onRecord.preset,
    );
    await _sendBot(billingStateAsk);
    return true;
  }

  Future<AutopayStatus?> _readAutopayStatus() async {
    try {
      return await _pricing.fetchAutopayStatus();
    } on Object {
      return null;
    }
  }

  // ── Thread primitives ─────────────────────────────────────────────────────

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(0xFFFF)}';

  void _push(ChatMessage message) {
    state = state.copyWith(messages: <ChatMessage>[...state.messages, message]);
  }

  /// Plexa types, pauses, then speaks.
  Future<void> _sendBot(String text, [Duration delay = _botDelay]) async {
    final int generation = _generation;
    state = state.copyWith(isBotTyping: true);
    await Future<void>.delayed(delay);
    if (!_current(generation)) return;
    state = state.copyWith(isBotTyping: false);
    _push(ChatMessage(id: _newId(), role: ChatRole.bot, text: text));
  }

  Future<void> _sendBotSequence(List<String> lines) async {
    final int generation = _generation;
    for (int i = 0; i < lines.length; i++) {
      if (!_current(generation)) return;
      await _sendBot(lines[i], i == 0 ? _seqFirst : _seqNext);
    }
  }

  /// The user's turn lands in the thread verbatim.
  ///
  /// On a reply step this is the string that was on the chip the user just
  /// tapped: the chip and the bubble it becomes carry the same text in the same
  /// lane, which is what makes the tap read as sending rather than as
  /// configuring something.
  void _echoUser(String text, {String? badge}) {
    _push(
      ChatMessage(id: _newId(), role: ChatRole.user, text: text, badge: badge),
    );
    if (!state.hasUserSent) state = state.copyWith(hasUserSent: true);
  }

  /// Moves to [next] and speaks its lines. Every transition goes through here.
  Future<void> _enter(OnboardingStep next) async {
    _generation += 1;
    state = state.copyWith(step: next, isBotTyping: false);
    if (next == OnboardingStep.billingState) {
      await _askBillingState();
      return;
    }
    if (next == OnboardingStep.plan) {
      await _offerPlan();
      return;
    }
    final List<String> lines = next == OnboardingStep.companyDetails
        ? <String>[companyDetailsAsk(state.answers.companyDoc)]
        : next.botLines(
            firstName: state.firstName ?? 'there',
            company: state.answers.isCompany,
            learnsFromPosts: state.learnsFromPosts,
          );
    await _sendBotSequence(lines);
    if (next == OnboardingStep.finish && !_disposed) await _finalise();
  }

  /// The company-details line, which names only what is missing — the web's
  /// `company-details` entry message, verbatim.
  ///
  /// A different lead-in for "skipped the upload" and "uploaded but thin".
  static String companyDetailsAsk(CompanyDoc? doc) {
    final CompanyDocGaps gaps = CompanyDocGaps.of(doc);
    final List<String> asks = <String>[
      if (gaps.needDescription) 'what you do',
      if (gaps.needIndustry) 'your industry',
      if (gaps.needFeatures) 'your products',
      if (gaps.needWebsite) 'your website',
    ];
    final String askLine = asks.isEmpty ? 'a few details' : asks.join(', ');
    final String intro = doc != null
        ? 'Your document was thin on'
        : "Then I'll need";
    return '$intro $askLine. These keep every post on your real products, '
        'not generic filler.';
  }

  /// The step's real answer arrives as an uploaded file; bad picks are
  /// answered by Plexa rather than by the upload failing.
  bool _isPdf(PickedFile f) => f.extension == 'pdf';

  bool _isImage(PickedFile f) => const <String>{
    'png',
    'jpg',
    'jpeg',
    'webp',
    'gif',
    'heic',
  }.contains(f.extension);

  Future<PickedFile?> _pick(List<String> extensions) async {
    final FilePickResult picked = await ref
        .read(filePickingProvider)
        .pick(extensions: extensions);
    // Cancelled, or the picker failed: backing out is a decision, and a real
    // failure leaves the same control on screen to try again.
    return picked is PickedFile ? picked : null;
  }

  // ── The script ────────────────────────────────────────────────────────────

  /// "I'm ready" — the user's own line, answering the greeting's "Ready?".
  Future<void> acknowledgeWelcome() async {
    if (state.step != OnboardingStep.welcome) return;
    _echoUser('I’m ready');
    // The brand question is only asked while the company brand is open to new
    // signups. Closed, there is nothing to choose — and the answer is set here
    // rather than left to the default, as on the web, so the finish writes
    // `personal` outright.
    if (!ref.read(companyBrandOpenProvider)) {
      state = state.copyWith(
        answers: state.answers.copyWith(brand: BrandChoice.personal),
      );
      _afterAdult = OnboardingStep.connect;
    } else {
      _afterAdult = OnboardingStep.brand;
    }
    // "I am 18 or older", right after the hello, for an account with none on
    // record (the web's AdultStep). A read that fails goes on: the app's
    // sign-up is not refused without it (CLAUDE.md §3), so neither is this.
    final int generation = _generation;
    bool declared = true;
    try {
      declared = await ref.read(adultDeclarationRepositoryProvider).declared();
    } on Object {
      declared = true;
    }
    if (!_current(generation)) return;
    await _enter(declared ? _afterAdult : OnboardingStep.adult);
  }

  /// Where the chat goes once the 18+ question is answered.
  OnboardingStep _afterAdult = OnboardingStep.brand;

  /// "I am 18 or older." ticked and Continue pressed: only the server's
  /// answer moves on.
  Future<void> declareAdult() async {
    if (state.step != OnboardingStep.adult || state.adultSaving) return;
    state = state.copyWith(adultSaving: true, adultError: null);
    try {
      await ref.read(adultDeclarationRepositoryProvider).declare();
    } on Object {
      if (_disposed) return;
      state = state.copyWith(
        adultSaving: false,
        adultError: 'Could not save that. Try again.',
      );
      return;
    }
    if (_disposed) return;
    state = state.copyWith(adultSaving: false);
    _echoUser('I am 18 or older', badge: 'Confirmed');
    await _enter(_afterAdult);
  }

  /// "I'm under 18": setup stops (LandingOnbUnder18). Nothing is recorded.
  Future<void> sayUnder18() async {
    if (state.step != OnboardingStep.adult || state.under18) return;
    _echoUser('I’m under 18');
    state = state.copyWith(under18: true, adultError: null);
    await _sendBotSequence(const <String>[
      'Plexaverse is for adults.',
      'Thanks for telling me. Plexaverse is only for people aged 18 or '
          'older, so I can’t set you up.',
    ]);
  }

  /// "Delete my account" on the under-18 confirm sheet (the web's
  /// Under18Panel): the same erasure Settings uses. A password account must
  /// give its password — asked only once the server says so; a Google
  /// account need not. Kept answers on this phone go with it. True when the
  /// account is gone.
  Future<bool> deleteAccountUnder18({String password = ''}) async {
    if (!state.under18 || state.deletingAccount || state.accountDeleted) {
      return state.accountDeleted;
    }
    state = state.copyWith(deletingAccount: true, deleteError: null);
    try {
      await _settings.deleteAccount(password: password);
    } on Object catch (e) {
      if (_disposed) return false;
      final Object? f = e is DioException ? e.error : e;
      final String? said = f is Failure ? f.message : null;
      final String? code = f is Failure ? f.errorCode : null;
      final bool wantsPassword = RegExp(
        'password',
        caseSensitive: false,
      ).hasMatch('${said ?? ''} ${code ?? ''}');
      state = state.copyWith(
        deletingAccount: false,
        deleteNeedsPassword: state.deleteNeedsPassword || wantsPassword,
        // The server's own words, as the web's sheet shows them
        // ("Password required to confirm deletion.", "Incorrect password.").
        deleteError:
            said ??
            'We couldn’t delete your account. Nothing was changed. Try again.',
      );
      return false;
    }
    try {
      await _drafts.clear();
    } on Object {
      // The account is gone either way.
    }
    if (_disposed) return true;
    state = state.copyWith(deletingAccount: false, accountDeleted: true);
    return true;
  }

  /// "I chose this by mistake": back to the box.
  Future<void> under18Mistake() async {
    if (state.step != OnboardingStep.adult || !state.under18) return;
    _generation += 1;
    _echoUser('I chose this by mistake');
    state = state.copyWith(under18: false, isBotTyping: false);
    await _sendBotSequence(
      OnboardingStep.adult.botLines(
        firstName: state.firstName ?? 'there',
        company: state.answers.isCompany,
      ),
    );
  }

  Future<void> pickBrand(BrandChoice brand) async {
    if (state.step != OnboardingStep.brand) return;
    _echoUser(brand.label);
    state = state.copyWith(answers: state.answers.copyWith(brand: brand));
    await _enter(OnboardingStep.connect);
  }

  // ── Connect LinkedIn ──────────────────────────────────────────────────────

  /// Runs the LinkedIn browser hand-off, then advances.
  ///
  /// Reuses `SettingsRepository.connectLinkedin` rather than a second copy:
  /// the hand-off is an OAuth trip through the system browser with a
  /// `plexaverse://` return, and two copies of that drift.
  ///
  /// `type` is derived from the brand answer, so a company-brand user connects
  /// the account that administers their pages.
  Future<void> connectLinkedin() async {
    if (state.step != OnboardingStep.connect) return;
    _echoUser('Opening LinkedIn…');
    state = state.copyWith(isBotTyping: true);

    final String type = state.answers.isCompany ? 'company' : 'personal';
    final ConnectOutcome outcome = await _settings.connectLinkedin(type: type);
    if (_disposed) return;
    state = state.copyWith(isBotTyping: false);

    switch (outcome) {
      case ConnectSucceeded():
        await _connected(type);
      case ConnectCancelled():
      case ConnectFailed():
        state = state.copyWith(connectFailed: true);
        await _sendBot(
          "Hmm, that LinkedIn connection didn't complete. Let's try again — "
          "tap Connect when you're ready.",
        );
    }
  }

  /// The web's `verifyLinkedInConnection`: the server is the source of truth
  /// for who connected, so the name in "Connected as …" is read back from it.
  Future<void> _connected(String type) async {
    String? name;
    try {
      final List<LinkedinAccount> accounts = await _settings
          .fetchLinkedinAccounts();
      // The account this connect was for — the web asks the server for
      // `?type=company` or `?type=personal`, so the name shown is the one
      // just connected, not an older account of the other kind.
      bool ofType(LinkedinAccount a) =>
          (type == 'company') == (a.appType == 'company');
      final LinkedinAccount? account =
          accounts.where(ofType).firstOrNull ?? accounts.firstOrNull;
      name = account?.profileName;
    } on Object {
      // The connect itself succeeded; a failed read only costs the name.
    }
    if (_disposed) return;
    state = state.copyWith(connectFailed: false, linkedinName: name);
    _echoUser(
      name == null ? 'Connected' : 'Connected as $name',
      badge: 'LinkedIn linked',
    );
    // The plan is asked here — after the connect, before anything is built on
    // the user's behalf. It decides where they go next. Before it, an India
    // buyer's GST State.
    await _enter(OnboardingStep.billingState);
  }

  /// "I'll connect later" — offered only after a failed attempt. The one
  /// deliberate difference from the web; see
  /// [OnboardingChatState.connectFailed].
  Future<void> skipConnect() async {
    if (state.step != OnboardingStep.connect || !state.connectFailed) return;
    _echoUser("I'll connect later", badge: 'Skipped');
    // Skipping the connect does not skip the plan: nothing after this point
    // is worth building for someone who has not got one. Nor the State that
    // comes before it.
    await _enter(OnboardingStep.billingState);
  }

  // ── The buyer's GST State ─────────────────────────────────────────────────

  /// What Plexa says on the State step — the web's
  /// `${BILLING_STATE_QUESTION} ${BILLING_STATE_REASON}`.
  static const String billingStateAsk =
      '$kBillingStateQuestion $kBillingStateReason';

  /// Whether the State step asks — the web's `billingStateStepDecision`,
  /// less its "wait" (both reads are awaited here).
  ///
  /// Only a buyer in India — the region the plan is priced in, the same
  /// answer that sells them UPI AutoPay — with no State on record. A region
  /// that could not be read, or a State that could not be, steps aside: the
  /// plan step has its own retry, and its checkout asks again inline
  /// ([PlanCheckoutStateNeeded]). A step with no skip must never become a
  /// dead end because of our outage.
  static bool billingStateStepAsks({
    required PlanOffer? offer,
    required BillingState? onRecord,
  }) {
    if (offer == null || !offer.isIndia) return false;
    if (onRecord == null) return false;
    return billingStateNeeded(isIndia: true, stateCode: onRecord.stateCode);
  }

  /// Enters the State step: is there a plan already, where is the buyer,
  /// and is a State on record?
  ///
  /// An account that already has a plan goes straight past this AND the plan
  /// — there is nothing to pay, and the State is asked before the next
  /// payment instead. Everyone else's offer is read here once and carried
  /// into the plan step.
  Future<void> _askBillingState() async {
    final int generation = _generation;
    _carried = null;
    state = state.copyWith(
      isBotTyping: true,
      planOffer: null,
      planOfferFailed: false,
      planAskingState: false,
      billingStatePreset: null,
      billingStateSaving: false,
      billingStateError: null,
    );
    final PlanHolder holder = await _repo.fetchPlanHolder();
    if (!_current(generation)) return;
    if (holder.hasPlan) {
      state = state.copyWith(isBotTyping: false);
      await _enter(_afterPlan);
      return;
    }
    _planEmail = holder.email;
    final (PlanOffer? offer, BillingState? onRecord) = await (
      _loadPlanOffer(),
      _readBillingState(),
    ).wait;
    if (!_current(generation)) return;
    _carried = (offer: offer);
    if (!billingStateStepAsks(offer: offer, onRecord: onRecord)) {
      state = state.copyWith(isBotTyping: false);
      await _enter(OnboardingStep.plan);
      return;
    }
    // Pre-selected from the server's region; only the buyer's tap saves.
    state = state.copyWith(billingStatePreset: onRecord!.preset);
    await _sendBot(billingStateAsk);
  }

  /// The State on record, or null when it cannot be read — which never asks.
  Future<BillingState?> _readBillingState() async {
    try {
      return await _pricing.fetchBillingState();
    } on Object {
      return null;
    }
  }

  /// The State step's Continue. Saved with source `onboarding`; the thread
  /// says which State, and the plan step follows.
  Future<void> saveBillingState(String code) async {
    if (state.step != OnboardingStep.billingState) return;
    final SavedBillingState? saved = await _saveState(
      code,
      BillingStateSource.onboarding,
    );
    if (saved == null || state.step != OnboardingStep.billingState) return;
    _echoUser(saved.stateName, badge: 'State saved');
    await _enter(OnboardingStep.plan);
  }

  /// The plan step's inline ask: saved with source `checkout`, then the
  /// checkout the buyer pressed runs — once; the State is on record now.
  Future<void> saveCheckoutState(String code) async {
    if (state.step != OnboardingStep.plan || !state.planAskingState) return;
    final SavedBillingState? saved = await _saveState(
      code,
      BillingStateSource.checkout,
    );
    if (saved == null || state.step != OnboardingStep.plan) return;
    state = state.copyWith(planAskingState: false);
    await startPlan();
  }

  /// "Cancel" on the inline ask drops the payment, not the step.
  void cancelCheckoutState() {
    if (state.step != OnboardingStep.plan) return;
    state = state.copyWith(planAskingState: false, billingStateError: null);
  }

  /// One save, for both asks. Null when nothing was saved — an empty or
  /// unknown code is refused without a request (the picker cannot submit
  /// one either), and a failure leaves its sentence on the state.
  Future<SavedBillingState?> _saveState(
    String code,
    BillingStateSource source,
  ) async {
    if (!isBillingStateCode(code) || state.billingStateSaving) return null;
    final int generation = _generation;
    state = state.copyWith(billingStateSaving: true, billingStateError: null);
    try {
      final SavedBillingState saved = await _pricing.saveBillingState(
        stateCode: code,
        source: source,
      );
      if (!_current(generation)) return null;
      state = state.copyWith(billingStateSaving: false);
      // Anything already showing the State reads it again.
      ref.invalidate(billingStateProvider);
      return saved;
    } on Object catch (e) {
      if (!_current(generation)) return null;
      state = state.copyWith(
        billingStateSaving: false,
        billingStateError: billingStateSaveError(e),
      );
      return null;
    }
  }

  // ── Plan ──────────────────────────────────────────────────────────────────

  /// Where the chat goes once the plan is settled.
  OnboardingStep get _afterPlan => state.answers.isCompany
      ? OnboardingStep.companyPage
      : OnboardingStep.cvUpload;

  /// What Plexa says on the plan step — the web's `planStepLine`.
  ///
  /// Free first, where it is free — the fact that decides whether the next
  /// sentence gets read at all — and the DATE of the first payment the server
  /// quoted, so the first debit is never a surprise. It never says "nothing
  /// is charged": the UPI app takes ₹1 to set up the mandate (refunded), and
  /// the panel right under the line says so. Any other offer — the pass, a
  /// ₹399 registration, a kept ₹1 — gets only why the ask exists.
  static String planAsk(PlanOffer? offer) => planStepLine(offer);

  /// Enters the plan step: is it needed, and what does it offer?
  ///
  /// An account that already has a plan — a free month started on an earlier
  /// run, a pass, a referral month — goes straight past it. The web asks
  /// again, and its checkout then opens a SECOND mandate beside the first.
  Future<void> _offerPlan() async {
    final int generation = _generation;
    final ({PlanOffer? offer})? carried = _carried;
    _carried = null;
    state = state.copyWith(
      isBotTyping: true,
      planOffer: null,
      planOfferFailed: false,
      planBusy: false,
      planError: null,
      planSheetUnfinished: false,
      planConfirming: false,
      planAskingState: false,
      billingStateError: null,
    );
    if (carried != null) {
      // Read on the way here by the State step, which already found no plan
      // on the account: the same offer the State question was decided on.
      final PlanOffer? offer = carried.offer;
      state = state.copyWith(planOffer: offer, planOfferFailed: offer == null);
      await _sendBot(planAsk(offer));
      return;
    }
    final PlanHolder holder = await _repo.fetchPlanHolder();
    if (!_current(generation)) return;
    if (holder.hasPlan) {
      state = state.copyWith(isBotTyping: false);
      await _enter(_afterPlan);
      return;
    }
    _planEmail = holder.email;
    final PlanOffer? offer = await _loadPlanOffer();
    if (!_current(generation)) return;
    state = state.copyWith(planOffer: offer, planOfferFailed: offer == null);
    await _sendBot(planAsk(offer));
  }

  /// Where they are and what the server offers them there — both, or
  /// neither.
  ///
  /// Null on any failure, never a fallback to India: that fallback is the bug
  /// the web's plan step shipped with. It does not fail; it succeeds,
  /// quietly, at the wrong price and on the wrong instrument.
  Future<PlanOffer?> _loadPlanOffer() async {
    try {
      // No country: the server reads the edge's, as the web does — see
      // `PlanPricing`. The device is asked each time: a UPI app installed
      // since the last ask counts at once.
      final (PlanPricing pricing, PaymentConfig config, bool onDevice) = await (
        _pricing.fetchPricing(),
        _pricing.fetchPaymentConfig(),
        canRegisterUpiAutopay(ref.read(upiAppProbeProvider)),
      ).wait;
      // Null when India's UPI AutoPay offer could not be worked out: a
      // retry, never the pass — this person may be owed a free month.
      return PlanOffer.decide(
        pricing: pricing,
        config: config,
        planType: state.answers.isCompany ? 'company' : 'personal',
        upiAutopayOnDevice: onDevice,
      );
    } on Object {
      return null;
    }
  }

  /// "Try again" after the region could not be read.
  Future<void> retryPlanOffer() async {
    if (state.step != OnboardingStep.plan || !state.planOfferFailed) return;
    final int generation = _generation;
    state = state.copyWith(planOfferFailed: false);
    final PlanOffer? offer = await _loadPlanOffer();
    if (!_current(generation)) return;
    state = state.copyWith(planOffer: offer, planOfferFailed: offer == null);
  }

  /// The one control on the plan step. There is no skip.
  ///
  /// UPI AutoPay where the server quoted it ([PlanCheckout.registerAutopay]),
  /// the 30-day pass everywhere else. A registration still confirming with
  /// the bank ends the step too: the UPI app has taken the payment, and
  /// asking again would be a second payment.
  ///
  /// An India buyer with no GST State on record — the State step stepped
  /// aside because a read failed — is asked it inline first
  /// ([PlanCheckoutStateNeeded]); [saveCheckoutState] then runs this again.
  Future<void> startPlan() async {
    final PlanOffer? offer = state.planOffer;
    if (state.step != OnboardingStep.plan ||
        offer == null ||
        state.planBusy ||
        state.planAskingState) {
      return;
    }
    final int generation = _generation;
    state = state.copyWith(
      planBusy: true,
      planError: null,
      planSheetUnfinished: false,
    );

    final PlanCheckout checkout = ref.read(planCheckoutProvider);
    final PlanCheckoutOutcome outcome = offer.recurring
        ? await checkout.registerAutopay(
            planType: offer.planType,
            countryCode: offer.countryCode,
            email: _planEmail,
          )
        : await checkout.payForMonth(
            planType: offer.planType,
            countryCode: offer.countryCode,
            email: _planEmail,
          );
    if (!_current(generation)) return;

    switch (outcome) {
      case PlanCheckoutStateNeeded(:final String? suggestedStateCode):
        // Nothing was opened or charged. The panel asks the State in place
        // of the button, pre-selected from the region.
        state = state.copyWith(
          planBusy: false,
          planAskingState: true,
          billingStatePreset: suggestedStateCode,
          billingStateError: null,
        );
      case PlanCheckoutDismissed():
        // Closing the sheet is a decision — no error. The panel says
        // nothing was taken and, on UPI AutoPay (where it is also what a
        // phone whose UPI app never opened looks like), names the way out.
        state = state.copyWith(planBusy: false, planSheetUnfinished: true);
      case PlanCheckoutFailed(:final String message, :final bool offerStale):
        state = state.copyWith(
          planBusy: false,
          planError: message,
          planSheetUnfinished: offer.recurring,
        );
        // AUTOPAY_DISABLED: what this panel offers is out of date. Read it
        // again so the button becomes the pass instead of failing for ever.
        if (offerStale) await _reloadPlanOffer(generation);
      case PlanCheckoutDone(:final MandateKind? kind):
        state = state.copyWith(planBusy: false);
        // The thread says what actually happened. On the autopay path that is
        // a mandate, not a payment; on the pass it is a payment.
        _echoDone(
          offer.recurring ? PlanStepOutcome.mandate : PlanStepOutcome.pass,
          kind: kind ?? offer.kind,
        );
        await _enter(_afterPlan);
      case PlanCheckoutPending():
        // The bank is still confirming: the panel says so, and "Carry on
        // with setup" ([carryOnWhileConfirming]) moves on. Never a second
        // sheet — that would be a second payment.
        state = state.copyWith(planBusy: false, planConfirming: true);
      case PlanCheckoutAlreadyActive():
        // The server knows of a plan this screen did not (set up on the web,
        // or on another device, since the step opened). The plan is there;
        // nothing was bought just now.
        state = state.copyWith(planBusy: false);
        _echoDone(PlanStepOutcome.already);
        await _enter(_afterPlan);
    }
  }

  /// "Carry on with setup" on the plan step's "Confirming with your bank"
  /// card — the web's `onDone('mandate_pending')`. The webhook or the sync
  /// task finishes the registration; the thread says it is being confirmed.
  Future<void> carryOnWhileConfirming() async {
    if (state.step != OnboardingStep.plan || !state.planConfirming) return;
    state = state.copyWith(planConfirming: false);
    _echoDone(PlanStepOutcome.mandatePending);
    await _enter(_afterPlan);
  }

  void _echoDone(PlanStepOutcome outcome, {MandateKind? kind}) {
    final ({String text, String badge}) echo = planDoneEcho(
      outcome,
      kind: kind,
    );
    _echoUser(echo.text, badge: echo.badge);
  }

  /// Reads the offer again after the server said the shown one is stale.
  Future<void> _reloadPlanOffer(int generation) async {
    final PlanOffer? offer = await _loadPlanOffer();
    if (!_current(generation)) return;
    state = state.copyWith(planOffer: offer, planOfferFailed: offer == null);
  }

  // ── Company page ──────────────────────────────────────────────────────────

  /// The pages the connected account administers.
  Future<CompanyPageOptions> companyPages() => _settings.fetchCompanyPages();

  Future<void> pickCompanyPage(String id, String name) async {
    if (state.step != OnboardingStep.companyPage) return;
    _echoUser(name, badge: 'Page selected');
    state = state.copyWith(
      answers: state.answers.copyWith(companyPageId: id, companyPageName: name),
    );
    // Persisting the page is what actually links a company brand — the
    // server records the company page here. Not awaited, as on the web.
    unawaited(_savePage(id));
    await _enter(OnboardingStep.companyLogo);
  }

  Future<void> _savePage(String id) async {
    try {
      await _settings.setCompanyPage(id);
    } on Object {
      // The finalise write carries the page id too.
    }
  }

  /// No usable page on this account → connect a different company account.
  Future<void> reconnectCompany() async {
    if (state.step != OnboardingStep.companyPage) return;
    _echoUser('Connect another company profile', badge: 'Reconnect');
    state = state.copyWith(connectFailed: false, linkedinName: null);
    await _enter(OnboardingStep.connect);
  }

  /// No usable page on this account → be a personal brand instead.
  Future<void> switchToPersonal() async {
    if (state.step != OnboardingStep.companyPage) return;
    _echoUser('Switch to personal brand', badge: 'Switched');
    state = state.copyWith(
      connectFailed: false,
      linkedinName: null,
      answers: state.answers.copyWith(brand: BrandChoice.personal),
    );
    await _enter(OnboardingStep.connect);
  }

  // ── Company logo & poster style ───────────────────────────────────────────

  /// Required. Stored without a re-encode, so a transparent PNG stays
  /// transparent on every poster.
  Future<void> uploadLogo() async {
    if (state.step != OnboardingStep.companyLogo) return;
    final PickedFile? file = await _pick(const <String>[
      'png',
      'jpg',
      'jpeg',
      'webp',
    ]);
    if (file == null || _disposed) return;
    if (!_isImage(file)) {
      await _sendBot(
        "That doesn't look like an image — upload a PNG or JPG logo.",
      );
      return;
    }
    if (file.bytes.length > 8 * 1024 * 1024) {
      await _sendBot('That file is over 8MB — try a smaller export.');
      return;
    }
    _echoUser(file.name, badge: 'Logo uploaded');
    state = state.copyWith(isBotTyping: true);
    try {
      final String url = await _repo.uploadLogo(file);
      if (_disposed) return;
      state = state.copyWith(
        isBotTyping: false,
        answers: state.answers.copyWith(companyLogoUrl: url),
      );
      await _sendBot(
        "Perfect — your logo's locked in and I'll brand your posters with it.",
      );
      await _enter(OnboardingStep.posterStyle);
    } on OnboardingUnavailable catch (e) {
      if (_disposed) return;
      state = state.copyWith(isBotTyping: false);
      await _sendBot(
        "I couldn't save that logo — ${e.reason ?? 'Upload failed'}. Try "
        'another image.',
      );
    }
  }

  /// Optional — skipping it gets a strong default style at generation time.
  Future<void> uploadPosterStyle() async {
    if (state.step != OnboardingStep.posterStyle) return;
    final PickedFile? file = await _pick(const <String>[
      'png',
      'jpg',
      'jpeg',
      'webp',
    ]);
    if (file == null || _disposed) return;
    if (!_isImage(file)) {
      await _sendBot(
        "That doesn't look like an image — upload a PNG or JPG poster, or skip.",
      );
      return;
    }
    if (file.bytes.length > 8 * 1024 * 1024) {
      await _sendBot('That file is over 8MB — try a smaller export, or skip.');
      return;
    }
    _echoUser(file.name, badge: 'Poster uploaded');
    state = state.copyWith(isBotTyping: true);
    try {
      final PosterStyle style = await _repo.analyzePosterStyle(file);
      if (_disposed) return;
      state = state.copyWith(
        isBotTyping: false,
        answers: state.answers.copyWith(posterStyle: style),
      );
      final String theme = style.theme == 'light' ? 'light' : 'dark';
      final String accent = style.primaryColor == null
          ? ''
          : ' and ${style.primaryColor} accent';
      await _sendBot(
        "Nice — I'll match your $theme style$accent on the posters I create.",
      );
      await _enter(OnboardingStep.companyDoc);
    } on OnboardingUnavailable catch (e) {
      if (_disposed) return;
      state = state.copyWith(isBotTyping: false);
      await _sendBot(
        "I couldn't read that poster — ${e.reason ?? 'Analysis failed'}. You "
        "can try another, or skip and I'll use a strong default.",
      );
    }
  }

  Future<void> skipPosterStyle() async {
    if (state.step != OnboardingStep.posterStyle) return;
    _echoUser('Skip — use a default style', badge: 'Skipped');
    await _enter(OnboardingStep.companyDoc);
  }

  // ── CV (personal) ─────────────────────────────────────────────────────────

  Future<void> uploadCv() async {
    if (state.step != OnboardingStep.cvUpload) return;
    final PickedFile? file = await _pick(const <String>['pdf']);
    if (file == null || _disposed) return;
    // A file that cannot be used is said in its own card (the web's
    // CvFailureCard): its name, its size, why, and the two ways on.
    final CvReadProblem? refused = !_isPdf(file)
        ? CvReadProblem.notPdf
        : file.bytes.length > kCvMaxBytes
        ? CvReadProblem.tooLarge
        : null;
    if (refused != null) {
      state = state.copyWith(
        cvFailure: CvReadFailure(
          name: file.name,
          size: file.bytes.length,
          problem: refused,
        ),
      );
      return;
    }
    state = state.copyWith(cvFailure: null);
    _echoUser(file.name, badge: 'Uploaded');
    state = state.copyWith(isBotTyping: true);
    try {
      final ParsedCv cv = await _repo.parseCv(file);
      if (_disposed) return;
      state = state.copyWith(
        isBotTyping: false,
        answers: state.answers.copyWith(cv: cv, usedCvUpload: true),
      );
      final String? headline = cv.headline;
      await _sendBot(
        headline != null
            ? 'Got it — I can see you\'re "$headline". I\'ll use this to make '
                  'sure everything sounds like you.'
            : "All read — I've absorbed your background and experience.",
      );
      await _enter(OnboardingStep.styleWrite);
    } on OnboardingUnavailable {
      if (_disposed) return;
      state = state.copyWith(
        isBotTyping: false,
        cvFailure: CvReadFailure(
          name: file.name,
          size: file.bytes.length,
          problem: CvReadProblem.unreadable,
        ),
      );
    }
  }

  /// From the unreadable-PDF card: the role, typed instead.
  Future<void> typeRoleInstead() async {
    if (state.step != OnboardingStep.cvUpload) return;
    state = state.copyWith(cvFailure: null);
    _echoUser('Type my role instead', badge: 'Skipped');
    await _enter(OnboardingStep.currentRole);
  }

  /// No CV means no profession, so the current role is asked for instead of
  /// silently defaulting to "Professional".
  Future<void> skipCv() async {
    if (state.step != OnboardingStep.cvUpload) return;
    state = state.copyWith(cvFailure: null);
    _echoUser('Skip for now', badge: 'Skipped');
    await _enter(OnboardingStep.currentRole);
  }

  /// The four common roles and the free-text "Other…" answer both land here.
  Future<void> pickRole(String role) async {
    if (state.step != OnboardingStep.currentRole) return;
    final String trimmed = role.trim();
    if (trimmed.isEmpty) return;
    _echoUser(trimmed, badge: 'Role set');
    // The web seeds `parsedCV = { profession }`, so the finalise write cannot
    // tell — and does not need to — which way the profession arrived.
    state = state.copyWith(
      answers: state.answers.copyWith(
        cv: ParsedCv(
          headline: state.answers.cv?.headline,
          profession: trimmed,
          industry: state.answers.cv?.industry,
          summary: state.answers.cv?.summary,
          skills: state.answers.cv?.skills,
          positions: state.answers.cv?.positions,
          education: state.answers.cv?.education,
        ),
      ),
    );
    await _enter(OnboardingStep.styleWrite);
  }

  // ── Company document & details ────────────────────────────────────────────

  Future<void> uploadCompanyDoc() async {
    if (state.step != OnboardingStep.companyDoc) return;
    final PickedFile? file = await _pick(const <String>['pdf']);
    if (file == null || _disposed) return;
    if (!_isPdf(file)) {
      await _sendBot(
        "That doesn't look like a PDF — export your doc to PDF and try again, "
        'or skip below.',
      );
      return;
    }
    if (file.bytes.length > 5 * 1024 * 1024) {
      await _sendBot('That file is over 5MB — could you try a smaller export?');
      return;
    }
    _echoUser(file.name, badge: 'Uploaded');
    state = state.copyWith(isBotTyping: true);
    try {
      final CompanyDoc doc = await _repo.parseCompanyDoc(file);
      if (_disposed) return;
      state = state.copyWith(
        isBotTyping: false,
        answers: state.answers.copyWith(companyDoc: doc),
      );
      if (CompanyDocGaps.of(doc).sufficient) {
        await _sendBot(
          'Got it — "${doc.description}". I\'ll use this to keep every post '
          'on-brand.',
        );
        await _enter(OnboardingStep.styleWrite);
      } else {
        // Not enough to write from — ask for the gaps rather than fall back to
        // generic content.
        await _enter(OnboardingStep.companyDetails);
      }
    } on OnboardingUnavailable catch (e) {
      if (_disposed) return;
      state = state.copyWith(isBotTyping: false);
      await _sendBot(
        "I couldn't read that one — ${e.reason ?? 'Upload failed'}. Try "
        'another PDF, or skip and tell me about your company instead.',
      );
    }
  }

  Future<void> skipCompanyDoc() async {
    if (state.step != OnboardingStep.companyDoc) return;
    _echoUser("Skip — I'll tell you directly", badge: 'Skipped');
    await _enter(OnboardingStep.companyDetails);
  }

  /// The details form, merged over whatever the document did say. The web's
  /// `handleCompanyDetailsSubmit`: features the user typed come first, then
  /// any the document had, deduplicated, at most twenty.
  Future<void> submitCompanyDetails({
    required String description,
    required String industry,
    required String tagline,
    required List<String> features,
    required String website,
  }) async {
    if (state.step != OnboardingStep.companyDetails) return;
    final CompanyDoc? doc = state.answers.companyDoc;
    String cap(String v, int max) => v.length <= max ? v : v.substring(0, max);
    final List<String> mergedFeatures = <String>{
      for (final String f in <String>[...features, ...?doc?.features])
        if (f.trim().isNotEmpty) f.trim(),
    }.take(20).toList();
    final CompanyDoc merged = CompanyDoc(
      description: cap(description.trim(), 2000),
      industry: cap(industry.trim(), 200),
      tagline: cap(
        tagline.trim().isNotEmpty ? tagline.trim() : (doc?.tagline ?? ''),
        300,
      ),
      features: mergedFeatures,
      website: cap(
        website.trim().isNotEmpty ? website.trim() : (doc?.website ?? ''),
        200,
      ),
    );
    state = state.copyWith(answers: state.answers.copyWith(companyDoc: merged));
    _echoUser('Company details added', badge: 'Saved');
    await _enter(OnboardingStep.styleWrite);
  }

  // ── Voice ─────────────────────────────────────────────────────────────────

  /// The write-your-own step's quiet "Upload screenshots instead": the web's
  /// `handleChooseScreenshots` — the same echo, then the screenshot step.
  Future<void> switchToScreenshots() async {
    if (state.step != OnboardingStep.styleWrite) return;
    _echoUser('Upload screenshots instead');
    await _enter(OnboardingStep.styleScreenshots);
  }

  /// Screenshots are optional — a written sample is not. Skipping them falls
  /// through to the written sample, never past it: learning a voice from
  /// someone's LinkedIn history needs a scope the product does not hold.
  Future<void> skipScreenshots() async {
    if (state.step != OnboardingStep.styleScreenshots) return;
    _echoUser("I'll type a sample instead", badge: 'Skipped screenshots');
    await _enter(OnboardingStep.styleWrite);
  }

  /// "Choose files": adds screenshots of the user's own posts, up to five in
  /// all (the web's ImageDropzone). Nothing is sent until "Analyse my style".
  Future<void> pickScreenshots() async {
    if (state.step != OnboardingStep.styleScreenshots) return;
    final int room = 5 - state.styleShots.length;
    if (room <= 0) return;
    final List<PickedImage> images = await ref
        .read(imagePickingProvider)
        .pickMany(limit: room);
    if (images.isEmpty || _disposed) return;
    if (state.step != OnboardingStep.styleScreenshots) return;
    state = state.copyWith(
      styleShots: <PickedImage>[
        ...state.styleShots,
        ...images,
      ].take(5).toList(growable: false),
    );
  }

  /// The × on one chosen screenshot.
  void removeScreenshot(int index) {
    final List<PickedImage> shots = state.styleShots;
    if (index < 0 || index >= shots.length) return;
    state = state.copyWith(
      styleShots: <PickedImage>[
        for (int i = 0; i < shots.length; i++)
          if (i != index) shots[i],
      ],
    );
  }

  /// "Analyse my style": reads the chosen screenshots.
  Future<void> analyseScreenshots() async {
    if (state.step != OnboardingStep.styleScreenshots) return;
    final List<PickedImage> images = state.styleShots;
    if (images.isEmpty || state.isBotTyping) return;
    _echoUser(
      '${images.length} screenshot${images.length > 1 ? 's' : ''}',
      badge: 'Uploaded',
    );
    state = state.copyWith(isBotTyping: true);
    final String? failed = await _repo.analyzeStyleScreenshots(images);
    if (_disposed) return;
    state = state.copyWith(
      isBotTyping: false,
      styleShots: const <PickedImage>[],
    );
    if (failed != null) {
      // The server's own reason, as the web says it (OnboardingChat.tsx).
      await _sendBot(
        'Hmm, I had trouble reading those — $failed. Want to write a quick '
        'sample instead?',
      );
      await _enter(OnboardingStep.styleWrite);
      return;
    }
    await _sendBot(
      "Perfect — I've picked up your tone, vocabulary and post structure. "
      "I'll write in your voice from here.",
    );
    await _enter(_afterVoice);
  }

  /// After the voice: Discover's optional box for a personal brand, then
  /// the save; a company brand goes straight to the save (the web's
  /// `stepAfterAudience`).
  OnboardingStep get _afterVoice =>
      state.answers.isCompany ? OnboardingStep.finish : OnboardingStep.discover;

  /// The Discover step is answered: [shown] when "Show me in Discover" was
  /// ticked and the join went through. Either way, on to the save.
  Future<void> discoverDone({required bool shown}) async {
    if (state.step != OnboardingStep.discover) return;
    _echoUser(
      shown ? 'Show me in Discover' : 'Not now',
      badge: shown ? 'Joined' : 'Skipped',
    );
    await _enter(OnboardingStep.finish);
  }

  /// Keeps the composer's text, so a rejected draft survives the typing hint.
  void setVoiceDraft(String value) => state = state.copyWith(voiceDraft: value);

  /// The written sample. No skip — this is the last place the voice can be
  /// captured.
  Future<void> submitVoiceSample(String text) async {
    if (state.step != OnboardingStep.styleWrite) return;
    final String trimmed = text.trim();
    if (trimmed.length < _minVoiceSample) {
      await _sendBot(
        'A bit more would help — aim for 2 short sentences in your real voice.',
      );
      return;
    }

    // Cleared only on success — a rejected draft stays in the box.
    state = state.copyWith(voiceDraft: '');
    _echoUser(trimmed);

    state = state.copyWith(isBotTyping: true);
    final String? failure = await _repo.saveStyleSample(trimmed);
    if (_disposed) return;
    state = state.copyWith(isBotTyping: false);

    if (failure == null) {
      await _sendBot(
        "Saved. I'll match this voice in everything I generate for you.",
      );
    } else {
      // Advances anyway, as the web does: losing the sample costs the first
      // few posts' voice; blocking the finish on it would cost the setup.
      await _sendBot(
        "Couldn't save that — $failure. I'll pick up your voice from your "
        'first few posts instead.',
      );
    }
    await _enter(_afterVoice);
  }

  // ── Finish ────────────────────────────────────────────────────────────────

  /// One awaited write, then a fire-and-forget seed, then the handover.
  ///
  /// The order matters: `derive-audience` and the roadmap read the
  /// preferences row this write creates, so the seed runs after it, never
  /// beside it.
  Future<void> _finalise() async {
    if (state.isFinalising) return;
    state = state.copyWith(
      isFinalising: true,
      finaliseError: false,
      finaliseFailureKind: null,
      finishLater: false,
    );

    try {
      await _repo.completeOnboarding(state.answers.toPreferencesPatch());
    } on OnboardingUnavailable catch (e) {
      if (_disposed) return;
      // Keep every answer on this phone, so "Finish later" is true
      // (`onboarding_resume.dart`). A phone that cannot store them is told
      // only what is true there: the answers are here while the screen
      // stays open.
      final String? id = _accountId;
      final bool kept =
          id != null &&
          await _drafts.save(
            FinishDraft(
              userId: id,
              savedAt: DateTime.now(),
              answers: state.answers,
            ),
          );
      if (_disposed) return;
      state = state.copyWith(
        isFinalising: false,
        finaliseError: true,
        finaliseFailureKind: e.kind ?? FinishFailureKind.server,
        finaliseKept: kept,
      );
      return;
    }
    if (_disposed) return;
    // Saved: answers kept on this phone for a retry are not needed now.
    await _drafts.clear();
    if (_disposed) return;
    state = state.copyWith(isFinalising: false);

    // The post-finalise fan-out: grounding, audience, week one, the roadmap and
    // topics. It runs in the background so the handover is not held up, but
    // each piece matters — without the roadmap the home screen is empty, and
    // without the week plan the planner is.
    unawaited(_repo.seedAfterOnboarding(state.answers));

    // Saved — and the save entered them in the running round of levels (the
    // server's user-preferences.service). One last step says how the levels
    // work; its chip is the way to Level 1 ([startLevels]).
    await _enter(OnboardingStep.levelsIntro);
  }

  /// "Start Level 1" — onboarding is done and saved: straight to the levels.
  ///
  /// The PATCH set `onboardingCompleted` on the server, and the router's
  /// onboarding gate reads exactly that field — out of a cache still holding
  /// the `false` it was built with. So the cache is dropped HERE, on the tap,
  /// and not at the save: dropped at the save, the refetch would flip the
  /// gate and carry the learner off to the levels in the middle of Plexa
  /// explaining them. While the refetch is in flight the guard holds the
  /// splash rather than guessing, and the home it lands on is the levels.
  Future<void> startLevels() async {
    if (state.step != OnboardingStep.levelsIntro || state.completed) return;
    _echoUser(kLevelsIntroStart);
    ref.invalidate(preferencesControllerProvider);
    state = state.copyWith(completed: true);
  }

  /// "Try again" after a failed finalise.
  Future<void> retryFinalise() async {
    if (state.isFinalising) return;
    _echoUser('Try again');
    state = state.copyWith(finaliseError: false, finishLater: false);
    await _finalise();
  }

  /// "Finish later" after a failed finish, offered only when the answers
  /// are kept on this phone: the next sign-in here opens at Finishing up.
  void finishLater() {
    if (!state.finaliseError || !state.finaliseKept) return;
    state = state.copyWith(finishLater: true);
  }

  /// Forgets the answers kept on this phone — the under-18 path's way out,
  /// and anyone who would rather start again.
  Future<void> forgetKeptAnswers() => _drafts.clear();

  /// "Leave setup for now" after a failed finalise (the web's words).
  ///
  /// The server-side `onboardingCompleted` stays false, so the setup is still
  /// outstanding and will be asked for again — this only stops the user being
  /// trapped on a screen whose one exit is a call that keeps failing.
  void skipToDashboard() {
    _echoUser('Leave setup for now', badge: 'Skipped');
    state = state.copyWith(completed: true);
  }
}
