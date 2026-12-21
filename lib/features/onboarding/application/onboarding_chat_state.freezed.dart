// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'onboarding_chat_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$OnboardingChatState {

 List<ChatMessage> get messages; OnboardingStep get step;/// Plexa is composing. Drives the typing bubble, and — on a panel step —
/// replaces the composer with the typing hint so nobody types into a
/// half-asked question.
 bool get isBotTyping; OnboardingAnswers get answers;/// The voice composer's text, hoisted out of the widget.
///
/// The web hoists it for a specific reason worth keeping: a too-short draft
/// is rejected by sending a bot line, which flips [isBotTyping], which
/// swaps the composer for the typing hint — wiping what the user typed and
/// asking them to retry into an emptied box.
 String get voiceDraft;/// The screenshots chosen on the screenshot step, not yet sent — shown
/// as thumbnails with a remove button until "Analyse my style".
 List<PickedImage> get styleShots; bool get isFinalising;/// The 18+ step: the declaration is being saved.
 bool get adultSaving;/// The 18+ step: why the last save did not go.
 String? get adultError;/// Said "I'm under 18": setup stops and the panel offers deletion,
/// log-out, or "I chose this by mistake". Nothing is recorded.
 bool get under18;/// Under 18: the account is being deleted from the confirm sheet.
 bool get deletingAccount;/// Under 18: why the last deletion did not go, in one sentence.
 String? get deleteError;/// Under 18: the server asked for the account's password, so the confirm
/// sheet shows "Your Plexaverse password" (the web's needsPassword).
 bool get deleteNeedsPassword;/// Under 18: the account is deleted — "Your account is deleted." over
/// everything, and one way out. Signed out only from there, so the
/// screen is seen.
 bool get accountDeleted;/// The LinkedIn PDF that could not be used, shown as its own card with
/// "Choose another file" and "Type my role instead".
 CvReadFailure? get cvFailure;/// The finalise failed and the user is being offered a retry. The only
/// state that changes the finish step's lane.
/// True once a LinkedIn connect attempt has failed or been cancelled.
///
/// Gates the "I'll connect later" escape on the connect step — the ONE
/// place this flow knowingly differs from the web, which has no escape at
/// all. Connecting stays mandatory until the OAuth trip has actually been
/// tried and not worked: requiring it unconditionally would trap a user
/// whose browser hand-off fails (the app's LinkedIn redirect depends on a
/// portal setting the web does not) behind a step they cannot pass.
 bool get connectFailed;/// The user said yes to Plexa reading their existing LinkedIn posts
/// (`style_learning`, asked at sign-up). The connect line promises that
/// learning only then; while the ledger loads, or cannot be read, it says
/// the shorter line — the web's `learnsFromPosts`.
 bool get learnsFromPosts;/// The connected LinkedIn profile's name, for the web's
/// "Connected as {name}" line.
 String? get linkedinName;/// What the plan step offers. Null until the region and the autopay
/// switch have both been read — the button stays disabled until then,
/// because a guess here does not fail, it succeeds at the wrong price.
 PlanOffer? get planOffer;/// The region or the autopay switch could not be read. The step offers a
/// retry and nothing else: starting without them could put the user on
/// the wrong plan.
 bool get planOfferFailed;/// What the State picker starts on — the State on record, else the
/// server's reading of the region. Never saved until the buyer taps.
 String? get billingStatePreset;/// A State is being saved (the State step, or the plan step's inline
/// ask).
 bool get billingStateSaving;/// Why the last State save did not go through, in one sentence.
 String? get billingStateError;/// The plan step's button found no State on record — the State step
/// stepped aside because a read failed — so the panel asks it inline,
/// and the checkout runs once it is saved. Never a wall: an unreadable
/// State lets the payment go ahead.
 bool get planAskingState;/// The Razorpay sheet is open, or its result is being verified.
 bool get planBusy;/// Why the last attempt did not finish, in one sentence. Not set when the
/// sheet was simply closed.
 String? get planError;/// A UPI AutoPay sheet was opened on this step and did not finish —
/// closed, or failed. The panel then names the way out, since the step
/// has no skip and a UPI app that never opened looks exactly like this.
 bool get planSheetUnfinished;/// The UPI app took the registration and the bank is still confirming
/// it (LandingOnbPayInterrupted "Bank still confirming"). The step's job
/// is done — paying again would be a second payment — so the panel says
/// so and "Carry on with setup" moves on.
 bool get planConfirming; bool get finaliseError;/// Why the last finish did not save — the card's first sentence.
 FinishFailureKind? get finaliseFailureKind;/// The answers of the failed finish are kept on this phone, so the card
/// offers "Finish later" (the web's `finaliseFailure.kept`).
 bool get finaliseKept;/// "Finish later" was chosen after a failed finish: the screen says the
/// answers are kept and offers Log out / "Try again now".
 bool get finishLater;/// A way back in (the web's `resume`): the "Done so far" lines read from
/// what the server holds, drawn above the "Welcome back" divider. Empty
/// for a finish kept on this phone (the divider alone); null on an
/// ordinary run.
 List<String>? get resumeDone;/// The preferences write succeeded. The page watches this and hands over to
/// the router; nothing else is allowed to navigate.
 bool get completed;/// The user has sent at least one message. Only used to drop the "Tap to
/// send" hint above the first chip row, exactly as the web does.
 bool get hasUserSent;/// The greeting name. Null until `/auth/me` answers; the greeting falls
/// back to "there" the way the web's does with a nameless session.
 String? get firstName;
