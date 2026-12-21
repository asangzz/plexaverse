import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/auth_repository.dart';

/// What the user decided on the notice.
class ConsentDecision {
  const ConsentDecision({
    required this.acceptedNotice,
    required this.consents,
    this.isAdult = false,
  });

  /// The required, unticked-by-default acceptance. Without it there is no
  /// account — the server refuses, and so does the mock.
  final bool acceptedNotice;

  /// Optional purposes, keyed by the server's purpose string. An absent or
  /// false entry is a refusal, and is recorded as one.
  final Map<String, bool> consents;

  /// "I am 18 or older" — asked on the email sign-up only (the web's
  /// register refuses without it). The Google sign-up asks it in onboarding.
  final bool isAdult;

  bool get isComplete => acceptedNotice;

  ConsentDecision copyWith({
    bool? acceptedNotice,
    Map<String, bool>? consents,
    bool? isAdult,
  }) => ConsentDecision(
    acceptedNotice: acceptedNotice ?? this.acceptedNotice,
    consents: consents ?? this.consents,
    isAdult: isAdult ?? this.isAdult,
  );
}

/// The 18+ box, word for word (web `lib/adult.ts`
/// ADULT_DECLARATION_LABEL / ADULT_DECLARATION_REASON).
const String kAdultLabel = 'I am 18 or older.';
const String kAdultReason = 'Plexaverse is only for people aged 18 or older.';

/// The required notice line, word for word — legal copy, kept aligned with
/// the web's `app/login/LoginClient.tsx` so one notice version means one set
/// of words on both platforms. Drawn in two parts (the AI-providers line in
/// white/62, as the boards draw it); read as this one string.
const String kNoticeLead = 'I have read the ';
const String kNoticeLink = 'Privacy Notice';
const String kNoticeTail =
    ' and agree to Plexaverse creating my account and processing my content '
    'to generate posts. ';
const String kNoticeAiProviders =
    'This includes sending your content to AI providers outside India.';
const String kNoticeLabel =
    '$kNoticeLead$kNoticeLink$kNoticeTail$kNoticeAiProviders';

/// The email sign-up's optional boxes — the purposes the mobile register
/// records (style learning, marketing), worded as the web's sign-up words
/// them (LoginClient / the consent step). Shown everywhere, never ticked.
const List<ConsentPurposeOption> kSignUpPurposes = <ConsentPurposeOption>[
  ConsentPurposeOption(
    purpose: 'style_learning',
    label: 'Read my existing LinkedIn posts so drafts sound like me.',
    required_: false,
  ),
  ConsentPurposeOption(
    purpose: 'marketing',
    label: 'Send me product updates and tips.',
    required_: false,
  ),
];

/// An optional row's words: the web's sign-up words for a purpose it shows
/// there (LoginClient and the Google "One last thing" step,
/// ConsentStepClient), else the server's label. The server's
/// PURPOSE_LABELS are the Settings words ("Read your existing LinkedIn posts
/// to learn your writing voice"); the sign-up says it in the first person.
String signUpPurposeLabel(ConsentPurposeOption p) {
  for (final ConsentPurposeOption known in kSignUpPurposes) {
    if (known.purpose == p.purpose) return known.label;
  }
  return p.label;
}

/// An optional row on the sign-up form, word for word (web `LoginClient.tsx`):
/// "Optional — read my existing LinkedIn posts so drafts sound like me."
String signUpOptionalLine(ConsentPurposeOption p) {
  final String label = signUpPurposeLabel(p);
  if (label.isEmpty) return 'Optional';
  return 'Optional — ${label[0].toLowerCase()}${label.substring(1)}';
}

/// The line under the boxes, word for word (web `LoginClient.tsx`): the
/// deletion clause is part of the DPDP notice, not decoration.
const String kConsentSettingsLine =
    'You can change or withdraw any of these at any time in Settings, and '
    'delete your account and data there too.';

/// The DPDP notice + consent boxes on create account (LandingSignUp) and on
/// the Google sign-up step (LandingAuthStates' "One last thing").
///
/// Three rules this widget exists to enforce, all from s6:
///
///   1. **Nothing is pre-ticked.** A pre-ticked box, or an "by continuing you
///      agree" line, is not the clear affirmative act the Act asks for.
///   2. **The notice comes before collection.** On the Google path this is
///      shown BEFORE any row is written — the server deliberately returns
///      `consent_required` without touching the database.
///   3. **Only what is shown is recorded.** The optional purposes come from
///      the SERVER, so the app cannot record an answer to a question the
///      server never asked.
///
/// The notice box is India's ([noticeRequired], from the server's
/// signup-notice read — the web's `privacy-region.ts`, CLAUDE.md §12a).
/// Outside India it is left out: the terms line beside the button is the
/// notice there.
///
/// Each row is the kit's [LandingCheckRow]: a mono "Required" / "Optional"
/// kicker over the words, "Privacy Notice" a white underlined link to the
/// notice. [compact] is the sign-up board's 13px rows; otherwise the sheet's
/// 14px.
class ConsentBlock extends StatefulWidget {
  const ConsentBlock({
    required this.decision,
    required this.onChanged,
    this.purposes = const <ConsentPurposeOption>[],
    this.onOpenPrivacy,
    this.compact = false,
    this.askAdult = false,
    this.noticeRequired = true,
    super.key,
  });

