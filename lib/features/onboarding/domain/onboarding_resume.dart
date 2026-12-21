/// Onboarding's way back in — the web's `lib/onboarding-resume.ts`
/// (LandingOnbResume: "Welcome back", "Setup could not be saved",
/// "Finish later").
///
/// TWO KINDS OF "WELCOME BACK", BOTH FROM WHAT IS REALLY KEPT.
///
/// 1. The steps up to the plan. Nothing saves an onboarding "position", but
///    every one of those steps leaves a fact the server holds: the 18+
///    declaration, a connected LinkedIn account, the GST State, the plan. An
///    account that has all the ones it needs starts at the profile import
///    with a "Done so far" list read from those facts — never from a guess.
///
/// 2. The finish. The answers after the plan (the PDF's profile, the role,
///    the company's details) live in the app until the last step saves them.
///    When that save fails they are kept ON THIS PHONE (secure storage,
///    keyed by the account) so "Finish later" is true: the next sign-in on
///    this phone opens at Finishing up and saves them again. They are never
///    sent anywhere new, they are dropped once saved, and they expire after
///    [kFinishDraftTtl]. Copy says "on this device", never "with us".
library;

import 'dart:convert';

import '../../pricing/domain/autopay.dart';
import 'onboarding_answers.dart';
import 'onboarding_inputs.dart';
import 'onboarding_step.dart';

/// A week: long enough for "later", short enough not to keep a CV lying
/// around. The web's `FINISH_DRAFT_TTL_MS`.
const Duration kFinishDraftTtl = Duration(days: 7);

/// The kept answers of a finish that failed.
class FinishDraft {
  const FinishDraft({
    required this.userId,
    required this.savedAt,
    required this.answers,
  });

  final String userId;
  final DateTime savedAt;
  final OnboardingAnswers answers;

  bool expired(DateTime now) => now.difference(savedAt) > kFinishDraftTtl;

  String encode() => jsonEncode(<String, dynamic>{
    'v': 1,
    'userId': userId,
    'savedAt': savedAt.toUtc().toIso8601String(),
    'answers': answersToJson(answers),
  });

  /// Null for anything malformed — a draft this build cannot read is
  /// dropped, never half-used.
  static FinishDraft? decode(String raw) {
    try {
      final Object? json = jsonDecode(raw);
      if (json is! Map<String, dynamic> || json['v'] != 1) return null;
      final Object? userId = json['userId'];
      final DateTime? savedAt = json['savedAt'] is String
          ? DateTime.tryParse(json['savedAt'] as String)
          : null;
      final Object? answers = json['answers'];
      if (userId is! String || savedAt == null) return null;
      if (answers is! Map<String, dynamic>) return null;
      final OnboardingAnswers? parsed = answersFromJson(answers);
      if (parsed == null) return null;
      return FinishDraft(userId: userId, savedAt: savedAt, answers: parsed);
    } on Object {
      return null;
    }
  }
}

/// Every answer the finish sends, kept whole so a later sign-in sends
/// exactly it (the preferences write AND the roadmap seed read them).
Map<String, dynamic> answersToJson(OnboardingAnswers a) => <String, dynamic>{
  'brand': (a.brand ?? BrandChoice.personal).id,
  'usedCvUpload': a.usedCvUpload,
  'cv': ?a.cv?.toJson(),
  'companyPageId': ?a.companyPageId,
  'companyPageName': ?a.companyPageName,
  if (a.companyDoc != null)
    'companyDoc': <String, dynamic>{
      'description': a.companyDoc!.description,
      'industry': a.companyDoc!.industry,
      'tagline': a.companyDoc!.tagline,
      'features': a.companyDoc!.features,
      'website': a.companyDoc!.website,
    },
  'companyLogoUrl': ?a.companyLogoUrl,
  if (a.posterStyle != null)
    'posterStyle': <String, dynamic>{
      'theme': ?a.posterStyle!.theme,
      'primaryColor': ?a.posterStyle!.primaryColor,
      'secondaryColor': ?a.posterStyle!.secondaryColor,
      'layout': ?a.posterStyle!.layout,
    },
};