/// Create a copy of OnboardingChatState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OnboardingChatStateCopyWith<OnboardingChatState> get copyWith => _$OnboardingChatStateCopyWithImpl<OnboardingChatState>(this as OnboardingChatState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OnboardingChatState&&const DeepCollectionEquality().equals(other.messages, messages)&&(identical(other.step, step) || other.step == step)&&(identical(other.isBotTyping, isBotTyping) || other.isBotTyping == isBotTyping)&&(identical(other.answers, answers) || other.answers == answers)&&(identical(other.voiceDraft, voiceDraft) || other.voiceDraft == voiceDraft)&&const DeepCollectionEquality().equals(other.styleShots, styleShots)&&(identical(other.isFinalising, isFinalising) || other.isFinalising == isFinalising)&&(identical(other.adultSaving, adultSaving) || other.adultSaving == adultSaving)&&(identical(other.adultError, adultError) || other.adultError == adultError)&&(identical(other.under18, under18) || other.under18 == under18)&&(identical(other.deletingAccount, deletingAccount) || other.deletingAccount == deletingAccount)&&(identical(other.deleteError, deleteError) || other.deleteError == deleteError)&&(identical(other.deleteNeedsPassword, deleteNeedsPassword) || other.deleteNeedsPassword == deleteNeedsPassword)&&(identical(other.accountDeleted, accountDeleted) || other.accountDeleted == accountDeleted)&&(identical(other.cvFailure, cvFailure) || other.cvFailure == cvFailure)&&(identical(other.connectFailed, connectFailed) || other.connectFailed == connectFailed)&&(identical(other.learnsFromPosts, learnsFromPosts) || other.learnsFromPosts == learnsFromPosts)&&(identical(other.linkedinName, linkedinName) || other.linkedinName == linkedinName)&&(identical(other.planOffer, planOffer) || other.planOffer == planOffer)&&(identical(other.planOfferFailed, planOfferFailed) || other.planOfferFailed == planOfferFailed)&&(identical(other.billingStatePreset, billingStatePreset) || other.billingStatePreset == billingStatePreset)&&(identical(other.billingStateSaving, billingStateSaving) || other.billingStateSaving == billingStateSaving)&&(identical(other.billingStateError, billingStateError) || other.billingStateError == billingStateError)&&(identical(other.planAskingState, planAskingState) || other.planAskingState == planAskingState)&&(identical(other.planBusy, planBusy) || other.planBusy == planBusy)&&(identical(other.planError, planError) || other.planError == planError)&&(identical(other.planSheetUnfinished, planSheetUnfinished) || other.planSheetUnfinished == planSheetUnfinished)&&(identical(other.planConfirming, planConfirming) || other.planConfirming == planConfirming)&&(identical(other.finaliseError, finaliseError) || other.finaliseError == finaliseError)&&(identical(other.finaliseFailureKind, finaliseFailureKind) || other.finaliseFailureKind == finaliseFailureKind)&&(identical(other.finaliseKept, finaliseKept) || other.finaliseKept == finaliseKept)&&(identical(other.finishLater, finishLater) || other.finishLater == finishLater)&&const DeepCollectionEquality().equals(other.resumeDone, resumeDone)&&(identical(other.completed, completed) || other.completed == completed)&&(identical(other.hasUserSent, hasUserSent) || other.hasUserSent == hasUserSent)&&(identical(other.firstName, firstName) || other.firstName == firstName));
}


@override
int get hashCode => Object.hashAll([runtimeType,const DeepCollectionEquality().hash(messages),step,isBotTyping,answers,voiceDraft,const DeepCollectionEquality().hash(styleShots),isFinalising,adultSaving,adultError,under18,deletingAccount,deleteError,deleteNeedsPassword,accountDeleted,cvFailure,connectFailed,learnsFromPosts,linkedinName,planOffer,planOfferFailed,billingStatePreset,billingStateSaving,billingStateError,planAskingState,planBusy,planError,planSheetUnfinished,planConfirming,finaliseError,finaliseFailureKind,finaliseKept,finishLater,const DeepCollectionEquality().hash(resumeDone),completed,hasUserSent,firstName]);

@override
String toString() {
  return 'OnboardingChatState(messages: $messages, step: $step, isBotTyping: $isBotTyping, answers: $answers, voiceDraft: $voiceDraft, styleShots: $styleShots, isFinalising: $isFinalising, adultSaving: $adultSaving, adultError: $adultError, under18: $under18, deletingAccount: $deletingAccount, deleteError: $deleteError, deleteNeedsPassword: $deleteNeedsPassword, accountDeleted: $accountDeleted, cvFailure: $cvFailure, connectFailed: $connectFailed, learnsFromPosts: $learnsFromPosts, linkedinName: $linkedinName, planOffer: $planOffer, planOfferFailed: $planOfferFailed, billingStatePreset: $billingStatePreset, billingStateSaving: $billingStateSaving, billingStateError: $billingStateError, planAskingState: $planAskingState, planBusy: $planBusy, planError: $planError, planSheetUnfinished: $planSheetUnfinished, planConfirming: $planConfirming, finaliseError: $finaliseError, finaliseFailureKind: $finaliseFailureKind, finaliseKept: $finaliseKept, finishLater: $finishLater, resumeDone: $resumeDone, completed: $completed, hasUserSent: $hasUserSent, firstName: $firstName)';
}


}