  final ConsentDecision decision;
  final ValueChanged<ConsentDecision> onChanged;

  /// The optional purposes to offer. Empty on the email path until the server
  /// advertises them; the required acceptance is always shown.
  final List<ConsentPurposeOption> purposes;

  /// Opens the Privacy Notice (the link inside the required line).
  final VoidCallback? onOpenPrivacy;

  final bool compact;

  /// Draw the "I am 18 or older" box first, as the web's sign-up does.
  final bool askAdult;

  /// Draw the required "I have read the Privacy Notice …" box (India).
  final bool noticeRequired;

  @override
  State<ConsentBlock> createState() => _ConsentBlockState();
}

class _ConsentBlockState extends State<ConsentBlock> {
  /// Owned here so it is disposed; one built in `build` leaks per rebuild.
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => widget.onOpenPrivacy?.call();

  @override
  void dispose() {
    _privacyTap.dispose();
    super.dispose();
  }

  void _setAccepted(bool value) =>
      widget.onChanged(widget.decision.copyWith(acceptedNotice: value));

  void _setAdult(bool value) =>
      widget.onChanged(widget.decision.copyWith(isAdult: value));

  void _setPurpose(String purpose, bool value) {
    final Map<String, bool> next = Map<String, bool>.of(
      widget.decision.consents,
    );
    next[purpose] = value;
    widget.onChanged(widget.decision.copyWith(consents: next));
  }

  TextStyle _text(Color color) => LandingType.body(
    widget.compact ? 13 : 14,
    height: widget.compact ? 1.55 : 1.6,
    color: color,
  );

  Widget _kicker(String word) => Text(
    word,
    style: LandingType.mono(13, lineHeight: 18, color: LandingColors.ink62),
  );

  @override
  Widget build(BuildContext context) {
    final Widget notice = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _kicker('Required'),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            style: _text(LandingColors.ink88),
            children: <InlineSpan>[
              const TextSpan(text: kNoticeLead),
              TextSpan(
                text: kNoticeLink,
                recognizer: widget.onOpenPrivacy == null ? null : _privacyTap,
                style: const TextStyle(
                  color: LandingColors.white,
                  decoration: TextDecoration.underline,
                  decorationColor: LandingColors.white,
                ),
              ),
              const TextSpan(text: kNoticeTail),
              TextSpan(
                text: kNoticeAiProviders,
                style: const TextStyle(color: LandingColors.ink62),
              ),
            ],
          ),
        ),
      ],
    );

    final List<ConsentPurposeOption> optional = widget.purposes
        .where((ConsentPurposeOption p) => !p.required_)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.askAdult)
          LandingCheckRow(
            label: 'Required. $kAdultLabel $kAdultReason',
            labelWidget: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _kicker('Required'),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    style: _text(LandingColors.ink88),
                    children: const <InlineSpan>[
                      TextSpan(text: '$kAdultLabel '),
                      TextSpan(
                        text: kAdultReason,
                        style: TextStyle(color: LandingColors.ink62),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            value: widget.decision.isAdult,
            onChanged: _setAdult,
          ),
        if (widget.noticeRequired)
          LandingCheckRow(
            label: 'Required. $kNoticeLabel',
            labelWidget: notice,
            value: widget.decision.acceptedNotice,
            onChanged: _setAccepted,
          ),
        // The sign-up form (compact) says it inline as the live web's
        // LoginClient does: "Optional — read my existing …", at 62%. The
        // Google step's sheet keeps the mono kicker (ConsentStepClient).
        for (final ConsentPurposeOption p in optional)
          if (widget.compact)
            LandingCheckRow(
              label: signUpOptionalLine(p),
              labelWidget: Text(
                signUpOptionalLine(p),
                style: _text(LandingColors.ink62),
              ),
              value: widget.decision.consents[p.purpose] ?? false,
              onChanged: (bool v) => _setPurpose(p.purpose, v),
            )
          else
            LandingCheckRow(
              label: 'Optional. ${signUpPurposeLabel(p)}',
              labelWidget: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _kicker('Optional'),
                  const SizedBox(height: 4),
                  Text(
                    signUpPurposeLabel(p),
                    style: _text(LandingColors.ink88),
                  ),
                ],
              ),
              value: widget.decision.consents[p.purpose] ?? false,
              onChanged: (bool v) => _setPurpose(p.purpose, v),
            ),
        Padding(
          padding: EdgeInsets.only(
            top: widget.compact ? 0 : 4,
            bottom: widget.compact ? 0 : 12,
          ),
          child: Text(
            kConsentSettingsLine,
            style: LandingType.body(
              13,
              height: widget.compact ? 1.65 : 1.6,
              color: LandingColors.ink55,
            ),
          ),
        ),
      ],
    );
  }
}
