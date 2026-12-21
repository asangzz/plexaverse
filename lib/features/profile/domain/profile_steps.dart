/// The LinkedIn profile steps — the headline, the About, the banner and the
/// free guide the learner writes here and puts on LinkedIn themselves
/// (LinkedIn's API cannot edit a profile). The first-week profile levels
/// (`/api/mobile/v1/contest/tasks/profile`) and Plexa's helpers
/// (`/api/mobile/v1/profile-steps/**`), with the web's words and small rules
/// (components/contest/tasks/profile/model.ts, lib/habit-levels.ts).
library;

String? _str(Object? v) => v is String && v.trim().isNotEmpty ? v : null;

/// The four steps, in order.
const List<String> profileStepOrder = <String>[
  'headline',
  'about',
  'banner',
  'guide',
];

/// Each step's title (lib/habit-levels.ts PROFILE_STEP_TITLES).
String profileStepTitle(String step) => switch (step) {
  'headline' => 'Write your headline',
  'about' => 'Rewrite your About',
  'banner' => 'Update your banner',
  'guide' => 'Feature your free guide',
  _ => 'Your profile',
};

/// The step pill's word ("Headline · 1 of 4").
String profileStepWord(String step) => switch (step) {
  'headline' => 'Headline',
  'about' => 'About',
  'banner' => 'Banner',
  'guide' => 'Free guide',
  _ => 'Profile',
};

/// One step of the first week, on the round's calendar.
class ProfileLevelStep {
  const ProfileLevelStep({
    required this.step,
    required this.done,
    this.dayKey = '',
    this.day = 0,
    this.when = 'today',
  });

  final String step;
  final bool done;
  final String dayKey;
  final int day;

  /// `past` | `today` | `ahead`.
  final String when;
}

/// `GET /contest/tasks/profile` — the four steps, their days and the
/// learner's saved words (the web's ProfileLevelsView).
class ProfileLevelsView {
  const ProfileLevelsView({
    this.steps = const <ProfileLevelStep>[],
    this.headline,
    this.about,
    this.hasGuide = false,
    this.guideTitle,
  });

  factory ProfileLevelsView.fromJson(Map<String, dynamic> j) =>
      ProfileLevelsView(
        steps: <ProfileLevelStep>[
          if (j['steps'] is List)
            for (final Object? s in j['steps'] as List)
              if (s is Map && s['step'] is String)
                ProfileLevelStep(
                  step: s['step'] as String,
                  done: s['done'] == true,
                  dayKey: (s['dayKey'] as String?) ?? '',
                  day: (s['day'] as num?)?.toInt() ?? 0,
                  when: (s['when'] as String?) ?? 'today',
                ),
        ],
        headline: _str(j['headline']),
        about: _str(j['about']),
        hasGuide: j['hasGuide'] == true,
        guideTitle: _str(j['guideTitle']),
      );

  final List<ProfileLevelStep> steps;
  final String? headline;
  final String? about;
  final bool hasGuide;
  final String? guideTitle;

  ProfileLevelStep? rowOf(String step) {
    for (final ProfileLevelStep s in steps) {
      if (s.step == step) return s;
    }
    return null;
  }

  /// Done? From the round's rows; with no round, from what is saved (the
  /// banner cannot be known). The web's `stepDone`.
  bool isDone(String step) {
    if (step == 'guide' && hasGuide) return true;
    final ProfileLevelStep? row = rowOf(step);
    if (row != null) return row.done;
    if (steps.isNotEmpty) return false;
    if (step == 'headline') return headline != null;
    if (step == 'about') return about != null;
    return false;
  }

  /// Its day has come (or there is no round, so every step is open; a
  /// round that does not list the step does not offer it).
  bool isOpen(String step) {
    final ProfileLevelStep? row = rowOf(step);
    if (row == null) return steps.isEmpty;
    return row.when != 'ahead';
  }

  bool isToday(String step) => rowOf(step)?.when == 'today';

  /// The next step after [step] (then before it) not done whose day has come
  /// — from the Profile page every step is open ([anyDay]).
  String? nextAfter(String step, {bool anyDay = false}) {
    final int i = profileStepOrder.indexOf(step);
    final List<String> order = <String>[
      ...profileStepOrder.skip(i + 1),
      ...profileStepOrder.take(i < 0 ? 0 : i),
    ];
    for (final String s in order) {
      if (!isDone(s) && (anyDay || isOpen(s))) return s;
    }
    return null;
  }