/// @nodoc
abstract mixin class $OnboardingChatStateCopyWith<$Res>  {
  factory $OnboardingChatStateCopyWith(OnboardingChatState value, $Res Function(OnboardingChatState) _then) = _$OnboardingChatStateCopyWithImpl;
@useResult
$Res call({
 List<ChatMessage> messages, OnboardingStep step, bool isBotTyping, OnboardingAnswers answers, String voiceDraft, List<PickedImage> styleShots, bool isFinalising, bool adultSaving, String? adultError, bool under18, bool deletingAccount, String? deleteError, bool deleteNeedsPassword, bool accountDeleted, CvReadFailure? cvFailure, bool connectFailed, bool learnsFromPosts, String? linkedinName, PlanOffer? planOffer, bool planOfferFailed, String? billingStatePreset, bool billingStateSaving, String? billingStateError, bool planAskingState, bool planBusy, String? planError, bool planSheetUnfinished, bool planConfirming, bool finaliseError, FinishFailureKind? finaliseFailureKind, bool finaliseKept, bool finishLater, List<String>? resumeDone, bool completed, bool hasUserSent, String? firstName
});


$OnboardingAnswersCopyWith<$Res> get answers;

}
/// @nodoc
class _$OnboardingChatStateCopyWithImpl<$Res>
    implements $OnboardingChatStateCopyWith<$Res> {
  _$OnboardingChatStateCopyWithImpl(this._self, this._then);

  final OnboardingChatState _self;
  final $Res Function(OnboardingChatState) _then;

/// Create a copy of OnboardingChatState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? messages = null,Object? step = null,Object? isBotTyping = null,Object? answers = null,Object? voiceDraft = null,Object? styleShots = null,Object? isFinalising = null,Object? adultSaving = null,Object? adultError = freezed,Object? under18 = null,Object? deletingAccount = null,Object? deleteError = freezed,Object? deleteNeedsPassword = null,Object? accountDeleted = null,Object? cvFailure = freezed,Object? connectFailed = null,Object? learnsFromPosts = null,Object? linkedinName = freezed,Object? planOffer = freezed,Object? planOfferFailed = null,Object? billingStatePreset = freezed,Object? billingStateSaving = null,Object? billingStateError = freezed,Object? planAskingState = null,Object? planBusy = null,Object? planError = freezed,Object? planSheetUnfinished = null,Object? planConfirming = null,Object? finaliseError = null,Object? finaliseFailureKind = freezed,Object? finaliseKept = null,Object? finishLater = null,Object? resumeDone = freezed,Object? completed = null,Object? hasUserSent = null,Object? firstName = freezed,}) {
  return _then(_self.copyWith(
messages: null == messages ? _self.messages : messages // ignore: cast_nullable_to_non_nullable
as List<ChatMessage>,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as OnboardingStep,isBotTyping: null == isBotTyping ? _self.isBotTyping : isBotTyping // ignore: cast_nullable_to_non_nullable
as bool,answers: null == answers ? _self.answers : answers // ignore: cast_nullable_to_non_nullable
as OnboardingAnswers,voiceDraft: null == voiceDraft ? _self.voiceDraft : voiceDraft // ignore: cast_nullable_to_non_nullable
as String,styleShots: null == styleShots ? _self.styleShots : styleShots // ignore: cast_nullable_to_non_nullable
as List<PickedImage>,isFinalising: null == isFinalising ? _self.isFinalising : isFinalising // ignore: cast_nullable_to_non_nullable
as bool,adultSaving: null == adultSaving ? _self.adultSaving : adultSaving // ignore: cast_nullable_to_non_nullable
as bool,adultError: freezed == adultError ? _self.adultError : adultError // ignore: cast_nullable_to_non_nullable
as String?,under18: null == under18 ? _self.under18 : under18 // ignore: cast_nullable_to_non_nullable
as bool,deletingAccount: null == deletingAccount ? _self.deletingAccount : deletingAccount // ignore: cast_nullable_to_non_nullable
as bool,deleteError: freezed == deleteError ? _self.deleteError : deleteError // ignore: cast_nullable_to_non_nullable
as String?,deleteNeedsPassword: null == deleteNeedsPassword ? _self.deleteNeedsPassword : deleteNeedsPassword // ignore: cast_nullable_to_non_nullable
as bool,accountDeleted: null == accountDeleted ? _self.accountDeleted : accountDeleted // ignore: cast_nullable_to_non_nullable
as bool,cvFailure: freezed == cvFailure ? _self.cvFailure : cvFailure // ignore: cast_nullable_to_non_nullable
as CvReadFailure?,connectFailed: null == connectFailed ? _self.connectFailed : connectFailed // ignore: cast_nullable_to_non_nullable
as bool,learnsFromPosts: null == learnsFromPosts ? _self.learnsFromPosts : learnsFromPosts // ignore: cast_nullable_to_non_nullable
as bool,linkedinName: freezed == linkedinName ? _self.linkedinName : linkedinName // ignore: cast_nullable_to_non_nullable
as String?,planOffer: freezed == planOffer ? _self.planOffer : planOffer // ignore: cast_nullable_to_non_nullable
as PlanOffer?,planOfferFailed: null == planOfferFailed ? _self.planOfferFailed : planOfferFailed // ignore: cast_nullable_to_non_nullable
as bool,billingStatePreset: freezed == billingStatePreset ? _self.billingStatePreset : billingStatePreset // ignore: cast_nullable_to_non_nullable
as String?,billingStateSaving: null == billingStateSaving ? _self.billingStateSaving : billingStateSaving // ignore: cast_nullable_to_non_nullable
as bool,billingStateError: freezed == billingStateError ? _self.billingStateError : billingStateError // ignore: cast_nullable_to_non_nullable
as String?,planAskingState: null == planAskingState ? _self.planAskingState : planAskingState // ignore: cast_nullable_to_non_nullable
as bool,planBusy: null == planBusy ? _self.planBusy : planBusy // ignore: cast_nullable_to_non_nullable
as bool,planError: freezed == planError ? _self.planError : planError // ignore: cast_nullable_to_non_nullable
as String?,planSheetUnfinished: null == planSheetUnfinished ? _self.planSheetUnfinished : planSheetUnfinished // ignore: cast_nullable_to_non_nullable
as bool,planConfirming: null == planConfirming ? _self.planConfirming : planConfirming // ignore: cast_nullable_to_non_nullable
as bool,finaliseError: null == finaliseError ? _self.finaliseError : finaliseError // ignore: cast_nullable_to_non_nullable
as bool,finaliseFailureKind: freezed == finaliseFailureKind ? _self.finaliseFailureKind : finaliseFailureKind // ignore: cast_nullable_to_non_nullable
as FinishFailureKind?,finaliseKept: null == finaliseKept ? _self.finaliseKept : finaliseKept // ignore: cast_nullable_to_non_nullable
as bool,finishLater: null == finishLater ? _self.finishLater : finishLater // ignore: cast_nullable_to_non_nullable
as bool,resumeDone: freezed == resumeDone ? _self.resumeDone : resumeDone // ignore: cast_nullable_to_non_nullable
as List<String>?,completed: null == completed ? _self.completed : completed // ignore: cast_nullable_to_non_nullable
as bool,hasUserSent: null == hasUserSent ? _self.hasUserSent : hasUserSent // ignore: cast_nullable_to_non_nullable
as bool,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of OnboardingChatState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OnboardingAnswersCopyWith<$Res> get answers {
  
  return $OnboardingAnswersCopyWith<$Res>(_self.answers, (value) {
    return _then(_self.copyWith(answers: value));
  });
}
}


/// Adds pattern-matching-related methods to [OnboardingChatState].
extension OnboardingChatStatePatterns on OnboardingChatState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OnboardingChatState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OnboardingChatState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OnboardingChatState value)  $default,){
final _that = this;
switch (_that) {
case _OnboardingChatState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OnboardingChatState value)?  $default,){
final _that = this;
switch (_that) {
case _OnboardingChatState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<ChatMessage> messages,  OnboardingStep step,  bool isBotTyping,  OnboardingAnswers answers,  String voiceDraft,  List<PickedImage> styleShots,  bool isFinalising,  bool adultSaving,  String? adultError,  bool under18,  bool deletingAccount,  String? deleteError,  bool deleteNeedsPassword,  bool accountDeleted,  CvReadFailure? cvFailure,  bool connectFailed,  bool learnsFromPosts,  String? linkedinName,  PlanOffer? planOffer,  bool planOfferFailed,  String? billingStatePreset,  bool billingStateSaving,  String? billingStateError,  bool planAskingState,  bool planBusy,  String? planError,  bool planSheetUnfinished,  bool planConfirming,  bool finaliseError,  FinishFailureKind? finaliseFailureKind,  bool finaliseKept,  bool finishLater,  List<String>? resumeDone,  bool completed,  bool hasUserSent,  String? firstName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OnboardingChatState() when $default != null:
return $default(_that.messages,_that.step,_that.isBotTyping,_that.answers,_that.voiceDraft,_that.styleShots,_that.isFinalising,_that.adultSaving,_that.adultError,_that.under18,_that.deletingAccount,_that.deleteError,_that.deleteNeedsPassword,_that.accountDeleted,_that.cvFailure,_that.connectFailed,_that.learnsFromPosts,_that.linkedinName,_that.planOffer,_that.planOfferFailed,_that.billingStatePreset,_that.billingStateSaving,_that.billingStateError,_that.planAskingState,_that.planBusy,_that.planError,_that.planSheetUnfinished,_that.planConfirming,_that.finaliseError,_that.finaliseFailureKind,_that.finaliseKept,_that.finishLater,_that.resumeDone,_that.completed,_that.hasUserSent,_that.firstName);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<ChatMessage> messages,  OnboardingStep step,  bool isBotTyping,  OnboardingAnswers answers,  String voiceDraft,  List<PickedImage> styleShots,  bool isFinalising,  bool adultSaving,  String? adultError,  bool under18,  bool deletingAccount,  String? deleteError,  bool deleteNeedsPassword,  bool accountDeleted,  CvReadFailure? cvFailure,  bool connectFailed,  bool learnsFromPosts,  String? linkedinName,  PlanOffer? planOffer,  bool planOfferFailed,  String? billingStatePreset,  bool billingStateSaving,  String? billingStateError,  bool planAskingState,  bool planBusy,  String? planError,  bool planSheetUnfinished,  bool planConfirming,  bool finaliseError,  FinishFailureKind? finaliseFailureKind,  bool finaliseKept,  bool finishLater,  List<String>? resumeDone,  bool completed,  bool hasUserSent,  String? firstName)  $default,) {final _that = this;
switch (_that) {
case _OnboardingChatState():
return $default(_that.messages,_that.step,_that.isBotTyping,_that.answers,_that.voiceDraft,_that.styleShots,_that.isFinalising,_that.adultSaving,_that.adultError,_that.under18,_that.deletingAccount,_that.deleteError,_that.deleteNeedsPassword,_that.accountDeleted,_that.cvFailure,_that.connectFailed,_that.learnsFromPosts,_that.linkedinName,_that.planOffer,_that.planOfferFailed,_that.billingStatePreset,_that.billingStateSaving,_that.billingStateError,_that.planAskingState,_that.planBusy,_that.planError,_that.planSheetUnfinished,_that.planConfirming,_that.finaliseError,_that.finaliseFailureKind,_that.finaliseKept,_that.finishLater,_that.resumeDone,_that.completed,_that.hasUserSent,_that.firstName);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<ChatMessage> messages,  OnboardingStep step,  bool isBotTyping,  OnboardingAnswers answers,  String voiceDraft,  List<PickedImage> styleShots,  bool isFinalising,  bool adultSaving,  String? adultError,  bool under18,  bool deletingAccount,  String? deleteError,  bool deleteNeedsPassword,  bool accountDeleted,  CvReadFailure? cvFailure,  bool connectFailed,  bool learnsFromPosts,  String? linkedinName,  PlanOffer? planOffer,  bool planOfferFailed,  String? billingStatePreset,  bool billingStateSaving,  String? billingStateError,  bool planAskingState,  bool planBusy,  String? planError,  bool planSheetUnfinished,  bool planConfirming,  bool finaliseError,  FinishFailureKind? finaliseFailureKind,  bool finaliseKept,  bool finishLater,  List<String>? resumeDone,  bool completed,  bool hasUserSent,  String? firstName)?  $default,) {final _that = this;
switch (_that) {
case _OnboardingChatState() when $default != null:
return $default(_that.messages,_that.step,_that.isBotTyping,_that.answers,_that.voiceDraft,_that.styleShots,_that.isFinalising,_that.adultSaving,_that.adultError,_that.under18,_that.deletingAccount,_that.deleteError,_that.deleteNeedsPassword,_that.accountDeleted,_that.cvFailure,_that.connectFailed,_that.learnsFromPosts,_that.linkedinName,_that.planOffer,_that.planOfferFailed,_that.billingStatePreset,_that.billingStateSaving,_that.billingStateError,_that.planAskingState,_that.planBusy,_that.planError,_that.planSheetUnfinished,_that.planConfirming,_that.finaliseError,_that.finaliseFailureKind,_that.finaliseKept,_that.finishLater,_that.resumeDone,_that.completed,_that.hasUserSent,_that.firstName);case _:
  return null;

}
}

}

