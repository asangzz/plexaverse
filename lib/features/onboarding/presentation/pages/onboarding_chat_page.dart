import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/plexaverse.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../auth/application/sign_out_controller.dart';
import '../../../contest/domain/levels_words.dart';
import '../../../pricing/application/billing_state_controller.dart';
import '../../../pricing/domain/billing_state.dart';
import '../../../settings/application/settings_controllers.dart';
import '../../../settings/domain/settings_entities.dart';
import '../../../settings/presentation/widgets/gstin_section.dart';
import '../../application/onboarding_chat_controller.dart';
import '../../application/onboarding_controller.dart';
import '../../domain/onboarding_repository.dart';
import '../widgets/adult_panel.dart';
import '../widgets/billing_state_panel.dart';
import '../widgets/chat_lane.dart';
import '../widgets/onboarding_chrome.dart';
import '../widgets/onboarding_glyphs.dart';
import '../widgets/onboarding_progress.dart';
import '../widgets/plan_panel.dart';
import '../widgets/reply_lane.dart';
import '../widgets/role_picker.dart';
import '../../../discover/presentation/widgets/discover_onboarding_panel.dart';
import '../widgets/step_panels.dart';
import '../widgets/tone_panel.dart';
import '../widgets/under18_delete.dart';
import '../widgets/upload_panels.dart';

/// The onboarding chat — header, thread and band — the conversational setup
/// every new account goes through, in the landing look of the phone boards
/// (LandingOnb*). The web counterpart is
/// `components/onboarding/OnboardingChat.tsx`.
///
/// It has no page of its own: `PlexaJourneyPage` runs it under the mascot, at
/// `/onboarding` and at `/plexa`, as the web's `PlexaJourney` does. `lead` and
/// [showBotAvatar] are that page's hooks — the web's props of the same names.
///
/// ## The question is the page's heading
///
/// The current step's question — Plexa's line that opened it — is drawn as
/// the page's heading with the rest of the line under it; every earlier line
/// is a bubble. Which line that is comes from the same words the controller
/// says ([_askLines]), so nothing in the conversation is stored twice.
///
/// ## The two lanes
///
/// A step is answered either with a tap, or with a picker or a form, and the
/// control lives in a different place for each. A tap-answer is drawn in the
/// USER's lane at the foot of the thread, as the message it is about to
/// become; a panel is pinned in the bottom band. Panels never go inline: a
/// tall form at the end of a scrolling thread gets its submit button
/// auto-scrolled into view and its first field pushed off the top.
class OnboardingChatBody extends ConsumerStatefulWidget {
  const OnboardingChatBody({
    this.lead,
    this.showBotAvatar = true,
    this.onCompleted,
    super.key,
  });

  /// Placed at the start of the header. `/plexa` puts an empty, measured box
  /// here and flies the mascot into it.
  final Widget? lead;

  /// Plexa's avatar beside her messages. Off when the mascot is on screen.
  final bool showBotAvatar;

  /// Called once the chat has finished, after the onboarding gate has been
  /// released. `/onboarding` leaves this null: releasing the gate is what moves
  /// it on. Anywhere else the gate does not apply, so the host has to leave by
  /// itself.
  final VoidCallback? onCompleted;

  @override
  ConsumerState<OnboardingChatBody> createState() => _OnboardingChatBodyState();
}

class _OnboardingChatBodyState extends ConsumerState<OnboardingChatBody> {
  final ScrollController _thread = ScrollController();

  /// Where the current step's lines start: its question is looked for from
  /// here on, so a question said on an earlier visit is never promoted.
  int _stepStart = 0;

  @override
  void dispose() {
    _thread.dispose();
    super.dispose();
  }