OnboardingAnswers? answersFromJson(Map<String, dynamic> json) {
  final BrandChoice? brand = switch (json['brand']) {
    'personal' => BrandChoice.personal,
    'company' => BrandChoice.company,
    _ => null,
  };
  if (brand == null) return null;
  Map<String, dynamic>? map(Object? v) => v is Map<String, dynamic> ? v : null;
  String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
  final Map<String, dynamic>? cv = map(json['cv']);
  final Map<String, dynamic>? doc = map(json['companyDoc']);
  final Map<String, dynamic>? poster = map(json['posterStyle']);
  return OnboardingAnswers(
    brand: brand,
    usedCvUpload: json['usedCvUpload'] == true,
    cv: cv == null ? null : ParsedCv.fromJson(cv),
    companyPageId: text(json['companyPageId']),
    companyPageName: text(json['companyPageName']),
    companyDoc: doc == null ? null : CompanyDoc.fromJson(doc),
    companyLogoUrl: text(json['companyLogoUrl']),
    posterStyle: poster == null ? null : PosterStyle.fromJson(poster),
  );
}

/// Why the finish did not save — the web's three sentences.
enum FinishFailureKind {
  offline('You seem to be offline.'),
  noAnswer('Our server did not answer.'),
  server('Something went wrong on our side while saving.');

  const FinishFailureKind(this.sentence);

  final String sentence;
}

/// The card's body: why, then where the answers are — the web's
/// `${reason} ${kept ? … : …}`.
String finishFailureBody(FinishFailureKind kind, {required bool kept}) =>
    '${kind.sentence} ${kept ? 'Every answer you gave is kept on this device.' : 'Your answers are still here while this screen stays open.'}';

/// What is behind someone who came back, read from what the server holds.
class ResumeFacts {
  const ResumeFacts({
    required this.adultDeclared,
    required this.linkedinName,
    required this.hasPlan,
    this.stateLabel,
    this.planLine,
  });

  final bool adultDeclared;

  /// The connected personal LinkedIn account's name, or null with none.
  final String? linkedinName;

  /// "Maharashtra (27)", or null with no State on record.
  final String? stateLabel;
  final bool hasPlan;

  /// The plan's own line, when the billing status says more than "set up".
  final String? planLine;
}

/// Can setup start again at the profile import? Only when every step before
/// it that this account needs is behind it: the declaration, LinkedIn and the
/// plan — the web's `canResumeAtProfile`.
bool canResumeAtProfile({
  required bool adultDeclared,
  required String? linkedinName,
  required bool hasPlan,
}) => adultDeclared && linkedinName != null && hasPlan;

/// The "Done so far" lines as the phone board writes them ("what · how"),
/// in the order the steps were asked — the web's `doneSoFar(…, { phone })`.
List<String> doneSoFar(ResumeFacts f) => <String>[
  if (f.adultDeclared) '18 or older · confirmed',
  if (f.linkedinName != null) 'LinkedIn · connected as ${f.linkedinName}',
  if (f.stateLabel != null) 'GST State · ${f.stateLabel}',
  if (f.hasPlan) f.planLine ?? 'Plan · set up',
];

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

/// "9 Dec", on India time (the web formats these dates in Asia/Kolkata).
String istDayMonth(DateTime when) {
  final DateTime ist = when.toUtc().add(const Duration(hours: 5, minutes: 30));
  return '${ist.day} ${_months[ist.month - 1]}';
}

/// The plan's line from the billing status: a free month and its first
/// debit, or how far the plan runs. Null when the status says nothing more
/// — the web's `planLineFrom(…, { phone: true })`.
String? planLineFrom(AutopayStatus? status) {
  if (status == null) return null;
  if (status.inTrial) {
    final DateTime? next = status.nextChargeAt;
    return next != null
        ? 'Plan · free month started, first debit ${istDayMonth(next)}'
        : 'Plan · free month started';
  }
  final DateTime? until = status.accessUntil;
  if (until != null) return 'Plan · runs until ${istDayMonth(until)}';
  return null;
}