/// @nodoc


class _OnboardingChatState extends OnboardingChatState {
  const _OnboardingChatState({final  List<ChatMessage> messages = const <ChatMessage>[], this.step = OnboardingStep.welcome, this.isBotTyping = false, this.answers = const OnboardingAnswers(), this.voiceDraft = '', final  List<PickedImage> styleShots = const <PickedImage>[], this.isFinalising = false, this.adultSaving = false, this.adultError, this.under18 = false, this.deletingAccount = false, this.deleteError, this.deleteNeedsPassword = false, this.accountDeleted = false, this.cvFailure, this.connectFailed = false, this.learnsFromPosts = false, this.linkedinName, this.planOffer, this.planOfferFailed = false, this.billingStatePreset, this.billingStateSaving = false, this.billingStateError, this.planAskingState = false, this.planBusy = false, this.planError, this.planSheetUnfinished = false, this.planConfirming = false, this.finaliseError = false, this.finaliseFailureKind, this.finaliseKept = false, this.finishLater = false, final  List<String>? resumeDone, this.completed = false, this.hasUserSent = false, this.firstName}): _messages = messages,_styleShots = styleShots,_resumeDone = resumeDone,super._();
  

 final  List<ChatMessage> _messages;
@override@JsonKey() List<ChatMessage> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}