  /// Keeps the newest line in view.
  ///
  /// Post-frame because the line that triggered this has not been laid out yet,
  /// so `maxScrollExtent` is still the old one.
  void _pinToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_thread.hasClients) return;
      final double end = _thread.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _thread.jumpTo(end);
      } else {
        _thread.animateTo(
          end,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _confirmLogout() async {
    // The web's escape hatch — `window.confirm('Log out of Plexaverse?')`. It
    // is the only practical way to switch accounts on a phone, where clearing
    // a session by hand is not an option.
    final bool confirmed = await showLandingConfirm(
      context,
      title: 'Log out of Plexaverse?',
      description:
          "Your answers so far aren't saved yet — you'll start setup again "
          'next time you sign in.',
      cancelLabel: 'Stay',
      confirmLabel: 'Log out',
    );
    if (!confirmed || !mounted) return;
    // Only "Finish later" keeps the answers for the next sign-in; any other
    // way out leaves nothing of them on this phone (the web's handleLogout).
    await _controller.forgetKeptAnswers();
    if (!mounted) return;
    await ref.read(signOutControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingChatState chat = ref.watch(
      onboardingChatControllerProvider,
    );
    // The user's face beside their lines: the account's photo, else its
    // initials, else the person glyph while it is read.
    final AccountIdentity? me = ref
        .watch(accountSnapshotProvider)
        .whenOrNull(data: (AccountSnapshot a) => a.user);
    final Widget face = OnboardingUserFace(url: me?.avatarUrl, name: me?.name);

    ref.listen<OnboardingChatState>(onboardingChatControllerProvider, (
      OnboardingChatState? previous,
      OnboardingChatState next,
    ) {
      if (previous != null && previous.step != next.step) {
        _stepStart = previous.messages.length;
      }
      if (previous?.messages.length != next.messages.length ||
          previous?.isBotTyping != next.isBotTyping ||
          previous?.step != next.step) {
        _pinToEnd();
      }
      // Handing over is declarative: completing flips the gate the router
      // listens to and the redirect fires. No `context.go` here — a page that
      // navigates itself is how two sources of truth for "where am I" start.
      if (next.completed && previous?.completed != true) {
        ref.read(onboardingControllerProvider.notifier).complete();
        widget.onCompleted?.call();
      }
    });

    final bool panel = _isPanel(chat);
    final Widget? reply = panel ? null : _replyControl(chat, face);

    return ColoredBox(
      color: LandingColors.black,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) => Column(
          children: <Widget>[
            // Deleted: over everything, header included — the chat behind
            // belongs to an account that is gone.
            if (!chat.accountDeleted)
              OnboardingHeader(
                lead: widget.lead,
                progress: onboardingProgress(chat.step),
                onLogout: _confirmLogout,
              ),
            if (chat.accountDeleted)
              Expanded(
                // The web signs out to its landing; the app's signed-out
                // start is its own.
                child: SafeArea(
                  bottom: false,
                  child: AccountDeletedScreen(
                    onLeave: () =>
                        ref.read(signOutControllerProvider.notifier).signOut(),
                  ),
                ),
              )
            else if (chat.finishLater)
              Expanded(
                child: FinishLaterScreen(
                  onLogout: () =>
                      ref.read(signOutControllerProvider.notifier).signOut(),
                  onRetry: () => _controller.retryFinalise(),
                ),
              )
            else
              Expanded(
                child: _Thread(
                  controller: _thread,
                  chat: chat,
                  stepStart: _stepStart,
                  showBotAvatar: widget.showBotAvatar,
                  face: face,
                  reply: reply,
                ),
              ),
            if (panel && !chat.finishLater && !chat.accountDeleted)
              OnboardingBand(
                screenHeight: constraints.maxHeight,
                tall: chat.step == OnboardingStep.plan,
                child: _panelControl(chat),
              ),
          ],
        ),
      ),
    );
  }

  OnboardingChatController get _controller =>
      ref.read(onboardingChatControllerProvider.notifier);

  /// Finishing up is a panel even when the save failed (its card); every
  /// other step keeps its own lane.
  static bool _isPanel(OnboardingChatState chat) =>
      chat.step == OnboardingStep.finish || chat.lane == OnboardingLane.panel;

  /// A reply step's answers, in the user's lane at the foot of the thread.
  ///
  /// A reply step does NOT wait for Plexa: the typing bubble directly above
  /// already says everything a spinner would, and replies that disappear
  /// mid-sentence read as the question being withdrawn.
  Widget? _replyControl(OnboardingChatState chat, Widget face) {
    final OnboardingChatController controller = _controller;
    // Only until the user has sent something — after that the gesture has
    // been learned and the hint is noise.
    final String? hint = chat.hasUserSent ? null : 'Tap to send';
    // The face beside the replies only when the line above is not already
    // the user's.
    final bool lastIsUser =
        chat.messages.isNotEmpty && chat.messages.last.role == ChatRole.user;
    final Widget? laneFace = lastIsUser ? null : face;

    return switch (chat.step) {
      OnboardingStep.welcome => ReplyLane(
        hint: hint,
        face: laneFace,
        chips: <Widget>[
          // First person, because it answers the greeting's "Ready?" — and
          // because it is echoed verbatim as the user's own bubble.
          ReplyChip(
            label: 'I’m ready',
            icon: OnboardingGlyphs.rocket,
            onTap: controller.acknowledgeWelcome,
          ),
        ],
      ),
      OnboardingStep.brand => ReplyLane(
        hint: hint,
        face: laneFace,
        chips: <Widget>[
          for (final BrandChoice brand in BrandChoice.values)
            ReplyChip(
              label: brand.label,
              icon: brand == BrandChoice.company
                  ? OnboardingGlyphs.building
                  : OnboardingGlyphs.user,
              onTap: () => controller.pickBrand(brand),
            ),
        ],
      ),
      OnboardingStep.connect => _connect(chat, hint, laneFace),
      OnboardingStep.currentRole => RolePicker(
        hint: hint,
        face: laneFace,
        onPick: (String role) => controller.pickRole(role),
      ),
      // How the levels work has been said (the web's LEVELS_INTRO, word for
      // word); the one reply goes to Level 1, and the published rules open
      // beside it in the browser, so the chat stays where it is.
      OnboardingStep.levelsIntro => ReplyLane(
        face: laneFace,
        chips: <Widget>[
          ReplySkipChip(
            label: kLevelsIntroRules,
            onTap: () =>
                openLinkAndReport(context, ref, plexaverseLevelsRulesUrl),
          ),
          ReplyChip(
            label: kLevelsIntroStart,
            onTap: () => controller.startLevels(),
          ),
        ],
      ),
      _ => null,
    };
  }

  /// The LinkedIn step. A personal brand gets what LinkedIn will ask and
  /// why, then the Connect pill across; a company brand the Connect reply
  /// (the web draws no asks for it). "I'll connect later" only after an
  /// attempt has actually failed — see OnboardingChatState.connectFailed.
  Widget _connect(OnboardingChatState chat, String? hint, Widget? face) {
    final OnboardingChatController controller = _controller;
    final bool opening =
        chat.isBotTyping &&
        chat.messages.isNotEmpty &&
        chat.messages.last.role == ChatRole.user &&
        chat.messages.last.text == 'Opening LinkedIn…';
    if (!chat.answers.isCompany) {
      return LinkedInConnectPanel(
        busy: opening,
        onConnect: () => controller.connectLinkedin(),
        onLater: chat.connectFailed ? () => controller.skipConnect() : null,
      );
    }
    return ReplyLane(
      hint: hint,
      face: face,
      chips: <Widget>[
        ReplyChip(
          label: 'Connect LinkedIn',
          icon: OnboardingGlyphs.linkedin,
          onTap: opening ? null : () => controller.connectLinkedin(),
        ),
        if (chat.connectFailed)
          ReplySkipChip(
            label: "I'll connect later",
            onTap: () => controller.skipConnect(),
          ),
      ],
    );
  }

  /// A panel step's control, in the bottom band — the web's
  /// `StepInputArea`, step for step.
  Widget _panelControl(OnboardingChatState chat) {
    final OnboardingChatController controller = _controller;

    if (chat.step == OnboardingStep.finish) {
      return chat.finaliseError
          ? FinaliseErrorCard(
              body: finishFailureBody(
                chat.finaliseFailureKind ?? FinishFailureKind.server,
                kept: chat.finaliseKept,
              ),
              onRetry: () => controller.retryFinalise(),
              onSkip: controller.skipToDashboard,
              onFinishLater: chat.finaliseKept ? controller.finishLater : null,
            )
          : const FinishPanel();
    }

    // A panel step waits for Plexa to finish: the hint holds the band's
    // height and stops anyone answering a half-asked question.
    if (chat.isBotTyping) return const DockHint(text: 'Plexa is typing…');

    return switch (chat.step) {
      OnboardingStep.adult =>
        chat.under18
            ? Under18Panel(
                onDelete: () => showUnder18DeleteSheet(context),
                // Nothing to keep: setup stops here, so no "are you sure".
                onLogout: () =>
                    ref.read(signOutControllerProvider.notifier).signOut(),
                onMistake: () => controller.under18Mistake(),
              )
            : AdultPanel(
                busy: chat.adultSaving,
                error: chat.adultError,
                onContinue: () => controller.declareAdult(),
                onUnder18: () => controller.sayUnder18(),
              ),
      OnboardingStep.billingState => BillingStatePanel(
        preset: chat.billingStatePreset,
        busy: chat.billingStateSaving,
        error: chat.billingStateError,
        onSubmit: (String code) => controller.saveBillingState(code),
      ),
      OnboardingStep.plan => PlanPanel(
        offer: chat.planOffer,
        failed: chat.planOfferFailed,
        busy: chat.planBusy,
        error: chat.planError,
        sheetUnfinished: chat.planSheetUnfinished,
        confirming: chat.planConfirming,
        onCarryOn: () => controller.carryOnWhileConfirming(),
        company: chat.answers.isCompany,
        // The optional buyer GSTIN, beside an India payment.
        gstinLine: chat.planOffer?.isIndia ?? false
            ? Consumer(
                builder: (BuildContext context, WidgetRef ref, Widget? _) {
                  final BillingState? state = ref
                      .watch(billingStateProvider)
                      .value;
                  return GstinCheckoutLine(
                    isIndia: state?.isIndia ?? false,
                    stateCode: state?.stateCode,
                  );
                },
              )
            : null,
        onStart: () => controller.startPlan(),
        onRetry: () => controller.retryPlanOffer(),
        // The State, asked in place of the button before the checkout opens
        // — only when the State step could not ask it.
        stateAsk: chat.planAskingState
            ? OnboardingStatePicker(
                showQuestion: true,
                submitLabel: 'Save and continue',
                preset: chat.billingStatePreset,
                busy: chat.billingStateSaving,
                error: chat.billingStateError,
                onSubmit: (String code) => controller.saveCheckoutState(code),
                onCancel: controller.cancelCheckoutState,
              )
            : null,
      ),
      OnboardingStep.companyPage => CompanyPagePanel(
        load: controller.companyPages,
        onPick: (String id, String name) =>
            controller.pickCompanyPage(id, name),
        onReconnect: () => controller.reconnectCompany(),
        onSwitchToPersonal: () => controller.switchToPersonal(),
      ),
      OnboardingStep.companyLogo => UploadPanel(
        icon: OnboardingGlyphs.image,
        title: 'Choose your logo',
        hint: 'Transparent PNG works best · PNG / JPG · required',
        onPick: () => controller.uploadLogo(),
      ),
      OnboardingStep.posterStyle => UploadPanel(
        icon: OnboardingGlyphs.image,
        title: 'Choose an existing poster to match',
        hint: "PNG / JPG · I'll match its theme & colors",
        onPick: () => controller.uploadPosterStyle(),
        skipLabel: 'Skip — use a default style',
        onSkip: () => controller.skipPosterStyle(),
      ),
      OnboardingStep.cvUpload when chat.cvFailure != null => CvFailureCard(
        failure: chat.cvFailure!,
        onPick: () => controller.uploadCv(),
        onTypeRole: () => controller.typeRoleInstead(),
      ),
      OnboardingStep.cvUpload => CvPhonePicker(
        onPick: () => controller.uploadCv(),
        onSkip: () => controller.skipCv(),
      ),
      OnboardingStep.companyDoc => UploadPanel(
        icon: OnboardingGlyphs.doc,
        title: 'Choose your company document',
        hint: 'Deck · one-pager · About page · PDF only · max 5 MB',
        onPick: () => controller.uploadCompanyDoc(),
        skipLabel: "Skip — I'll tell you directly",
        onSkip: () => controller.skipCompanyDoc(),
      ),
      OnboardingStep.companyDetails => CompanyDetailsPanel(
        doc: chat.answers.companyDoc,
        onSubmit: controller.submitCompanyDetails,
      ),
      OnboardingStep.styleScreenshots => ScreenshotsPanel(
        shots: chat.styleShots,
        onPick: () => controller.pickScreenshots(),
        onRemove: controller.removeScreenshot,
        onAnalyse: chat.isBotTyping
            ? null
            : () => controller.analyseScreenshots(),
        onSkip: () => controller.skipScreenshots(),
      ),
      // Still no skip — deliberate. This is the last place the user's own
      // voice can be captured.
      OnboardingStep.styleWrite => TonePanel(
        value: chat.voiceDraft,
        onChanged: controller.setVoiceDraft,
        onSubmit: (String text) => controller.submitVoiceSample(text),
        onUseScreenshot: () => controller.switchToScreenshots(),
      ),
      OnboardingStep.discover => DiscoverOnboardingPanel(
        onDone: (bool shown) => controller.discoverDone(shown: shown),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// The current question: which line it is, and how it is drawn.
typedef _Ask = ({int index, int? detailIndex, String title, String? detail});

/// The words the controller opens [chat]'s step with — the same calls it
/// makes, so the heading is found by its own text.
List<String> _askLines(OnboardingChatState chat) => switch (chat.step) {
  OnboardingStep.billingState => const <String>[
    OnboardingChatController.billingStateAsk,
  ],
  OnboardingStep.plan => <String>[
    OnboardingChatController.planAsk(chat.planOffer),
  ],
  OnboardingStep.companyDetails => <String>[
    OnboardingChatController.companyDetailsAsk(chat.answers.companyDoc),
  ],
  // Four lines of how the levels work: bubbles, as the web draws them.
  OnboardingStep.levelsIntro => const <String>[],
  _ => chat.step.botLines(
    firstName: chat.firstName ?? 'there',
    company: chat.answers.isCompany,
    learnsFromPosts: chat.learnsFromPosts,
  ),
};

/// The newest line of this step that opened it. A two-line opening (the
/// profile import) is the question and its paragraph; a one-line opening is
/// split at its first sentence, as the web's `splitAsk` does.
_Ask? _currentAsk(OnboardingChatState chat, int stepStart) {
  final List<String> lines = _askLines(chat);
  if (lines.isEmpty) return null;
  final List<ChatMessage> messages = chat.messages;
  final int from = stepStart.clamp(0, messages.length);
  for (int i = messages.length - 1; i >= from; i--) {
    final ChatMessage m = messages[i];
    if (m.role != ChatRole.bot || m.text != lines.first) continue;
    if (lines.length > 1) {
      final bool hasDetail =
          i + 1 < messages.length &&
          messages[i + 1].role == ChatRole.bot &&
          messages[i + 1].text == lines[1];
      return (
        index: i,
        detailIndex: hasDetail ? i + 1 : null,
        title: lines.first,
        detail: hasDetail ? lines[1] : null,
      );
    }
    final ({String title, String? detail}) split = splitAsk(m.text);
    return (
      index: i,
      detailIndex: null,
      title: split.title,
      detail: split.detail,
    );
  }
  return null;
}

/// The conversation, pulled down to the foot while it is short — so the last
/// line meets the control under it — and an ordinary top-down scroller once
/// it is longer than the screen. A reply step's answers are its last row.
class _Thread extends StatelessWidget {
  const _Thread({
    required this.controller,
    required this.chat,
    required this.stepStart,
    required this.showBotAvatar,
    required this.face,
    required this.reply,
  });

  final ScrollController controller;
  final OnboardingChatState chat;
  final int stepStart;
  final bool showBotAvatar;
  final Widget face;
  final Widget? reply;

  @override
  Widget build(BuildContext context) {
    final List<ChatMessage> messages = chat.messages;
    final _Ask? ask = _currentAsk(chat, stepStart);

    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < messages.length; i++) {
      if (ask != null && i == ask.detailIndex) continue;
      final ChatMessage message = messages[i];
      // Consecutive lines from one speaker drop the face and the label, so a
      // two-line answer reads as one turn.
      final bool grouped = i > 0 && messages[i - 1].role == message.role;
      if (ask != null && i == ask.index) {
        rows.add(
          OnboardingAsk(
            key: ValueKey<String>('ask-${message.id}'),
            title: ask.title,
            detail: ask.detail,
            // Finishing up draws its line bare.
            label: !grouped && chat.step != OnboardingStep.finish,
            size: switch (chat.step) {
              OnboardingStep.plan => 24,
              OnboardingStep.styleWrite => 26,
              _ => null,
            },
          ),
        );
        continue;
      }
      rows.add(
        ChatMessageRow(
          key: ValueKey<String>(message.id),
          message: message,
          grouped: grouped,
          showBotAvatar: showBotAvatar,
          userFace: face,
        ),
      );
    }
    final List<String>? resumeDone = chat.resumeDone;
    if (resumeDone != null) {
      rows.insert(0, ResumeHeader(lines: resumeDone));
    }
    if (chat.isBotTyping) {
      // Part of the thread, not the band: it is Plexa's turn.
      rows.add(
        TypingRow(
          grouped: messages.isNotEmpty && messages.last.role == ChatRole.bot,
          showBotAvatar: showBotAvatar,
        ),
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // 16px under a reply; none over a band (its own 16px top).
        final EdgeInsets padding = EdgeInsets.fromLTRB(
          LandingSize.gutter,
          LandingSize.gutter,
          LandingSize.gutter,
          reply != null ? LandingSize.gutter : 0,
        );
        return SingleChildScrollView(
          controller: controller,
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - padding.vertical).clamp(
                0,
                double.infinity,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Semantics(
                  container: true,
                  explicitChildNodes: true,
                  label: 'Conversation with Plexa',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < rows.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 14),
                        // The newest line is said as it arrives.
                        if (i == rows.length - 1)
                          Semantics(liveRegion: true, child: rows[i])
                        else
                          rows[i],
                      ],
                    ],
                  ),
                ),
                if (reply != null) ...<Widget>[
                  SizedBox(height: rows.isEmpty ? 0 : 18),
                  reply!,
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
