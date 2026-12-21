import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/onboarding/application/onboarding_chat_controller.dart';
import 'package:plexaverse/features/onboarding/domain/onboarding_repository.dart';
import 'package:plexaverse/features/onboarding/presentation/pages/onboarding_chat_page.dart';
import 'package:plexaverse/features/onboarding/presentation/widgets/chat_lane.dart';
import 'package:plexaverse/features/onboarding/presentation/widgets/onboarding_progress.dart';
import 'package:plexaverse/features/pricing/domain/billing_state.dart';

/// The onboarding chat in the landing look (LandingOnb*, 30 Nov 2026): the
/// header's seven parts, the current question drawn as the page's heading,
/// and the steps whose control the boards redrew.
void main() {
  group('the header’s seven parts', () {
    test('each part’s percent is round(part / 7 × 100)', () {
      expect(
        <int>[
          for (int p = 1; p <= kOnboardingParts; p++)
            OnboardingProgressPart(p, '').percent,
        ],
        <int>[14, 29, 43, 57, 71, 86, 100],
      );
    });

    test('the steps carry the web’s names and parts', () {
      expect(onboardingProgress(OnboardingStep.welcome).label, 'Welcome');
      expect(onboardingProgress(OnboardingStep.connect).percent, 29);
      expect(
        onboardingProgress(OnboardingStep.billingState).label,
        'Your State',
      );
      expect(onboardingProgress(OnboardingStep.billingState).percent, 43);
      expect(onboardingProgress(OnboardingStep.plan).label, 'Your plan');
      expect(
        onboardingProgress(OnboardingStep.cvUpload).label,
        'Profile import',
      );
      expect(onboardingProgress(OnboardingStep.styleWrite).percent, 86);
      expect(onboardingProgress(OnboardingStep.finish).label, 'Finishing up');
      expect(onboardingProgress(OnboardingStep.finish).percent, 100);
    });

    test('along either path the bar never moves back', () {
      const List<OnboardingStep> personal = <OnboardingStep>[
        OnboardingStep.welcome,
        OnboardingStep.brand,
        OnboardingStep.connect,
        OnboardingStep.billingState,
        OnboardingStep.plan,
        OnboardingStep.cvUpload,
        OnboardingStep.currentRole,
        OnboardingStep.styleWrite,
        OnboardingStep.styleScreenshots,
        OnboardingStep.discover,
        OnboardingStep.finish,
        OnboardingStep.levelsIntro,
      ];
      const List<OnboardingStep> company = <OnboardingStep>[
        OnboardingStep.connect,
        OnboardingStep.plan,
        OnboardingStep.companyPage,
        OnboardingStep.companyLogo,
        OnboardingStep.posterStyle,
        OnboardingStep.companyDoc,
        OnboardingStep.companyDetails,
        OnboardingStep.styleWrite,
        OnboardingStep.finish,
      ];
      for (final List<OnboardingStep> path in <List<OnboardingStep>>[
        personal,
        company,
      ]) {
        for (int i = 1; i < path.length; i++) {
          expect(
            onboardingProgress(path[i]).part,
            greaterThanOrEqualTo(onboardingProgress(path[i - 1]).part),
            reason: '${path[i - 1]} → ${path[i]}',
          );
        }
      }
    });
  });

  group('splitAsk', () {
    test('splits at the first sentence and loses nothing', () {
      const String line =
          'Hey Asang — I’m Plexa. A few questions, then I write and publish '
          'your LinkedIn posts. Ready?';
      final ({String title, String? detail}) s = splitAsk(line);
      expect(s.title, 'Hey Asang — I’m Plexa.');
      expect('${s.title} ${s.detail}', line);
    });

    test('a single sentence is all title', () {
      expect(splitAsk('Which page do you want to grow?').detail, isNull);
    });

    test('the GST State question keeps its words, word for word', () {
      final ({String title, String? detail}) s = splitAsk(
        OnboardingChatController.billingStateAsk,
      );
      expect(s.title, kBillingStateQuestion);
      expect(s.detail, kBillingStateReason);
    });
  });

  Future<ProviderContainer> pump(
    WidgetTester tester,
    OnboardingChatState state,
  ) async {
    tester.view.physicalSize = const Size(1170, 4000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final ProviderContainer container = ProviderContainer(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        onboardingChatControllerProvider.overrideWith(() => _At(state)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: OnboardingChatBody())),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return container;
  }

  const ChatMessage cvAsk = ChatMessage(
    id: 'b1',
    role: ChatRole.bot,
    text:
        'Your LinkedIn PDF (or your CV) gives me your headline, skills and '
        'experience — so the posts sound like you.',
  );
  const ChatMessage cvHow = ChatMessage(
    id: 'b2',
    role: ChatRole.bot,
    text: 'On LinkedIn: your profile → “More” → “Save to PDF”.',
  );

  testWidgets('the question is the page’s heading, its second line the '
      'paragraph under it — each said once', (WidgetTester tester) async {
    await pump(
      tester,
      const OnboardingChatState(
        step: OnboardingStep.cvUpload,
        hasUserSent: true,
        messages: <ChatMessage>[cvAsk, cvHow],
      ),
    );
    expect(find.byType(OnboardingAsk), findsOneWidget);
    expect(find.text(cvAsk.text), findsOneWidget);
    expect(find.text(cvHow.text), findsOneWidget);
    expect(find.byType(ChatMessageRow), findsNothing);
    expect(
      find.ancestor(
        of: find.text(cvAsk.text),
        matching: find.byWidgetPredicate(
          (Widget w) => w is Semantics && w.properties.header == true,
        ),
      ),
      findsOneWidget,
    );
    // The phone board's picker, not a drop area.
    expect(find.text('Choose your LinkedIn PDF (or your CV)'), findsOneWidget);
    expect(find.text('Skip for now'), findsOneWidget);
  });

  testWidgets('an earlier step’s line stays a bubble', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      const OnboardingChatState(
        step: OnboardingStep.currentRole,
        hasUserSent: true,
        messages: <ChatMessage>[
          cvAsk,
          ChatMessage(id: 'u1', role: ChatRole.user, text: 'Skip for now'),
          ChatMessage(
            id: 'b3',
            role: ChatRole.bot,
            text: 'What’s your current role? It sets the plan I build for you.',
          ),
        ],
      ),
    );
    expect(find.text('What’s your current role?'), findsOneWidget);
    expect(find.text('It sets the plan I build for you.'), findsOneWidget);
    // The profile question is history now: a bubble.
    expect(find.byType(ChatMessageRow), findsNWidgets(2));
    for (final String role in kCommonRoles) {
      expect(find.text(role), findsOneWidget);
    }
    expect(find.text('Other…'), findsOneWidget);
  });

  testWidgets('the LinkedIn step says what LinkedIn will ask, with no '
      '"I\'ll connect later" before a failed attempt', (
    WidgetTester tester,
  ) async {
    const ChatMessage ask = ChatMessage(
      id: 'b1',
      role: ChatRole.bot,
      text: 'I’ll publish on your behalf and learn from your existing posts.',
    );
    await pump(
      tester,
      const OnboardingChatState(
        step: OnboardingStep.connect,
        hasUserSent: true,
        messages: <ChatMessage>[ask],
      ),
    );
    expect(find.text('LinkedIn will ask you to allow'), findsOneWidget);
    expect(find.text('Your name and photo'), findsOneWidget);
    expect(find.text('Your email address'), findsOneWidget);
    expect(find.text('Posting on your behalf'), findsOneWidget);
    expect(find.text('Connect LinkedIn'), findsOneWidget);
    expect(find.text("I'll connect later"), findsNothing);
  });

  testWidgets('after a failed connect, "I\'ll connect later" is offered', (
    WidgetTester tester,
  ) async {
    const ChatMessage ask = ChatMessage(
      id: 'b1',
      role: ChatRole.bot,
      text: 'I’ll publish on your behalf and learn from your existing posts.',
    );
    await pump(
      tester,
      const OnboardingChatState(
        step: OnboardingStep.connect,
        hasUserSent: true,
        connectFailed: true,
        messages: <ChatMessage>[ask],
      ),
    );
    expect(find.text("I'll connect later"), findsOneWidget);
  });

  testWidgets('a failed save is a card with the way on and the way out', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pump(
      tester,
      const OnboardingChatState(
        step: OnboardingStep.finish,
        hasUserSent: true,
        finaliseError: true,
        messages: <ChatMessage>[
          ChatMessage(
            id: 'b1',
            role: ChatRole.bot,
            text:
                'I hit a snag saving your setup. Try again, or head to your '
                'dashboard and finish later.',
          ),
        ],
      ),
    );
    expect(find.text('I couldn’t save your setup.'), findsOneWidget);
    expect(find.text('Not saved yet'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Leave setup for now'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(container.read(onboardingChatControllerProvider).completed, isTrue);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a failed save kept on this phone offers Finish later', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pump(
      tester,
      const OnboardingChatState(
        step: OnboardingStep.finish,
        hasUserSent: true,
        finaliseError: true,
        finaliseKept: true,
        finaliseFailureKind: FinishFailureKind.noAnswer,
      ),
    );
    expect(
      find.text(
        'Our server did not answer. Every answer you gave is kept on this '
        'device.',
      ),
      findsOneWidget,
    );
    expect(find.text('Leave setup for now'), findsNothing);
    await tester.tap(find.text('Finish later'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      container.read(onboardingChatControllerProvider).finishLater,
      isTrue,
    );
    expect(find.text('Saved for later.'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
    expect(find.text('Try again now'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a way back in draws Done so far and the divider', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      const OnboardingChatState(
        step: OnboardingStep.cvUpload,
        resumeDone: <String>[
          '18 or older · confirmed',
          'LinkedIn · connected as Riya Kapoor',
        ],
      ),
    );
    expect(find.text('Done so far'), findsOneWidget);
    expect(find.text('LinkedIn · connected as Riya Kapoor'), findsOneWidget);
    expect(find.text('Welcome back · signed in again'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('finishing up says what is being prepared', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      const OnboardingChatState(
        step: OnboardingStep.finish,
        hasUserSent: true,
        isFinalising: true,
        messages: <ChatMessage>[
          ChatMessage(
            id: 'b1',
            role: ChatRole.bot,
            text: 'That’s everything, there. Building your roadmap now…',
          ),
        ],
      ),
    );
    expect(find.text('What I’m preparing'), findsOneWidget);
    expect(find.text('Your roadmap'), findsOneWidget);
    expect(find.text('Setting things up…'), findsOneWidget);
    // Finishing up draws its line bare: no "Plexa" over it.
    expect(find.text('Plexa'), findsNothing);
  });

  testWidgets('under 18, deleted: "Your account is deleted." over everything', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      const OnboardingChatState(
        step: OnboardingStep.adult,
        under18: true,
        accountDeleted: true,
        hasUserSent: true,
      ),
    );
    expect(find.text('Your account is deleted.'), findsOneWidget);
    expect(find.text('Go to plexaverse.com'), findsOneWidget);
    // The chat's header and panel belong to an account that is gone.
    expect(find.text('Your age'), findsNothing);
    expect(find.text('Delete my account and data'), findsNothing);
  });
}

class _At extends OnboardingChatController {
  _At(this.initial);

  final OnboardingChatState initial;

  @override
  OnboardingChatState build() => initial;
}