@override@JsonKey() final  OnboardingStep step;
/// Plexa is composing. Drives the typing bubble, and — on a panel step —
/// replaces the composer with the typing hint so nobody types into a
/// half-asked question.
@override@JsonKey() final  bool isBotTyping;
@override@JsonKey() final  OnboardingAnswers answers;
/// The voice composer's text, hoisted out of the widget.
///
/// The web hoists it for a specific reason worth keeping: a too-short draft
/// is rejected by sending a bot line, which flips [isBotTyping], which
/// swaps the composer for the typing hint — wiping what the user typed and
/// asking them to retry into an emptied box.
@override@JsonKey() final  String voiceDraft;
/// The screenshots chosen on the screenshot step, not yet sent — shown
/// as thumbnails with a remove button until "Analyse my style".
 final  List<PickedImage> _styleShots;
/// The screenshots chosen on the screenshot step, not yet sent — shown
/// as thumbnails with a remove button until "Analyse my style".
@override@JsonKey() List<PickedImage> get styleShots {
  if (_styleShots is EqualUnmodifiableListView) return _styleShots;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_styleShots);
}

@override@JsonKey() final  bool isFinalising;
/// The 18+ step: the declaration is being saved.
@override@JsonKey() final  bool adultSaving;
/// The 18+ step: why the last save did not go.
@override final  String? adultError;
/// Said "I'm under 18": setup stops and the panel offers deletion,
/// log-out, or "I chose this by mistake". Nothing is recorded.
@override@JsonKey() final  bool under18;
/// Under 18: the account is being deleted from the confirm sheet.
@override@JsonKey() final  bool deletingAccount;
/// Under 18: why the last deletion did not go, in one sentence.
@override final  String? deleteError;
/// Under 18: the server asked for the account's password, so the confirm
/// sheet shows "Your Plexaverse password" (the web's needsPassword).
@override@JsonKey() final  bool deleteNeedsPassword;
/// Under 18: the account is deleted — "Your account is deleted." over
/// everything, and one way out. Signed out only from there, so the
/// screen is seen.
@override@JsonKey() final  bool accountDeleted;
/// The LinkedIn PDF that could not be used, shown as its own card with
/// "Choose another file" and "Type my role instead".
@override final  CvReadFailure? cvFailure;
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
@override@JsonKey() final  bool connectFailed;
/// The user said yes to Plexa reading their existing LinkedIn posts
/// (`style_learning`, asked at sign-up). The connect line promises that
/// learning only then; while the ledger loads, or cannot be read, it says
/// the shorter line — the web's `learnsFromPosts`.
@override@JsonKey() final  bool learnsFromPosts;
/// The connected LinkedIn profile's name, for the web's
/// "Connected as {name}" line.
@override final  String? linkedinName;
/// What the plan step offers. Null until the region and the autopay
/// switch have both been read — the button stays disabled until then,
/// because a guess here does not fail, it succeeds at the wrong price.
@override final  PlanOffer? planOffer;
/// The region or the autopay switch could not be read. The step offers a
/// retry and nothing else: starting without them could put the user on
/// the wrong plan.
@override@JsonKey() final  bool planOfferFailed;
/// What the State picker starts on — the State on record, else the
/// server's reading of the region. Never saved until the buyer taps.
@override final  String? billingStatePreset;
/// A State is being saved (the State step, or the plan step's inline
/// ask).
@override@JsonKey() final  bool billingStateSaving;
/// Why the last State save did not go through, in one sentence.
@override final  String? billingStateError;
/// The plan step's button found no State on record — the State step
/// stepped aside because a read failed — so the panel asks it inline,
/// and the checkout runs once it is saved. Never a wall: an unreadable
/// State lets the payment go ahead.
@override@JsonKey() final  bool planAskingState;
/// The Razorpay sheet is open, or its result is being verified.
@override@JsonKey() final  bool planBusy;
/// Why the last attempt did not finish, in one sentence. Not set when the
/// sheet was simply closed.
@override final  String? planError;
/// A UPI AutoPay sheet was opened on this step and did not finish —
/// closed, or failed. The panel then names the way out, since the step
/// has no skip and a UPI app that never opened looks exactly like this.
@override@JsonKey() final  bool planSheetUnfinished;
/// The UPI app took the registration and the bank is still confirming
/// it (LandingOnbPayInterrupted "Bank still confirming"). The step's job
/// is done — paying again would be a second payment — so the panel says
/// so and "Carry on with setup" moves on.
@override@JsonKey() final  bool planConfirming;
@override@JsonKey() final  bool finaliseError;
/// Why the last finish did not save — the card's first sentence.
@override final  FinishFailureKind? finaliseFailureKind;
/// The answers of the failed finish are kept on this phone, so the card
/// offers "Finish later" (the web's `finaliseFailure.kept`).
@override@JsonKey() final  bool finaliseKept;
/// "Finish later" was chosen after a failed finish: the screen says the
/// answers are kept and offers Log out / "Try again now".
@override@JsonKey() final  bool finishLater;
/// A way back in (the web's `resume`): the "Done so far" lines read from
/// what the server holds, drawn above the "Welcome back" divider. Empty
/// for a finish kept on this phone (the divider alone); null on an
/// ordinary run.
 final  List<String>? _resumeDone;
