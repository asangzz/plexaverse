/// The LinkedIn profile steps — the headline, the About and the banner the
/// learner writes here and pastes into LinkedIn (LinkedIn's API cannot edit
/// a profile). The bodies of `/api/mobile/v1/profile-steps/**` (the web's
/// profile-steps service, the first-week profile levels' chats).
library;

String? _str(Object? v) => v is String && v.trim().isNotEmpty ? v : null;

/// `GET /profile-steps` — what is saved, and when.
class ProfileSteps {
  const ProfileSteps({
    this.headline,
    this.about,
    this.headlineSavedAt,
    this.aboutSavedAt,
    this.bannerUpdatedAt,
    this.guideMade = false,
  });

  factory ProfileSteps.fromJson(Map<String, dynamic> j) => ProfileSteps(
    headline: _str(j['headline']),
    about: _str(j['about']),
    headlineSavedAt: DateTime.tryParse(_str(j['headlineSavedAt']) ?? ''),
    aboutSavedAt: DateTime.tryParse(_str(j['aboutSavedAt']) ?? ''),
    bannerUpdatedAt: DateTime.tryParse(_str(j['bannerUpdatedAt']) ?? ''),
    guideMade: j['guideMade'] == true,
  );

  final String? headline;
  final String? about;
  final DateTime? headlineSavedAt;
  final DateTime? aboutSavedAt;
  final DateTime? bannerUpdatedAt;
  final bool guideMade;
}

/// One check of the headline formula: passed, and why.
class HeadlineCheck {
  const HeadlineCheck({required this.pass, required this.note});

  factory HeadlineCheck.fromJson(Object? j) => j is Map
      ? HeadlineCheck(pass: j['pass'] == true, note: _str(j['note']) ?? '')
      : const HeadlineCheck(pass: false, note: '');

  final bool pass;
  final String note;
}

/// One rewrite: the text, the formula's parts it carries, its length.
class HeadlineRewrite {
  const HeadlineRewrite({
    required this.text,
    this.parts = const <String>[],
    this.length = 0,
  });

  final String text;
  final List<String> parts;
  final int length;
}

/// `POST /profile-steps/headline-grade`.
class HeadlineGrade {
  const HeadlineGrade({
    required this.headline,
    required this.checks,
    this.rewrites = const <HeadlineRewrite>[],
  });

  factory HeadlineGrade.fromJson(Map<String, dynamic> j) {
    final Object? c = j['checks'];
    final Map<String, dynamic> checks = c is Map
        ? c.cast<String, dynamic>()
        : const <String, dynamic>{};
    return HeadlineGrade(
      headline: (j['headline'] as String?) ?? '',
      checks: <String, HeadlineCheck>{
        for (final String k in headlineCheckOrder)
          k: HeadlineCheck.fromJson(checks[k]),
      },
      rewrites: <HeadlineRewrite>[
        if (j['rewrites'] is List)
          for (final Object? r in j['rewrites'] as List)
            if (r is Map && _str(r['text']) != null)
              HeadlineRewrite(
                text: (r['text'] as String).trim(),
                parts: <String>[
                  if (r['parts'] is List)
                    for (final Object? p in r['parts'] as List)
                      if (p is String) p,
                ],
                length: (r['length'] as num?)?.toInt() ?? 0,
              ),
      ],
    );
  }

  final String headline;
  final Map<String, HeadlineCheck> checks;
  final List<HeadlineRewrite> rewrites;
}

/// The checks in the formula's order, and their names on screen.
const List<String> headlineCheckOrder = <String>[
  'what',
  'proof',
  'number',
  'length',
];

const Map<String, String> headlineCheckName = <String, String>{
  'what': 'What I do',
  'proof': 'Proof',
  'number': 'Number',
  'length': 'Length',
};

/// LinkedIn's limits.
const int headlineMax = 220;
const int aboutMax = 2600;

/// "What I do · Proof · 172 of 220" — the web's `rewriteMeta`.
String rewriteMeta(List<String> parts, int length) => <String>[
  for (final String p in parts)
    if (headlineCheckName[p] != null) headlineCheckName[p]!,
  '$length of $headlineMax',
].join(' · ');

/// One banner line and the part of the formula it says.
class BannerLine {
  const BannerLine({required this.text, required this.part});

  final String text;
  final String part;
}

/// The refusal of an AI step, in the server's words. [limit] is a plan
/// refusal (no plan, or the period's limit used).
class ProfileStepFailure implements Exception {
  const ProfileStepFailure(this.message, {this.limit = false});

  final String message;
  final bool limit;

  @override
  String toString() => message;
}
