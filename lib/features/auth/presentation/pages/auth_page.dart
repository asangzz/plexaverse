import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/string_extensions.dart';
import '../../../../core/links/plexaverse.dart';
import '../../../../core/network/internet_monitor.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/auth_controller.dart';
import '../../application/signup_notice_controller.dart';
import '../../domain/auth_repository.dart';
import '../../domain/signup_notice.dart';
import '../widgets/auth_divider.dart';
import '../widgets/auth_links.dart';
import '../widgets/auth_parts.dart';
import 'reset_password_page.dart';
import '../widgets/auth_welcome.dart';
import '../widgets/consent_block.dart';
import '../widgets/consent_sheet.dart';
import '../widgets/password_strength_bar.dart';
import '../widgets/referral_code_field.dart';

enum _AuthMode { signIn, createAccount }

/// `/login` — sign in and create account on one screen, in the Landing
/// style: LandingSignIn, LandingSignUp, LandingAuthSignInError and
/// LandingAuthStates, and the live web's phone form
/// (`app/login/LoginClient.tsx`), which draws the same boards.
///
/// On black: the Back circle, the Manrope title, the lavender Sign in /
/// Create account tabs, the glass Google pill, the mono "or continue with
/// email" rule, the notice slot, the fields with their icons, and the white
/// pill pinned in a bar at the foot with a hairline above it.
///
/// **The three use cases are not here.** Sign in, create account and the
/// Google hand-off — along with their in-flight flags and the `SessionStore`
/// → `authGateProvider` success tail — live on [AuthController]. What remains
/// is a form: controllers, validation, the shake, the consent decision, and
/// the words for every outcome.
///
/// **What the boards do not draw, kept:** the welcome in front of the form
/// (the boards' Back goes to it), the password strength meter, the referral
/// code, the shake on a refused form, and the Google sign-up's consent
/// sheet. The board for "Use Google for this email" is not built: the server
/// answers a Google-only email exactly as a wrong password (as on the web),
/// so the screen cannot know — the bad-password notice says it instead.
class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage>
    with SingleTickerProviderStateMixin {
  _AuthMode _mode = _AuthMode.signIn;

  /// The signed-out screen has two stages: the welcome, and the email form
  /// behind it. Google signs in straight from the welcome; `Sign in with
  /// Email` is what opens the form.
  ///
  /// A stage rather than a route: the form's controllers, validators and
  /// consent state all live on this State, and pushing a second page would
  /// mean either lifting all of that out or losing what the user had typed
  /// every time they went back.
  bool _emailStage = false;

  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _referralCtrl = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  /// The form's own checks, one per field, as notifiers: each is read by one
  /// field, and `onChanged` clears one on every keystroke — a notifier only
  /// repaints when the value actually changes.
  final ValueNotifier<String?> _nameError = ValueNotifier<String?>(null);
  final ValueNotifier<String?> _emailError = ValueNotifier<String?>(null);
  final ValueNotifier<String?> _passwordError = ValueNotifier<String?>(null);
  final ValueNotifier<String?> _referralError = ValueNotifier<String?>(null);

  /// The one notice the boards draw at a time (LandingAuthStates). Its kind
  /// picks where it goes: "already has an account" under the Email field,
  /// every other one between the rule and the fields.
  final ValueNotifier<AuthNoticeData?> _notice = ValueNotifier<AuthNoticeData?>(
    null,
  );

  /// On whichever notice is showing. A notice may land out of view — a long
  /// sign-up form on a short phone — so it is scrolled into view, the least
  /// scroll that shows it, as the web does.
  final GlobalKey _noticeKey = GlobalKey();

  /// What the user has ticked on the create-account notice.
  ConsentDecision _consent = const ConsentDecision(
    acceptedNotice: false,
    consents: <String, bool>{},
  );

  /// Built in [initState], NOT lazily: the first use on a screen nobody
  /// shook was `dispose()`, and constructing a controller there looks up
  /// `TickerMode` on a deactivated element and throws.
  late final AnimationController _shakeCtrl;

  /// The refused-form shake: one eased ±4px pass that ends where it started.
  /// It is what tells a user who tapped a button that the tap WAS received.
  late final Animation<double> _shakeAnim =
      TweenSequence<double>(<TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0, end: -4),
          weight: 1,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: -4, end: 4),
          weight: 2,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 4, end: -4),
          weight: 2,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: -4, end: 0),
          weight: 1,
        ),
      ]).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeOut));

  /// Owned here so they are disposed; one created in `build` leaks per
  /// rebuild. They open the pages the web's terms line links to.
  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () =>
        openAuthLink(context, ref, plexaverseTermsUrl, 'Terms of Service');
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = _openPrivacy;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _notice.addListener(_revealNotice);
  }

  void _revealNotice() {
    if (_notice.value == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? box = _noticeKey.currentContext;
      if (!mounted || box == null) return;
      final bool still = MediaQuery.disableAnimationsOf(context);
      Scrollable.ensureVisible(
        box,
        duration: still ? Duration.zero : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _referralCtrl.dispose();
    _passwordFocus.dispose();
    _shakeCtrl.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
    _nameError.dispose();
    _emailError.dispose();
    _passwordError.dispose();
    _referralError.dispose();
    _notice.removeListener(_revealNotice);
    _notice.dispose();
    super.dispose();
  }

  bool get _isSignIn => _mode == _AuthMode.signIn;

  /// The one handle onto the three use cases. Read, never watched, from the
  /// callbacks — [build] does the watching, which is also what keeps the
  /// autoDispose controller alive for as long as this screen is on it.
  AuthController get _auth => ref.read(authControllerProvider.notifier);

  void _openPrivacy() =>
      openAuthLink(context, ref, plexaversePrivacyUrl, 'Privacy Notice');

  void _clearErrors() {
    _nameError.value = null;
    _emailError.value = null;
    _passwordError.value = null;
    _referralError.value = null;
    _notice.value = null;
  }

  /// No `setState`: [_Shake] listens to the controller, so driving the
  /// animation is already the repaint.
  void _triggerShake() => _shakeCtrl.forward(from: 0);

  /// Whether the device is definitely offline — the one failure with its
  /// own notice ("Cannot reach Plexaverse."). Anything uncertain is not.
  bool get _offline {
    try {
      return ref.read(internetMonitorProvider).isOffline;
    } on Object {
      return false;
    }
  }

  /// A failed request: offline gets the states board's notice; anything else
  /// the server's words when it sent any, else the generic line.
  AuthNoticeData _failure(String? message) => _offline
      ? AuthNoticeData.offline
      : AuthNoticeData.error(
          message ?? 'Something went wrong. Please try again.',
        );

  Future<void> _submitSignIn() async {
    _clearErrors();
    bool valid = true;
    if (_emailCtrl.text.trim().isEmpty) {
      _emailError.value = 'Email address is required';
      valid = false;
    } else if (!_emailCtrl.text.isValidEmail) {
      _emailError.value = 'Please enter a valid email address';
      valid = false;
    }
    if (_passwordCtrl.text.isEmpty) {
      _passwordError.value = 'Password is required';
      valid = false;
    }
    if (!valid) {
      _triggerShake();
      return;
    }

    final SignInResult result = await _auth.signIn(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
    );
    if (!mounted) return;

    switch (result) {
      case SignInSuccess():
        // Tokens are written and the gate re-resolved before this returns;
        // the router owns what happens next. Nothing for the form to say.
        break;
      case SignInInvalidCredentials():
        _notice.value = AuthNoticeData.badCredentials;
        _triggerShake();
      case SignInNetworkFailure():
        _notice.value = _failure(null);
    }
  }

  Future<void> _submitRegister() async {
    _clearErrors();
    bool valid = true;
    if (_nameCtrl.text.trim().isEmpty) {
      _nameError.value = 'Please enter your full name';
      valid = false;
    }
    if (_emailCtrl.text.trim().isEmpty) {
      _emailError.value = 'Email address is required';
      valid = false;
    } else if (!_emailCtrl.text.isValidEmail) {
      _emailError.value = 'Please enter a valid email address';
      valid = false;
    }
    if (!_passwordCtrl.text.isValidPassword) {
      _passwordError.value = 'Password must be at least 8 characters';
      valid = false;
    }
    if (!valid) {
      _triggerShake();
      return;
    }

    final String referral = _referralCtrl.text.trim();
    final RegisterResult result = await _auth.register(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      // Outside India no box is drawn, so nothing was accepted by a tick:
      // the terms line is the notice there.
      acceptedNotice: _region.noticeRequired && _consent.acceptedNotice,
      // The optional boxes are drawn everywhere, so their answers are sent
      // (an unticked box is a refusal).
      consents: <String, bool>{
        for (final ConsentPurposeOption p in kSignUpPurposes)
          p.purpose: _consent.consents[p.purpose] ?? false,
      },
      isAdult: _consent.isAdult,
      referralCode: referral.isEmpty ? null : referral,
    );
    if (!mounted) return;

    switch (result) {
      case RegisterSuccess():
        break; // see [_submitSignIn]
      case RegisterInvalid(emailTaken: true):
        // The states board's notice under the Email field, with its way on.
        _notice.value = AuthNoticeData.exists;
      case RegisterInvalid(
        :final String? message,
        :final Map<String, String> fieldErrors,
      ):
        _nameError.value = fieldErrors['name'];
        _emailError.value = fieldErrors['email'];
        _passwordError.value = fieldErrors['password'];
        _referralError.value = fieldErrors['referralCode'];
        _notice.value = AuthNoticeData.error(
          message ?? 'Please check your details and try again.',
        );
        _triggerShake();
      case RegisterNetworkFailure(:final String? message):
        // The server's own words when it sent any — "New sign-ups are
        // temporarily paused" is not something to retry.
        _notice.value = _failure(message);
    }
  }

  /// "Sign in instead": keeps the email, switches to sign in and puts the
  /// cursor in the password (the web's `signInInstead`).
  void _signInInstead() {
    _setMode(_AuthMode.signIn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _passwordFocus.requestFocus();
    });
  }

  Future<void> _startGoogle() async {
    _notice.value = null;

    final GoogleResult result = await _auth.startGoogle();
    if (!mounted) return;

    switch (result) {
      case GoogleSignedIn():
        break; // see [_submitSignIn]

      case GoogleConsentRequired():
        // A brand-new data principal. Nothing has been stored about them yet,
        // and nothing will be until they accept the notice.
        await _completeGoogleSignUp(result);

      case GoogleCancelled():
        // LandingAuthStates: backing out is news, not an error.
        _notice.value = AuthNoticeData.cancelled;

      case GoogleAccountExistsWithPassword(:final String message):
        _notice.value = AuthNoticeData.error(message);

      case GoogleFailure(:final String? message):
        _notice.value = _offline
            ? AuthNoticeData.offline
            : AuthNoticeData.error(
                message ?? 'Google sign-in failed. Please try again.',
              );
    }
  }

  /// Shows the notice, then creates the account.
  ///
  /// Outside India there is no "One last thing" (the web's Google sign-up
  /// skips it): the account is created straight away and the server records
  /// ESSENTIAL alone — no optional box was shown, so none is sent.
  Future<void> _completeGoogleSignUp(GoogleConsentRequired step) async {
    SignupNotice region;
    try {
      region = await ref.read(signupNoticeProvider.future);
    } on Object {
      region = SignupNotice.india;
    }
    if (!mounted) return;

    final GoogleResult result;
    if (!region.noticeRequired) {
      result = await _auth.completeGoogleSignUp(
        step: step,
        acceptedNotice: false,
        consents: null,
      );
    } else {
      final ConsentDecision? decision = await ConsentSheet.show(
        context,
        profile: step.profile,
        purposes: step.purposes,
        onOpenPrivacy: _openPrivacy,
      );
      if (!mounted || decision == null) return; // dismissed — nothing written

      result = await _auth.completeGoogleSignUp(
        step: step,
        acceptedNotice: decision.acceptedNotice,
        consents: decision.consents,
      );
    }
    if (!mounted) return;

    switch (result) {
      case GoogleSignedIn():
        break; // see [_submitSignIn]
      case GoogleFailure(:final String? message):
        _notice.value = AuthNoticeData.error(
          message ?? 'Could not create your account.',
        );
      case GoogleResult():
        break;
    }
  }

  /// The sign-up's required boxes — the 18+ declaration and the notice —
  /// both ticked: the web's submit gate, and the server's.
  bool get _boxesTicked =>
      _consent.isAdult && (!_region.noticeRequired || _consent.isComplete);

  /// Where the caller is, for the notice box (CLAUDE.md §12a). India's box
  /// until the read lands, and on a failed read — the server accepts it
  /// everywhere.
  SignupNotice get _region =>
      ref.read(signupNoticeProvider).value ?? SignupNotice.india;

  /// Still `setState`: the mode swaps the whole form — title, fields, the
  /// consent boxes, the bar — so the rebuild IS the screen.
  void _setMode(_AuthMode next) {
    if (_mode == next) return;
    _clearErrors();
    setState(() => _mode = next);
  }

  void _leaveForm() {
    _clearErrors();
    setState(() => _emailStage = false);
  }

  @override
  Widget build(BuildContext context) {
    final bool isSignIn = _isSignIn;

    // Every spinner and every disabled-while-working gate comes from the one
    // controller value, so the welcome and the form always agree about what
    // is in flight.
    final AuthBusy busy = ref.watch(authControllerProvider);
    // Read before the first tap, and rebuilt when it lands: the notice box
    // and the terms line follow where the caller is.
    ref.watch(signupNoticeProvider);
    final bool googleLoading = busy == AuthBusy.google;
    final bool submitting = busy == AuthBusy.credentials;
    final bool anyBusy = busy != AuthBusy.idle;

    if (!_emailStage) {
      return ValueListenableBuilder<AuthNoticeData?>(
        valueListenable: _notice,
        builder: (BuildContext context, AuthNoticeData? notice, Widget? _) =>
            AuthWelcome(
              googleBusy: googleLoading,
              onGoogle: anyBusy ? null : _startGoogle,
              onEmail: () => setState(() => _emailStage = true),
              notice: notice == null
                  ? null
                  : KeyedSubtree(
                      key: _noticeKey,
                      child: AuthNotice(notice: notice),
                    ),
            ),
      );
    }

    final bool canSubmit = !anyBusy && (isSignIn || _boxesTicked);
    final double gap = isSignIn ? 12 : 10;

    return LandingScaffold(
      bottomSafe: true,
      header: AuthBackHeader(onBack: _leaveForm, top: isSignIn ? 16 : 12),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, isSignIn ? 16 : 12, 16, 16),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AuthTitle(isSignIn ? 'Sign in' : 'Create an account'),
                SizedBox(height: gap),
                _ModeTabs(signIn: isSignIn, onChanged: _setMode),
                SizedBox(height: gap),
                // Google only. The web offers exactly two providers — Google
                // and credentials — and LinkedIn is never a sign-in there,
                // only an account you CONNECT once signed in.
                AuthGooglePill(
                  label: isSignIn
                      ? 'Continue with Google'
                      : 'Sign up with Google',
                  minHeight: isSignIn ? 52 : 48,
                  busy: googleLoading,
                  onPressed: anyBusy ? null : _startGoogle,
                ),
                SizedBox(height: gap),
                const AuthDivider(),
                SizedBox(height: gap),
                // The states boards' slot for a notice: after the rule,
                // before the fields. "Already has an account" goes under the
                // Email field instead.
                ValueListenableBuilder<AuthNoticeData?>(
                  valueListenable: _notice,
                  builder:
                      (
                        BuildContext context,
                        AuthNoticeData? notice,
                        Widget? _,
                      ) =>
                          notice == null || notice.kind == AuthNoticeKind.exists
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: EdgeInsets.only(bottom: gap),
                              child: KeyedSubtree(
                                key: _noticeKey,
                                child: AuthNotice(notice: notice),
                              ),
                            ),
                ),
                _Shake(
                  shake: _shakeAnim,
                  child: isSignIn
                      ? _SignInFields(
                          emailCtrl: _emailCtrl,
                          passwordCtrl: _passwordCtrl,
                          passwordFocus: _passwordFocus,
                          emailError: _emailError,
                          passwordError: _passwordError,
                          notice: _notice,
                          onEmailChanged: (_) => _emailError.value = null,
                          onPasswordChanged: (_) => _passwordError.value = null,
                          // The request is in the app; the link it sends
                          // opens the web's set-new-password page.
                          onForgotPassword: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext _) => ResetPasswordPage(
                                initialEmail: _emailCtrl.text,
                              ),
                            ),
                          ),
                        )
                      : _RegisterFields(
                          nameCtrl: _nameCtrl,
                          emailCtrl: _emailCtrl,
                          passwordCtrl: _passwordCtrl,
                          nameError: _nameError,
                          emailError: _emailError,
                          passwordError: _passwordError,
                          notice: _notice,
                          noticeKey: _noticeKey,
                          onSignInInstead: _signInInstead,
                          onNameChanged: (_) => _nameError.value = null,
                          onEmailChanged: (_) => _emailError.value = null,
                          onPasswordChanged: (_) => _passwordError.value = null,
                        ),
                ),
                // LandingAuthStates' signing-in line.
                if (submitting) ...<Widget>[
                  SizedBox(height: gap),
                  Text(
                    'Your details stay as you typed them.',
                    style: LandingType.body(
                      14,
                      height: 1.6,
                      color: LandingColors.ink55,
                    ),
                  ),
                ],
                if (!isSignIn) ...<Widget>[
                  SizedBox(height: gap),
                  ValueListenableBuilder<String?>(
                    valueListenable: _referralError,
                    builder: (BuildContext context, String? error, Widget? _) =>
                        ReferralCodeField(
                          controller: _referralCtrl,
                          errorText: error,
                          onChanged: (_) => _referralError.value = null,
                        ),
                  ),
                  SizedBox(height: gap),
                  // The notice goes ABOVE the button, not below it as fine
                  // print. DPDP s5 wants it before collection.
                  ConsentBlock(
                    compact: true,
                    askAdult: true,
                    noticeRequired: _region.noticeRequired,
                    purposes: kSignUpPurposes,
                    decision: _consent,
                    onOpenPrivacy: _openPrivacy,
                    onChanged: (ConsentDecision d) =>
                        setState(() => _consent = d),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      bottom: ValueListenableBuilder<AuthNoticeData?>(
        valueListenable: _notice,
        builder: (BuildContext context, AuthNoticeData? notice, Widget? _) {
          final String label = submitting
              ? (isSignIn ? 'Signing in' : 'Creating account')
              : notice?.kind == AuthNoticeKind.offline
              ? 'Try again'
              : (isSignIn ? 'Continue' : 'Create account');
          final bool needsBox = !isSignIn && !_boxesTicked;
          // The web's words (LoginClient): two required boxes in India, one
          // (18+) elsewhere.
          final String reason = _region.noticeRequired
              ? 'Tick the two required boxes to create your account.'
              : 'Tick the required box to create your account.';
          return AuthBar(
            padding: isSignIn
                ? const EdgeInsets.fromLTRB(16, 12, 16, 14)
                : const EdgeInsets.fromLTRB(16, 10, 16, 12),
            children: <Widget>[
              AuthPrimaryPill(
                label: label,
                busy: submitting,
                semanticHint: needsBox ? reason : null,
                // Create account stays disabled until the notice is
                // accepted — the web's submit gate, and the server's.
                onPressed: canSubmit
                    ? (isSignIn ? _submitSignIn : _submitRegister)
                    : null,
              ),
              if (!isSignIn)
                _TermsLine(
                  termsTap: _termsTap,
                  privacyTap: _privacyTap,
                  // Outside India this line IS the notice, and names where
                  // content goes (the web's `. ${AI_PROVIDERS_LINE.INTL}`).
                  aiProvidersLine: _region.noticeRequired
                      ? null
                      : _region.aiProvidersLine,
                ),
              if (needsBox)
                ExcludeSemantics(
                  child: Text(
                    reason,
                    textAlign: TextAlign.center,
                    style: LandingType.body(
                      13,
                      height: 1.65,
                      color: LandingColors.ink55,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// Sign in / Create account tabs
// ════════════════════════════════════════════════════════════════════════════

/// The boards' two tabs in one glass-edged track: 4px in, 4px apart, each at
/// least 44px; the chosen one lavender with the lavender ink, 15px bold; the
/// other white/88, 15px semibold.
class _ModeTabs extends StatelessWidget {
  const _ModeTabs({required this.signIn, required this.onChanged});

  final bool signIn;
  final ValueChanged<_AuthMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _Tab(
              label: 'Sign in',
              selected: signIn,
              onTap: () => onChanged(_AuthMode.signIn),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _Tab(
              label: 'Create account',
              selected: !signIn,
              onTap: () => onChanged(_AuthMode.createAccount),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      builder: (BuildContext context, bool pressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: selected ? LandingSurfaces.lavender : null,
          color: selected
              ? null
              : (pressed ? const Color(0x12FFFFFF) : const Color(0x00000000)),
          borderRadius: BorderRadius.circular(999),
        ),
        child: ExcludeSemantics(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: LandingType.body(
              15,
              weight: selected ? FontWeight.w700 : FontWeight.w600,
              height: 1.2,
              color: selected ? LandingColors.lavenderInk : LandingColors.ink88,
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// Field sets
// ════════════════════════════════════════════════════════════════════════════

/// LandingSignIn's fields: Email address and Password, 52px, 10px apart,
/// then "Forgot password?" under the password, right-aligned, 4px up. The
/// errors arrive as listenables so each field subscribes to its own.
class _SignInFields extends StatelessWidget {
  const _SignInFields({
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.passwordFocus,
    required this.emailError,
    required this.passwordError,
    required this.notice,
    required this.onForgotPassword,
    this.onEmailChanged,
    this.onPasswordChanged,
  });

  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final FocusNode passwordFocus;
  final ValueListenable<String?> emailError;
  final ValueListenable<String?> passwordError;
  final ValueListenable<AuthNoticeData?> notice;
  final VoidCallback onForgotPassword;
  final ValueChanged<String>? onEmailChanged;
  final ValueChanged<String>? onPasswordChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ValueListenableBuilder<String?>(
          valueListenable: emailError,
          builder: (BuildContext context, String? error, Widget? _) =>
              AuthField(
                controller: emailCtrl,
                label: 'Email address',
                icon: AuthFieldIcon.email,
                placeholder: 'you@example.com',
                error: error,
                autocorrect: false,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                onChanged: onEmailChanged,
              ),
        ),
        const SizedBox(height: 10),
        ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[passwordError, notice]),
          builder: (BuildContext context, Widget? _) => AuthField(
            controller: passwordCtrl,
            focusNode: passwordFocus,
            label: 'Password',
            icon: AuthFieldIcon.password,
            placeholder: '••••••••',
            obscure: true,
            error: passwordError.value,
            // LandingAuthSignInError: the refused password is edged red; the
            // notice above says why.
            invalid: notice.value?.kind == AuthNoticeKind.badCredentials,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.password],
            onChanged: onPasswordChanged,
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -4),
          child: Align(
            alignment: Alignment.centerRight,
            child: LandingPressable(
              onTap: onForgotPassword,
              semanticLabel: 'Forgot password?',
              builder: (BuildContext context, bool pressed) => ConstrainedBox(
                constraints: const BoxConstraints(minHeight: LandingSize.hit),
                child: Align(
                  widthFactor: 1,
                  child: ExcludeSemantics(
                    child: Text(
                      'Forgot password?',
                      style:
                          LandingType.body(
                            14,
                            weight: FontWeight.w600,
                            height: 1.4,
                            color: pressed
                                ? const Color(0xCCFFFFFF)
                                : LandingColors.white,
                          ).copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: LandingColors.white,
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// LandingSignUp's fields: Full name, Email address and Password, 48px, 8px
/// apart, with the password's strength meter under it (the app's own) and,
/// when the email already has an account, the states board's notice under
/// the Email field with its "Sign in instead".
class _RegisterFields extends StatefulWidget {
  const _RegisterFields({
    required this.nameCtrl,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.nameError,
    required this.emailError,
    required this.passwordError,
    required this.notice,
    required this.noticeKey,
    required this.onSignInInstead,
    this.onNameChanged,
    this.onEmailChanged,
    this.onPasswordChanged,
  });

  final TextEditingController nameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final ValueListenable<String?> nameError;
  final ValueListenable<String?> emailError;
  final ValueListenable<String?> passwordError;
  final ValueListenable<AuthNoticeData?> notice;
  final GlobalKey noticeKey;
  final VoidCallback onSignInInstead;
  final ValueChanged<String>? onNameChanged;
  final ValueChanged<String>? onEmailChanged;
  final ValueChanged<String>? onPasswordChanged;

  @override
  State<_RegisterFields> createState() => _RegisterFieldsState();
}

class _RegisterFieldsState extends State<_RegisterFields> {
  /// Mirrors the password so the strength meter rebuilds live, and only it:
  /// this changes on every keystroke of the longest field on the screen.
  late final ValueNotifier<String> _passwordText;

  @override
  void initState() {
    super.initState();
    _passwordText = ValueNotifier<String>(widget.passwordCtrl.text);
    widget.passwordCtrl.addListener(_onPasswordChanged);
  }

  @override
  void dispose() {
    widget.passwordCtrl.removeListener(_onPasswordChanged);
    _passwordText.dispose();
    super.dispose();
  }

  void _onPasswordChanged() => _passwordText.value = widget.passwordCtrl.text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ValueListenableBuilder<String?>(
          valueListenable: widget.nameError,
          builder: (BuildContext context, String? error, Widget? _) =>
              AuthField(
                controller: widget.nameCtrl,
                label: 'Full name',
                icon: AuthFieldIcon.name,
                compact: true,
                placeholder: 'John Doe',
                error: error,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.name],
                onChanged: widget.onNameChanged,
              ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<String?>(
          valueListenable: widget.emailError,
          builder: (BuildContext context, String? error, Widget? _) =>
              AuthField(
                controller: widget.emailCtrl,
                label: 'Email address',
                icon: AuthFieldIcon.email,
                compact: true,
                placeholder: 'you@example.com',
                error: error,
                autocorrect: false,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                onChanged: widget.onEmailChanged,
              ),
        ),
        ValueListenableBuilder<AuthNoticeData?>(
          valueListenable: widget.notice,
          builder: (BuildContext context, AuthNoticeData? notice, Widget? _) =>
              notice?.kind != AuthNoticeKind.exists
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: KeyedSubtree(
                    key: widget.noticeKey,
                    child: AuthNotice(
                      notice: notice!,
                      action: AuthPrimaryPill(
                        label: 'Sign in instead',
                        minHeight: 50,
                        onPressed: widget.onSignInInstead,
                      ),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<String?>(
          valueListenable: widget.passwordError,
          builder: (BuildContext context, String? error, Widget? _) =>
              AuthField(
                controller: widget.passwordCtrl,
                label: 'Password',
                icon: AuthFieldIcon.password,
                compact: true,
                placeholder: 'At least 8 characters',
                obscure: true,
                error: error,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.newPassword],
                onChanged: (String v) {
                  widget.onPasswordChanged?.call(v);
                  _passwordText.value = v;
                },
              ),
        ),
        ValueListenableBuilder<String>(
          valueListenable: _passwordText,
          builder: (BuildContext context, String password, Widget? _) =>
              PasswordStrengthBar(password: password),
        ),
      ],
    );
  }
}

/// Wraps a field set in the refused-form shake. Still when the system asks
/// for less motion.
class _Shake extends StatelessWidget {
  const _Shake({required this.shake, required this.child});

  final Animation<double> shake;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: shake,
      builder: (BuildContext context, Widget? built) =>
          Transform.translate(offset: Offset(shake.value, 0), child: built),
      child: child,
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// Terms — create account only
// ════════════════════════════════════════════════════════════════════════════

/// The terms line under the bar's pill (LandingSignUp; sized as the live
/// web draws it on phones — 12px / 1.6, white/55, its links white/55 and
/// underlined). It records nothing: the boxes above are the consent.
class _TermsLine extends StatelessWidget {
  const _TermsLine({
    required this.termsTap,
    required this.privacyTap,
    this.aiProvidersLine,
  });

  final TapGestureRecognizer termsTap;
  final TapGestureRecognizer privacyTap;

  /// Outside India: appended after the links, as the web does.
  final String? aiProvidersLine;

  @override
  Widget build(BuildContext context) {
    final TextStyle base = LandingType.body(
      12,
      height: 1.6,
      color: LandingColors.ink55,
    );
    final TextStyle link = base.copyWith(
      decoration: TextDecoration.underline,
      decorationColor: LandingColors.ink55,
    );

    return Text.rich(
      TextSpan(
        text: 'By creating an account, you agree to our ',
        style: base,
        children: <InlineSpan>[
          TextSpan(text: 'Terms of Service', style: link, recognizer: termsTap),
          const TextSpan(text: ' and '),
          TextSpan(text: 'Privacy Policy', style: link, recognizer: privacyTap),
          TextSpan(text: aiProvidersLine == null ? '.' : '. $aiProvidersLine'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