/// A way back in (the web's `resume`): the "Done so far" lines read from
/// what the server holds, drawn above the "Welcome back" divider. Empty
/// for a finish kept on this phone (the divider alone); null on an
/// ordinary run.
@override List<String>? get resumeDone {
  final value = _resumeDone;
  if (value == null) return null;
  if (_resumeDone is EqualUnmodifiableListView) return _resumeDone;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// The preferences write succeeded. The page watches this and hands over to
/// the router; nothing else is allowed to navigate.
@override@JsonKey() final  bool completed;
/// The user has sent at least one message. Only used to drop the "Tap to
/// send" hint above the first chip row, exactly as the web does.
@override@JsonKey() final  bool hasUserSent;
/// The greeting name. Null until `/auth/me` answers; the greeting falls
/// back to "there" the way the web's does with a nameless session.
@override final  String? firstName;

/// Create a copy of OnboardingChatState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OnboardingChatStateCopyWith<_OnboardingChatState> get copyWith => __$OnboardingChatStateCopyWithImpl<_OnboardingChatState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OnboardingChatState&&const DeepCollectionEquality().equals(other._messages, _messages)&&(identical(other.step, step) || other.step == step)&&(identical(other.isBotTyping, isBotTyping) || other.isBotTyping == isBotTyping)&&(identical(other.answers, answers) || other.answers == answers)&&(identical(other.voiceDraft, voiceDraft) || other.voiceDraft == voiceDraft)&&const DeepCollectionEquality().equals(other._styleShots, _styleShots)&&(identical(other.isFinalising, isFinalising) || other.isFinalising == isFinalising)&&(identical(other.adultSaving, adultSaving) || other.adultSaving == adultSaving)&&(identical(other.adultError, adultError) || other.adultError == adultError)&&(identical(other.under18, under18) || other.under18 == under18)&&(identical(other.deletingAccount, deletingAccount) || other.deletingAccount == deletingAccount)&&(identical(other.deleteError, deleteError) || other.deleteError == deleteError)&&(identical(other.deleteNeedsPassword, deleteNeedsPassword) || other.deleteNeedsPassword == deleteNeedsPassword)&&(identical(other.accountDeleted, accountDeleted) || other.accountDeleted == accountDeleted)&&(identical(other.cvFailure, cvFailure) || other.cvFailure == cvFailure)&&(identical(other.connectFailed, connectFailed) || other.connectFailed == connectFailed)&&(identical(other.learnsFromPosts, learnsFromPosts) || other.learnsFromPosts == learnsFromPosts)&&(identical(other.linkedinName, linkedinName) || other.linkedinName == linkedinName)&&(identical(other.planOffer, planOffer) || other.planOffer == planOffer)&&(identical(other.planOfferFailed, planOfferFailed) || other.planOfferFailed == planOfferFailed)&&(identical(other.billingStatePreset, billingStatePreset) || other.billingStatePreset == billingStatePreset)&&(identical(other.billingStateSaving, billingStateSaving) || other.billingStateSaving == billingStateSaving)&&(identical(other.billingStateError, billingStateError) || other.billingStateError == billingStateError)&&(identical(other.planAskingState, planAskingState) || other.planAskingState == planAskingState)&&(identical(other.planBusy, planBusy) || other.planBusy == planBusy)&&(identical(other.planError, planError) || other.planError == planError)&&(identical(other.planSheetUnfinished, planSheetUnfinished) || other.planSheetUnfinished == planSheetUnfinished)&&(identical(other.planConfirming, planConfirming) || other.planConfirming == planConfirming)&&(identical(other.finaliseError, finaliseError) || other.finaliseError == finaliseError)&&(identical(other.finaliseFailureKind, finaliseFailureKind) || other.finaliseFailureKind == finaliseFailureKind)&&(identical(other.finaliseKept, finaliseKept) || other.finaliseKept == finaliseKept)&&(identical(other.finishLater, finishLater) || other.finishLater == finishLater)&&const DeepCollectionEquality().equals(other._resumeDone, _resumeDone)&&(identical(other.completed, completed) || other.completed == completed)&&(identical(other.hasUserSent, hasUserSent) || other.hasUserSent == hasUserSent)&&(identical(other.firstName, firstName) || other.firstName == firstName));
}