  /// A bare open: today's step when it is not done, else the first open one.
  String firstStep() {
    for (final ProfileLevelStep s in steps) {
      if (s.when == 'today' && !isDone(s.step)) return s.step;
    }
    for (final String s in profileStepOrder) {
      if (!isDone(s) && isOpen(s)) return s;
    }
    return 'headline';
  }
}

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
                length:
                    (r['length'] as num?)?.toInt() ??
                    charCount((r['text'] as String).trim()),
              ),
      ],
    );
  }

  final String headline;
  final Map<String, HeadlineCheck> checks;
  final List<HeadlineRewrite> rewrites;
}

/// The checks in the formula's order.
const List<String> headlineCheckOrder = <String>[
  'what',
  'proof',
  'number',
  'length',
];

/// The grade's names for its checks (HEADLINE_PART_WORD).
const Map<String, String> headlineCheckName = <String, String>{
  'what': 'What I do, who I help',
  'proof': 'Proof',
  'number': 'A number',
  'length': 'Length',
};

/// A part's short name on a card's meta line (PART_SHORT).
const Map<String, String> headlinePartShort = <String, String>{
  'what': 'What I do',
  'proof': 'Proof',
  'number': 'Number',
};

/// LinkedIn's limits.
const int headlineMax = 220;
const int aboutMax = 2600;
const int bannerLineMax = 60;
const int refineInstructionMax = 300;

/// Characters as LinkedIn counts them (code points).
int charCount(String text) => text.runes.length;

String _n(int n) {
  final String s = n.toString();
  final StringBuffer b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// "594 of 2,600".
String countOf(int n, int max) => '${_n(n)} of ${_n(max)}';

/// "What I do · Proof · 172 of 220" — the web's `rewriteMeta`.
String rewriteMeta(List<String> parts, int length) => <String>[
  for (final String p in parts)
    if (headlinePartShort[p] != null) headlinePartShort[p]!,
  '${_n(length)} of $headlineMax',
].join(' · ');

/// "What I do · 30 characters" — a banner card's meta.
String bannerMeta(String part, int length) =>
    '${headlinePartShort[part] ?? 'What I do'} · ${_n(length)} '
    '${length == 1 ? 'character' : 'characters'}';

const List<String> _countWord = <String>[
  'No',
  'One',
  'Two',
  'Three',
  'Four',
  'Five',
  'Six',
];

String countWord(int n) =>
    n >= 0 && n < _countWord.length ? _countWord[n] : _n(n);

/// Plexa's line over the rewrites.
String rewritesLine(int n) {
  const String tail =
      'I never add a credential or a figure you did not give me.';
  if (n == 1) return 'One rewrite, built only from what you told me. $tail';
  return '${countWord(n)} rewrites, built only from what you told me. $tail';
}

/// Plexa's banner line: as many lines as were drafted.
String bannerLinesLine(int n, {required bool fromHeadline}) {
  final String source = fromHeadline
      ? 'your own headline'
      : 'your own material';
  if (n == 1) return 'One line, from $source.';
  return '${countWord(n)} lines, each from $source. Pick one.';
}

/// The banner's line when none was drafted: the headline's first part.
String bannerFallbackLine(String? headline) {
  final String? first = headline?.split('|').first.trim();
  return first == null || first.isEmpty ? 'Your line shows here' : first;
}

/// An About split into its paragraphs, each trimmed, none empty.
List<String> paragraphsOf(String text) => text
    .replaceAll('\r\n', '\n')
    .split(RegExp(r'\n\s*\n'))
    .map((String p) => p.trim())
    .where((String p) => p.isNotEmpty)
    .toList();

/// One banner line and the part of the formula it says.
class BannerLine {
  const BannerLine({required this.text, required this.part});

  final String text;
  final String part;
}

/// One of Plexa's checks of her About draft.
class AboutCheck {
  const AboutCheck({required this.key, required this.pass, this.note = ''});

  final String key;
  final bool pass;
  final String note;
}

/// The About checks' names (ABOUT_CHECK_WORD).
const Map<String, String> aboutCheckName = <String, String>{
  'problem': 'Opens with the reader’s problem',
  'result': 'One result anyone could check',
  'next': 'Says what to do next',
};

/// `POST /profile-steps/draft {step: about}`.
class AboutDraft {
  const AboutDraft({required this.text, this.checks = const <AboutCheck>[]});

  final String text;
  final List<AboutCheck> checks;
}

/// `POST /profile-steps/refine` — the changed text; a banner line's part.
class RefinedText {
  const RefinedText({required this.text, this.part});

  final String text;
  final String? part;
}

/// The refusal of a step's call, in the server's words, with its code
/// (`NO_HEADLINE`, `NO_MATERIAL`, …). A plan refusal is thrown as the
/// PlanRefusal itself.
class ProfileStepFailure implements Exception {
  const ProfileStepFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}
