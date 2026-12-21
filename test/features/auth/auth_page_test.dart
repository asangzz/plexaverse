import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/network/internet_monitor.dart';
import 'package:plexaverse/features/auth/data/auth_repository_providers.dart';
import 'package:plexaverse/features/auth/data/signup_notice_repository.dart';
import 'package:plexaverse/features/auth/domain/auth_repository.dart';
import 'package:plexaverse/features/auth/domain/signup_notice.dart';
import 'package:plexaverse/features/auth/presentation/pages/auth_page.dart';
import 'package:plexaverse/features/auth/presentation/widgets/auth_parts.dart';
import 'package:plexaverse/features/auth/presentation/widgets/consent_block.dart';
import 'package:plexaverse/features/auth/presentation/widgets/consent_sheet.dart';

/// The sign-in screen in the Landing style (LandingSignIn, LandingSignUp,
/// LandingAuthSignInError, LandingAuthStates): the boards' words, the notice
/// each outcome draws, and the gate on Create account.
class _Repo implements AuthRepository {
  SignInResult signInResult = const SignInInvalidCredentials();
  RegisterResult registerResult = const RegisterNetworkFailure();
  GoogleResult googleResult = const GoogleCancelled();
  int registerCalls = 0;
  bool? lastIsAdult;
  bool? lastAccepted;
  Map<String, bool>? lastConsents;
  int completeCalls = 0;
  bool? lastCompleteAccepted;
  Map<String, bool>? lastCompleteConsents;

  @override
  Future<SignInResult> signIn({
    required String email,
    required String password,
  }) async => signInResult;

  @override
  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
    required bool acceptedNotice,
    required String noticeVersion,
    Map<String, bool> consents = const <String, bool>{},
    bool isAdult = false,
    String? referralCode,
  }) async {
    registerCalls++;
    lastIsAdult = isAdult;
    lastAccepted = acceptedNotice;
    lastConsents = consents;
    return registerResult;
  }

  @override
  Future<GoogleResult> signInWithGoogle() async => googleResult;

  @override
  Future<GoogleResult> completeGoogleSignUp({
    required String signupTicket,
    required String noticeVersion,
    required bool acceptedNotice,
    Map<String, bool>? consents = const <String, bool>{},
    String? referralCode,
  }) async {
    completeCalls++;
    lastCompleteAccepted = acceptedNotice;
    lastCompleteConsents = consents;
    return const GoogleFailure();
  }

  @override
  Future<GoogleLinkStatus?> googleLinkStatus() async => null;

  @override
  Future<GoogleLinkResult> linkGoogle() => throw UnimplementedError();

  @override
  Future<GoogleLinkResult> unlinkGoogle() => throw UnimplementedError();

  @override
  Future<void> signOut() async {}
}

class _Monitor extends InternetMonitor {
  _Monitor(this.status);
  final InternetStatus status;

  @override
  InternetStatus build() => status;
}

Future<_Repo> _pump(
  WidgetTester tester, {
  InternetStatus internet = InternetStatus.online,
  _Repo? repo,
  SignupNotice notice = SignupNotice.india,
}) async {
  tester.view.physicalSize = const Size(390, 900) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final _Repo r = repo ?? _Repo();
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        authRepositoryProvider.overrideWithValue(r),
        signupNoticeRepositoryProvider.overrideWithValue(
          FakeSignupNoticeRepository(notice),
        ),
        internetMonitorProvider.overrideWith(() => _Monitor(internet)),
      ],
      child: const MaterialApp(home: AuthPage()),
    ),
  );
  await tester.pump();
  return r;
}

Future<void> _openForm(WidgetTester tester) async {
  await tester.tap(find.text('Sign in with Email'));
  await tester.pump();
}

Future<void> _fill(WidgetTester tester, String label, String text) async {
  await tester.enterText(
    find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(AuthField)),
      matching: find.byType(TextField),
    ),
    text,
  );
}