@override
int get hashCode => Object.hashAll([runtimeType,const DeepCollectionEquality().hash(_messages),step,isBotTyping,answers,voiceDraft,const DeepCollectionEquality().hash(_styleShots),isFinalising,adultSaving,adultError,under18,deletingAccount,deleteError,deleteNeedsPassword,accountDeleted,cvFailure,connectFailed,learnsFromPosts,linkedinName,planOffer,planOfferFailed,billingStatePreset,billingStateSaving,billingStateError,planAskingState,planBusy,planError,planSheetUnfinished,planConfirming,finaliseError,finaliseFailureKind,finaliseKept,finishLater,const DeepCollectionEquality().hash(_resumeDone),completed,hasUserSent,firstName]);

@override
String toString() {
  return 'OnboardingChatState(messages: $messages, step: $step, isBotTyping: $isBotTyping, answers: $answers, voiceDraft: $voiceDraft, styleShots: $styleShots, isFinalising: $isFinalising, adultSaving: $adultSaving, adultError: $adultError, under18: $under18, deletingAccount: $deletingAccount, deleteError: $deleteError, deleteNeedsPassword: $deleteNeedsPassword, accountDeleted: $accountDeleted, cvFailure: $cvFailure, connectFailed: $connectFailed, learnsFromPosts: $learnsFromPosts, linkedinName: $linkedinName, planOffer: $planOffer, planOfferFailed: $planOfferFailed, billingStatePreset: $billingStatePreset, billingStateSaving: $billingStateSaving, billingStateError: $billingStateError, planAskingState: $planAskingState, planBusy: $planBusy, planError: $planError, planSheetUnfinished: $planSheetUnfinished, planConfirming: $planConfirming, finaliseError: $finaliseError, finaliseFailureKind: $finaliseFailureKind, finaliseKept: $finaliseKept, finishLater: $finishLater, resumeDone: $resumeDone, completed: $completed, hasUserSent: $hasUserSent, firstName: $firstName)';
}


}

