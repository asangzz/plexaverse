/// What the sign-up screens must show where the caller is — the server's
/// `GET /api/mobile/v1/auth/signup-notice` (web `lib/privacy-region.ts`,
/// CLAUDE.md §12a).
///
/// India: the required "I have read the Privacy Notice …" box. Elsewhere: no
/// box — the "By creating an account, you agree to …" line beside the button,
/// carrying [aiProvidersLine], is the notice, and the Google sign-up skips
/// "One last thing" (the server records ESSENTIAL alone).
class SignupNotice {
  const SignupNotice({
    required this.privacyRegion,
    required this.noticeRequired,
    required this.aiProvidersLine,
    this.noticeVersion,
  });

  factory SignupNotice.fromJson(Map<String, dynamic> json) {
    final bool required_ = json['noticeRequired'] != false;
    final Object? line = json['aiProvidersLine'];
    return SignupNotice(
      privacyRegion: json['privacyRegion'] == 'INTL' ? 'INTL' : 'IN',
      noticeRequired: required_,
      aiProvidersLine: line is String && line.isNotEmpty
          ? line
          : (required_ ? kAiProvidersLineIndia : kAiProvidersLineIntl),
      noticeVersion: json['noticeVersion'] as String?,
    );
  }

  /// The safe default — while the read is in flight, when it fails, and for
  /// an origin with no country: the box, as the server reads an unknown
  /// country as India.
  static const SignupNotice india = SignupNotice(
    privacyRegion: 'IN',
    noticeRequired: true,
    aiProvidersLine: kAiProvidersLineIndia,
  );

  /// `IN` or `INTL`.
  final String privacyRegion;

  /// Draw the required notice box; register and Google sign-up refuse
  /// without it.
  final bool noticeRequired;

  /// The line naming where content goes, word for word from the server.
  final String aiProvidersLine;

  /// The notice version the server expects (informational: the build sends
  /// its own `kNoticeVersion`, and the server refuses a stale one).
  final String? noticeVersion;
}

/// Web `AI_PROVIDERS_LINE` (lib/privacy-region.ts), word for word.
const String kAiProvidersLineIndia =
    'This includes sending your content to AI providers outside India.';
const String kAiProvidersLineIntl =
    'This includes sending your content to our AI providers.';