void main() {
  testWidgets('the welcome offers the two ways in', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.text('Sign in with Email'), findsOneWidget);
    expect(find.textContaining('LinkedIn brand'), findsOneWidget);
  });

  testWidgets('the sign-in form draws the board', (WidgetTester tester) async {
    await _pump(tester);
    await _openForm(tester);

    expect(find.text('Sign in'), findsWidgets); // the title and its tab
    expect(find.text('Create account'), findsOneWidget); // the other tab
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('or continue with email'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('a refused password says so, with the Google hint', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await _openForm(tester);
    await _fill(tester, 'Email address', 'riya@example.com');
    await _fill(tester, 'Password', 'wrong-password');
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('That email or password is not right.'), findsOneWidget);
    expect(
      find.text('Check them and try again, or reset your password.'),
      findsOneWidget,
    );
    expect(
      find.text('Signed up with Google? Use Continue with Google.'),
      findsOneWidget,
    );
  });

  testWidgets('offline, the notice says so and the button reads Try again', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo()..signInResult = const SignInNetworkFailure();
    await _pump(tester, internet: InternetStatus.offline, repo: repo);
    await _openForm(tester);
    await _fill(tester, 'Email address', 'riya@example.com');
    await _fill(tester, 'Password', 'password123');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.text('Cannot reach Plexaverse.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('Create account waits for the two required boxes', (
    WidgetTester tester,
  ) async {
    final _Repo repo = await _pump(tester);
    await _openForm(tester);
    await tester.tap(find.text('Create account'));
    await tester.pump();

    // The notice line, word for word.
    expect(find.text(kNoticeLabel, findRichText: true), findsOneWidget);
    expect(find.text(kConsentSettingsLine), findsOneWidget);
    expect(find.text(kAdultLabel, findRichText: true), findsNothing);
    expect(
      find.text('$kAdultLabel $kAdultReason', findRichText: true),
      findsOneWidget,
    );
    const String reason = 'Tick the two required boxes to create your account.';
    expect(find.text(reason), findsOneWidget);

    await _fill(tester, 'Full name', 'Riya Kapoor');
    await _fill(tester, 'Email address', 'riya@example.com');
    await _fill(tester, 'Password', 'password123');
    // Create account in the bar (the tab says it too).
    await tester.tap(find.text('Create account').last);
    await tester.pump();
    expect(repo.registerCalls, 0);

    await tester.ensureVisible(find.text(kNoticeLabel, findRichText: true));
    await tester.tap(find.text(kNoticeLabel, findRichText: true));
    await tester.pump();
    // The notice alone is not enough: the 18+ box is required too.
    expect(find.text(reason), findsOneWidget);
    await tester.tap(
      find.text('$kAdultLabel $kAdultReason', findRichText: true),
    );
    await tester.pump();
    expect(find.text(reason), findsNothing);

    await tester.ensureVisible(find.text('Create account').last);
    await tester.tap(find.text('Create account').last);
    await tester.pump();
    expect(repo.registerCalls, 1);
    expect(repo.lastIsAdult, isTrue);
  });

  testWidgets('an email with an account offers Sign in instead', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo()
      ..registerResult = const RegisterInvalid(
        message: 'An account with this email already exists',
        emailTaken: true,
      );
    await _pump(tester, repo: repo);
    await _openForm(tester);
    await tester.tap(find.text('Create account'));
    await tester.pump();
    await _fill(tester, 'Full name', 'Riya Kapoor');
    await _fill(tester, 'Email address', 'riya@example.com');
    await _fill(tester, 'Password', 'password123');
    await tester.ensureVisible(find.text(kNoticeLabel, findRichText: true));
    await tester.tap(find.text(kNoticeLabel, findRichText: true));
    await tester.pump();
    final Finder adult = find.text(
      '$kAdultLabel $kAdultReason',
      findRichText: true,
    );
    await tester.ensureVisible(adult);
    await tester.tap(adult);
    await tester.pump();
    await tester.ensureVisible(find.text('Create account').last);
    await tester.tap(find.text('Create account').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(repo.registerCalls, 1);
    expect(find.text('This email already has an account.'), findsOneWidget);
    expect(find.text('Sign in with it, or use another email.'), findsOneWidget);

    await tester.tap(find.text('Sign in instead'));
    await tester.pump();
    await tester.pump();
    // Back on sign in, the email kept.
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('riya@example.com'), findsOneWidget);
  });

  testWidgets('a cancelled Google sign-in says nothing was created', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Sign in with Google'));
    await tester.pump();

    expect(
      find.text('Google sign-in was cancelled. Nothing was created.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'the Google sign-up sheet names the account and gates on the box',
    (WidgetTester tester) async {
      ConsentDecision? decision;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () async {
                  decision = await ConsentSheet.show(
                    context,
                    profile: const GoogleProfile(
                      email: 'riya@example.com',
                      name: 'Riya Kapoor',
                    ),
                    purposes: const <ConsentPurposeOption>[
                      ConsentPurposeOption(
                        purpose: 'marketing',
                        label: 'Send me product updates and tips.',
                        required_: false,
                      ),
                    ],
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('One last thing'), findsOneWidget);
      expect(
        find.text(
          'You signed in with Google as Riya Kapoor (riya@example.com). '
          'Before we create your account:',
        ),
        findsOneWidget,
      );
      expect(find.text('Your consent'), findsOneWidget);
      expect(find.text('Optional'), findsOneWidget);
      expect(find.text('Tick the required box to continue.'), findsOneWidget);

      await tester.tap(find.text('Create my account'));
      await tester.pumpAndSettle();
      expect(find.text('One last thing'), findsOneWidget); // still open

      await tester.tap(find.text(kNoticeLabel, findRichText: true));
      await tester.pump();
      await tester.tap(find.text('Create my account'));
      await tester.pumpAndSettle();
      expect(decision?.acceptedNotice, isTrue);
      expect(decision?.consents['marketing'] ?? false, isFalse);
    },
  );

  group('outside India (signup-notice: noticeRequired false)', () {
    const SignupNotice intl = SignupNotice(
      privacyRegion: 'INTL',
      noticeRequired: false,
      aiProvidersLine: kAiProvidersLineIntl,
    );

    testWidgets('no notice box; the terms line is the notice', (
      WidgetTester tester,
    ) async {
      final _Repo repo = await _pump(tester, notice: intl);
      await _openForm(tester);
      await tester.tap(find.text('Create account'));
      await tester.pump();

      expect(find.text(kNoticeLabel, findRichText: true), findsNothing);
      expect(
        find.text(
          'By creating an account, you agree to our Terms of Service and '
          'Privacy Policy. $kAiProvidersLineIntl',
          findRichText: true,
        ),
        findsOneWidget,
      );
      const String reason = 'Tick the required box to create your account.';
      expect(find.text(reason), findsOneWidget);
      // The optional boxes are drawn everywhere, never ticked.
      expect(
        find.text(
          'Optional — read my existing LinkedIn posts so drafts sound like me.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Optional — send me product updates and tips.'),
        findsOneWidget,
      );

      await _fill(tester, 'Full name', 'Riya Kapoor');
      await _fill(tester, 'Email address', 'riya@example.com');
      await _fill(tester, 'Password', 'password123');
      final Finder adult = find.text(
        '$kAdultLabel $kAdultReason',
        findRichText: true,
      );
      await tester.ensureVisible(adult);
      await tester.tap(adult);
      await tester.pump();
      expect(find.text(reason), findsNothing);

      await tester.ensureVisible(find.text('Create account').last);
      await tester.tap(find.text('Create account').last);
      await tester.pump();
      expect(repo.registerCalls, 1);
      expect(repo.lastAccepted, isFalse);
      expect(repo.lastIsAdult, isTrue);
      expect(repo.lastConsents, <String, bool>{
        'style_learning': false,
        'marketing': false,
      });
    });

    testWidgets('Google sign-up skips "One last thing" and sends no consents', (
      WidgetTester tester,
    ) async {
      final _Repo repo = _Repo()
        ..googleResult = const GoogleConsentRequired(
          signupTicket: 't',
          noticeVersion: 'v',
          profile: GoogleProfile(email: 'riya@example.com'),
          purposes: <ConsentPurposeOption>[],
        );
      await _pump(tester, notice: intl, repo: repo);
      await tester.tap(find.text('Sign in with Google'));
      await tester.pumpAndSettle();

      expect(find.text('One last thing'), findsNothing);
      expect(repo.completeCalls, 1);
      expect(repo.lastCompleteAccepted, isFalse);
      expect(repo.lastCompleteConsents, isNull);
    });
  });

  testWidgets('in India the Google sign-up still asks "One last thing"', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo()
      ..googleResult = const GoogleConsentRequired(
        signupTicket: 't',
        noticeVersion: 'v',
        profile: GoogleProfile(email: 'riya@example.com'),
        purposes: <ConsentPurposeOption>[],
      );
    await _pump(tester, repo: repo);
    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();

    expect(find.text('One last thing'), findsOneWidget);
    expect(repo.completeCalls, 0);
  });
}
