import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/platform/image_picking.dart';
import '../../pricing/domain/plan_offer.dart';
import '../domain/cv_read_failure.dart';
import '../domain/onboarding_repository.dart';

part 'onboarding_chat_state.freezed.dart';

/// Everything the onboarding screen renders from.
///
/// One immutable value rather than a dozen `useState`s (the web has twenty-odd,
/// which is how a parked timer from an abandoned step managed to pour a line
/// into a fresh thread there before a generation counter was added). Here the
/// counter lives in the controller and this object holds only what is drawn.
@freezed
abstract class OnboardingChatState with _$OnboardingChatState {
  const OnboardingChatState._();

  const factory OnboardingChatState({
    @Default(<ChatMessage>[]) List<ChatMessage> messages,
    @Default(OnboardingStep.welcome) OnboardingStep step,

    /// Plexa is composing. Drives the typing bubble, and — on a panel step —
    /// replaces the composer with the typing hint so nobody types into a
    /// half-asked question.
    @Default(false) bool isBotTyping,
    @Default(OnboardingAnswers()) OnboardingAnswers answers,

    /// The voice composer's text, hoisted out of the widget.
    ///
    /// The web hoists it for a specific reason worth keeping: a too-short draft
    /// is rejected by sending a bot line, which flips [isBotTyping], which
    /// swaps the composer for the typing hint — wiping what the user typed and
    /// asking them to retry into an emptied box.
    @Default('') String voiceDraft,

    /// The screenshots chosen on the screenshot step, not yet sent — shown
    /// as thumbnails with a remove button until "Analyse my style".
    @Default(<PickedImage>[]) List<PickedImage> styleShots,
    @Default(false) bool isFinalising,

    /// The 18+ step: the declaration is being saved.
    @Default(false) bool adultSaving,

    /// The 18+ step: why the last save did not go.
    String? adultError,

    /// Said "I'm under 18": setup stops and the panel offers deletion,
    /// log-out, or "I chose this by mistake". Nothing is recorded.
    @Default(false) bool under18,

    /// Under 18: the account is being deleted from the confirm sheet.
    @Default(false) bool deletingAccount,

    /// Under 18: why the last deletion did not go, in one sentence.
    String? deleteError,

    /// Under 18: the server asked for the account's password, so the confirm
    /// sheet shows "Your Plexaverse password" (the web's needsPassword).
    @Default(false) bool deleteNeedsPassword,

    /// Under 18: the account is deleted — "Your account is deleted." over
    /// everything, and one way out. Signed out only from there, so the
    /// screen is seen.
    @Default(false) bool accountDeleted,

    /// The LinkedIn PDF that could not be used, shown as its own card with
    /// "Choose another file" and "Type my role instead".
    CvReadFailure? cvFailure,

    /// The finalise failed and the user is being offered a retry. The only
    /// state that changes the finish step's lane.
    /// True once a LinkedIn connect attempt has failed or been cancelled.
    ///
    /// Gates the "I'll connect later" escape on the connect step — the ONE
    /// place this flow knowingly differs from the web, which has no escape at
    /// all. Connecting stays mandatory until the OAuth trip has actually been
    /// tried and not worked: requiring it unconditionally would trap a user
    /// whose browser hand-off fails (the app's LinkedIn redirect depends on a
    /// portal setting the web does not) behind a step they cannot pass.
    @Default(false) bool connectFailed,

    /// The user said yes to Plexa reading their existing LinkedIn posts
    /// (`style_learning`, asked at sign-up). The connect line promises that
    /// learning only then; while the ledger loads, or cannot be read, it says
    /// the shorter line — the web's `learnsFromPosts`.
    @Default(false) bool learnsFromPosts,

    /// The connected LinkedIn profile's name, for the web's
    /// "Connected as {name}" line.
    String? linkedinName,

    /// What the plan step offers. Null until the region and the autopay
    /// switch have both been read — the button stays disabled until then,
    /// because a guess here does not fail, it succeeds at the wrong price.
    PlanOffer? planOffer,

    /// The region or the autopay switch could not be read. The step offers a
    /// retry and nothing else: starting without them could put the user on
    /// the wrong plan.
    @Default(false) bool planOfferFailed,

    /// What the State picker starts on — the State on record, else the
    /// server's reading of the region. Never saved until the buyer taps.
    String? billingStatePreset,

    /// A State is being saved (the State step, or the plan step's inline
    /// ask).
    @Default(false) bool billingStateSaving,

    /// Why the last State save did not go through, in one sentence.
    String? billingStateError,

    /// The plan step's button found no State on record — the State step
    /// stepped aside because a read failed — so the panel asks it inline,
    /// and the checkout runs once it is saved. Never a wall: an unreadable
    /// State lets the payment go ahead.
    @Default(false) bool planAskingState,

    /// The Razorpay sheet is open, or its result is being verified.
    @Default(false) bool planBusy,

    /// Why the last attempt did not finish, in one sentence. Not set when the
    /// sheet was simply closed.
    String? planError,

    /// A UPI AutoPay sheet was opened on this step and did not finish —
    /// closed, or failed. The panel then names the way out, since the step
    /// has no skip and a UPI app that never opened looks exactly like this.
    @Default(false) bool planSheetUnfinished,

    /// The UPI app took the registration and the bank is still confirming
    /// it (LandingOnbPayInterrupted "Bank still confirming"). The step's job
    /// is done — paying again would be a second payment — so the panel says
    /// so and "Carry on with setup" moves on.
    @Default(false) bool planConfirming,
    @Default(false) bool finaliseError,

    /// Why the last finish did not save — the card's first sentence.
    FinishFailureKind? finaliseFailureKind,

    /// The answers of the failed finish are kept on this phone, so the card
    /// offers "Finish later" (the web's `finaliseFailure.kept`).
    @Default(false) bool finaliseKept,

    /// "Finish later" was chosen after a failed finish: the screen says the
    /// answers are kept and offers Log out / "Try again now".
    @Default(false) bool finishLater,

    /// A way back in (the web's `resume`): the "Done so far" lines read from
    /// what the server holds, drawn above the "Welcome back" divider. Empty
    /// for a finish kept on this phone (the divider alone); null on an
    /// ordinary run.
    List<String>? resumeDone,

    /// The preferences write succeeded. The page watches this and hands over to
    /// the router; nothing else is allowed to navigate.
    @Default(false) bool completed,

    /// The user has sent at least one message. Only used to drop the "Tap to
    /// send" hint above the first chip row, exactly as the web does.
    @Default(false) bool hasUserSent,

    /// The greeting name. Null until `/auth/me` answers; the greeting falls
    /// back to "there" the way the web's does with a nameless session.
    String? firstName,
  }) = _OnboardingChatState;

  /// Where this step's control lives — see [OnboardingStep.lane].
  OnboardingLane get lane => step.lane(finaliseError: finaliseError);
}