/// @nodoc
abstract mixin class _$OnboardingChatStateCopyWith<$Res> implements $OnboardingChatStateCopyWith<$Res> {
  factory _$OnboardingChatStateCopyWith(_OnboardingChatState value, $Res Function(_OnboardingChatState) _then) = __$OnboardingChatStateCopyWithImpl;
@override @useResult
$Res call({
 List<ChatMessage> messages, OnboardingStep step, bool isBotTyping, OnboardingAnswers answers, String voiceDraft, List<PickedImage> styleShots, bool isFinalising, bool adultSaving, String? adultError, bool under18, bool deletingAccount, String? deleteError, bool deleteNeedsPassword, bool accountDeleted, CvReadFailure? cvFailure, bool connectFailed, bool learnsFromPosts, String? linkedinName, PlanOffer? planOffer, bool planOfferFailed, String? billingStatePreset, bool billingStateSaving, String? billingStateError, bool planAskingState, bool planBusy, String? planError, bool planSheetUnfinished, bool planConfirming, bool finaliseError, FinishFailureKind? finaliseFailureKind, bool finaliseKept, bool finishLater, List<String>? resumeDone, bool completed, bool hasUserSent, String? firstName
});


@override $OnboardingAnswersCopyWith<$Res> get answers;

}
/// @nodoc
class __$OnboardingChatStateCopyWithImpl<$Res>
    implements _$OnboardingChatStateCopyWith<$Res> {
  __$OnboardingChatStateCopyWithImpl(this._self, this._then);

  final _OnboardingChatState _self;
  final $Res Function(_OnboardingChatState) _then;

/// Create a copy of OnboardingChatState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? messages = null,Object? step = null,Object? isBotTyping = null,Object? answers = null,Object? voiceDraft = null,Object? styleShots = null,Object? isFinalising = null,Object? adultSaving = null,Object? adultError = freezed,Object? under18 = null,Object? deletingAccount = null,Object? deleteError = freezed,Object? deleteNeedsPassword = null,Object? accountDeleted = null,Object? cvFailure = freezed,Object? connectFailed = null,Object? learnsFromPosts = null,Object? linkedinName = freezed,Object? planOffer = freezed,Object? planOfferFailed = null,Object? billingStatePreset = freezed,Object? billingStateSaving = null,Object? billingStateError = freezed,Object? planAskingState = null,Object? planBusy = null,Object? planError = freezed,Object? planSheetUnfinished = null,Object? planConfirming = null,Object? finaliseError = null,Object? finaliseFailureKind = freezed,Object? finaliseKept = null,Object? finishLater = null,Object? resumeDone = freezed,Object? completed = null,Object? hasUserSent = null,Object? firstName = freezed,}) {
  return _then(_OnboardingChatState(
messages: null == messages ? _self._messages : messages // ignore: cast_nullable_to_non_nullable
as List<ChatMessage>,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as OnboardingStep,isBotTyping: null == isBotTyping ? _self.isBotTyping : isBotTyping // ignore: cast_nullable_to_non_nullable
as bool,answers: null == answers ? _self.answers : answers // ignore: cast_nullable_to_non_nullable
as OnboardingAnswers,voiceDraft: null == voiceDraft ? _self.voiceDraft : voiceDraft // ignore: cast_nullable_to_non_nullable
as String,styleShots: null == styleShots ? _self._styleShots : styleShots // ignore: cast_nullable_to_non_nullable
as List<PickedImage>,isFinalising: null == isFinalising ? _self.isFinalising : isFinalising // ignore: cast_nullable_to_non_nullable
as bool,adultSaving: null == adultSaving ? _self.adultSaving : adultSaving // ignore: cast_nullable_to_non_nullable
as bool,adultError: freezed == adultError ? _self.adultError : adultError // ignore: cast_nullable_to_non_nullable
as String?,under18: null == under18 ? _self.under18 : under18 // ignore: cast_nullable_to_non_nullable
as bool,deletingAccount: null == deletingAccount ? _self.deletingAccount : deletingAccount // ignore: cast_nullable_to_non_nullable
as bool,deleteError: freezed == deleteError ? _self.deleteError : deleteError // ignore: cast_nullable_to_non_nullable
as String?,deleteNeedsPassword: null == deleteNeedsPassword ? _self.deleteNeedsPassword : deleteNeedsPassword // ignore: cast_nullable_to_non_nullable
as bool,accountDeleted: null == accountDeleted ? _self.accountDeleted : accountDeleted // ignore: cast_nullable_to_non_nullable
as bool,cvFailure: freezed == cvFailure ? _self.cvFailure : cvFailure // ignore: cast_nullable_to_non_nullable
as CvReadFailure?,connectFailed: null == connectFailed ? _self.connectFailed : connectFailed // ignore: cast_nullable_to_non_nullable
as bool,learnsFromPosts: null == learnsFromPosts ? _self.learnsFromPosts : learnsFromPosts // ignore: cast_nullable_to_non_nullable
as bool,linkedinName: freezed == linkedinName ? _self.linkedinName : linkedinName // ignore: cast_nullable_to_non_nullable
as String?,planOffer: freezed == planOffer ? _self.planOffer : planOffer // ignore: cast_nullable_to_non_nullable
as PlanOffer?,planOfferFailed: null == planOfferFailed ? _self.planOfferFailed : planOfferFailed // ignore: cast_nullable_to_non_nullable
as bool,billingStatePreset: freezed == billingStatePreset ? _self.billingStatePreset : billingStatePreset // ignore: cast_nullable_to_non_nullable
as String?,billingStateSaving: null == billingStateSaving ? _self.billingStateSaving : billingStateSaving // ignore: cast_nullable_to_non_nullable
as bool,billingStateError: freezed == billingStateError ? _self.billingStateError : billingStateError // ignore: cast_nullable_to_non_nullable
as String?,planAskingState: null == planAskingState ? _self.planAskingState : planAskingState // ignore: cast_nullable_to_non_nullable
as bool,planBusy: null == planBusy ? _self.planBusy : planBusy // ignore: cast_nullable_to_non_nullable
as bool,planError: freezed == planError ? _self.planError : planError // ignore: cast_nullable_to_non_nullable
as String?,planSheetUnfinished: null == planSheetUnfinished ? _self.planSheetUnfinished : planSheetUnfinished // ignore: cast_nullable_to_non_nullable
as bool,planConfirming: null == planConfirming ? _self.planConfirming : planConfirming // ignore: cast_nullable_to_non_nullable
as bool,finaliseError: null == finaliseError ? _self.finaliseError : finaliseError // ignore: cast_nullable_to_non_nullable
as bool,finaliseFailureKind: freezed == finaliseFailureKind ? _self.finaliseFailureKind : finaliseFailureKind // ignore: cast_nullable_to_non_nullable
as FinishFailureKind?,finaliseKept: null == finaliseKept ? _self.finaliseKept : finaliseKept // ignore: cast_nullable_to_non_nullable
as bool,finishLater: null == finishLater ? _self.finishLater : finishLater // ignore: cast_nullable_to_non_nullable
as bool,resumeDone: freezed == resumeDone ? _self._resumeDone : resumeDone // ignore: cast_nullable_to_non_nullable
as List<String>?,completed: null == completed ? _self.completed : completed // ignore: cast_nullable_to_non_nullable
as bool,hasUserSent: null == hasUserSent ? _self.hasUserSent : hasUserSent // ignore: cast_nullable_to_non_nullable
as bool,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of OnboardingChatState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OnboardingAnswersCopyWith<$Res> get answers {
  
  return $OnboardingAnswersCopyWith<$Res>(_self.answers, (value) {
    return _then(_self.copyWith(answers: value));
  });
}
}

// dart format on
