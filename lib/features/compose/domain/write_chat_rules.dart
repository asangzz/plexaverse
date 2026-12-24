/// The chat Write screen's rules — a port of the web's
/// `components/create/chat/write-chat-model.ts`, `lib/slay.ts`'s SLAY check,
/// `lib/audience-brief.ts`'s check of a post for the reader and
/// `components/create/ai-written.ts`. Pure, so each is tested on its own.
library;

import 'write_chat_models.dart';

/// The steps, in the order they come.
enum ChatStep {
  topic,
  structure,
  writing,
  question,
  draft,
  image,
  timing,
  finalCheck,
  saved,
}

bool isPast(ChatStep current, ChatStep step) => current.index > step.index;

// ─── SLAY ──────────────────────────────────────────────────────────────────

class SlayStep {
  const SlayStep(this.key, this.letter, this.name, this.line);
  final String key;
  final String letter;
  final String name;
  final String line;
}

const List<SlayStep> slaySteps = <SlayStep>[
  SlayStep(
    'story',
    'S',
    'Story',
    'A real moment, told specifically: when it happened and one concrete detail.',
  ),
  SlayStep('lesson', 'L', 'Lesson', 'What it taught you, in one or two lines.'),
  SlayStep(
    'actionable',
    'A',
    'Actionable',
    'One step the reader can take today.',
  ),
  SlayStep(
    'you',
    'Y',
    'You',
    "A real question about the reader's own experience, as the last line.",
  ),
];

/// What a post for the reader is made of (the web's `AUDIENCE_PARTS`).
const List<SlayStep> audienceSteps = <SlayStep>[
  SlayStep(
    'problem',
    'P',
    'Problem',
    "Line 1 is the reader's problem or question.",
  ),
  SlayStep(
    'useful',
    'U',
    'Useful',
    'What the reader can do, understand or decide with it.',
  ),
  SlayStep('step', 'S', 'Step', 'One thing to do today.'),
  SlayStep(
    'question',
    'Q',
    'Question',
    "A question about the reader's own experience, as the last line.",
  ),
];

/// The draft's four tags and whether the text has each now: SLAY for the
/// user's own story, else Problem · Useful · Step · Question.
List<(SlayStep, bool)> draftTags(String text, PostStyle style) {
  final bool slay = style == PostStyle.slay;
  final Map<String, bool> has = slay ? localSlay(text) : audienceParts(text);
  return <(SlayStep, bool)>[
    for (final SlayStep s in slay ? slaySteps : audienceSteps)
      (s, has[s.key] ?? false),
  ];
}

final RegExp _timeFrame = RegExp(
  r"\b(yesterday|today|tonight|this (?:morning|week|month|year|quarter)|last (?:night|week|month|year|quarter|monday|tuesday|wednesday|thursday|friday|saturday|sunday|sprint)|(?:a|one|two|three|four|five|six|\d+) (?:days?|weeks?|months?|years?) (?:ago|in|later|into)|(?:on|every|by|until) (?:monday|tuesday|wednesday|thursday|friday|saturday|sunday)|in (?:january|february|march|april|may|june|july|august|september|october|november|december)|(?:january|february|march|april|may|june|july|august|september|october|november|december) \d{4}|in (?:19|20)\d{2}|(?:19|20)\d{2}|my first (?:day|week|month|job|year)|when i (?:was|started|joined|left|moved)|(?:in|on|by|over) (?:one|an?|that|a single) (?:afternoon|morning|evening|night|weekend|day|week)|(?:day|week|month|year) (?:one|two|three|\d+))\b",
  caseSensitive: false,
);
final RegExp _spelledFigure = RegExp(
  r'\b(?:two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|fifteen|twenty|thirty|forty|fifty|sixty|hundred|thousand)\s+(?!of\b|more\b|or\b|and\b)[a-z]{3,}',
  caseSensitive: false,
);
final RegExp _concreteFigure = RegExp(
  r'(?:\d[\d,.]*\s?(?:%|x\b|k\b|m\b|hours?|hrs?|minutes?|mins?|days?|weeks?|months?|people|users|clients|customers|rows|lines|tickets|calls|interviews|applications|followers|views)|[₹$€£]\s?\d|\b\d{2,}\b)',
  caseSensitive: false,
);
final RegExp _lesson = RegExp(
  r"\b(learn(?:ed|t)|lesson|taught me|teaches|realis(?:e|ed)|realiz(?:e|ed)|the point (?:is|was)|what i know now|now i (?:know|always|never)|turns out|that's when i|the takeaway|the truth is|it (?:showed|reminded) me|i (?:stopped|started) (?:\w+ing)|my rule|the rule)\b",
  caseSensitive: false,
);
final RegExp _actionPhrase = RegExp(
  r"\b(try (?:this|it|one|asking|writing|starting|adding)|next time|start (?:with|by)|before you|do this|here'?s (?:how|what to do)|your (?:move|step|turn)|this week,? (?:try|pick|write|ask|block)|tomorrow,? (?:try|pick|write|ask)|today,? (?:try|pick|write|ask|block))\b",
  caseSensitive: false,
);
final RegExp _imperativeStart = RegExp(
  r'^(?:[-→•]\s*|\d+[.)]\s*)?(?:try|start|stop|ask|write|pick|block|book|add|cut|keep|open|list|send|set|test|track|make|use|share|check|plan|swap|drop|note|map|run|read|talk|tell|say|spend|replace|turn|put|take|give|build|save|skip|choose)\b',
  caseSensitive: false,
);
final RegExp _endsWithQuestion = RegExp(
  r'\?(?:["”’'
  "'"
  r')\]»]|\s|[\uFE0E\uFE0F\u200B-\u200D\u2060\u20E3]|\p{Extended_Pictographic}|\p{Emoji_Modifier}|\p{Regional_Indicator})*$',
  unicode: true,
);

/// The SLAY parts a text has now — the server's own rule (lib/slay.ts
/// `slayParts`), so a hand edit updates the tags as it is typed.
Map<String, bool> localSlay(String text) {
  final List<String> lines = _bodyLines(text);
  final bool question =
      lines.isNotEmpty && _endsWithQuestion.hasMatch(lines.last);
  if (lines.isEmpty) {
    return <String, bool>{
      'story': true,
      'lesson': true,
      'actionable': true,
      'you': false,
    };
  }
  final List<String> body = lines.sublist(0, lines.length - 1);
  final String joined = body.join('\n');
  final bool story =
      _timeFrame.hasMatch(joined) ||
      _concreteFigure.hasMatch(joined) ||
      _spelledFigure.hasMatch(joined);
  final bool lesson = _lesson.hasMatch(joined);
  return <String, bool>{
    'story': story,
    'lesson': lesson,
    'actionable': _hasActionStep(body),
    'you': question,
  };
}

List<String> _bodyLines(String text) => text
    .replaceAll(RegExp(r'\r\n?'), '\n')
    .split('\n')
    .map((String l) => l.trim())
    .where((String l) => l.isNotEmpty)
    .toList();

/// Does one of these lines give the reader something to do?
bool _hasActionStep(List<String> lines) =>
    _actionPhrase.hasMatch(lines.join('\n')) ||
    lines.any((String l) => _imperativeStart.hasMatch(l));

/// "I/O" and "i.e." are not the author.
final RegExp _opensOnSelf = RegExp(
  r"^(?:i(?![/.]\w)|i['’](?:m|ve|d|ll)|my|me|we|we['’](?:re|ve|d|ll)|our)\b",
  caseSensitive: false,
);

/// The parts a post for the reader has now — the server's own rule
/// (lib/audience-brief.ts `audienceParts`).
Map<String, bool> audienceParts(String text) {
  final List<String> lines = _bodyLines(text);
  return <String, bool>{
    'problem': lines.isNotEmpty && !_opensOnSelf.hasMatch(lines.first),
    'useful': lines.length >= 5,
    'step':
        lines.isNotEmpty && _hasActionStep(lines.sublist(0, lines.length - 1)),
    'question': lines.isNotEmpty && _endsWithQuestion.hasMatch(lines.last),
  };
}

// ─── Rewrites ──────────────────────────────────────────────────────────────

class Segment {
  const Segment(this.text, {required this.changed});
  final String text;
  final bool changed;
}

/// The text cut into runs, the ones Plexa changed marked. Spans out of range
/// or overlapping are clipped, never thrown on.
List<Segment> highlightSegments(String text, List<ChangedSpan> changes) {
  int clamp(int v) => v < 0 ? 0 : (v > text.length ? text.length : v);
  final List<ChangedSpan> spans =
      changes
          .map((ChangedSpan c) => ChangedSpan(clamp(c.start), clamp(c.end)))
          .where((ChangedSpan c) => c.end > c.start)
          .toList()
        ..sort((ChangedSpan a, ChangedSpan b) => a.start.compareTo(b.start));
  final List<Segment> out = <Segment>[];
  int at = 0;
  for (final ChangedSpan s in spans) {
    final int start = s.start > at ? s.start : at;
    if (s.end <= start) continue;
    if (start > at) out.add(Segment(text.substring(at, start), changed: false));
    out.add(Segment(text.substring(start, s.end), changed: true));
    at = s.end;
  }
  if (at < text.length || out.isEmpty) {
    out.add(Segment(text.substring(at), changed: false));
  }
  return out.where((Segment s) => s.text.isNotEmpty).toList(growable: false);
}

/// "Done. I changed 3 places — marked in your post above."
String changedLine(int count) {
  if (count <= 0) {
    return 'I kept the words as they were. Tell me more about what to change.';
  }
  return 'Done. I changed ${count == 1 ? 'one place' : '$count places'} — marked in your post above.';
}

// ─── Times ─────────────────────────────────────────────────────────────────

/// How close to now a time still counts as to come.
const Duration timingSlack = Duration(minutes: 1);

/// Has this option passed — judged NOW, not when the times were fetched.
bool optionPassed(TimingOption o, DateTime now) {
  if (o.past) return true;
  final DateTime? t = DateTime.tryParse(o.at);
  return t == null || !t.isAfter(now.add(timingSlack));
}

List<TimingOption> withLivePast(List<TimingOption> options, DateTime now) =>
    <TimingOption>[
      for (final TimingOption o in options)
        optionPassed(o, now) == o.past ? o : o.withPast(optionPassed(o, now)),
    ];

/// The recommended option if it has not passed, else the first still to come.
String? defaultTimingId(List<TimingOption> options) {
  for (final TimingOption o in options) {
    if (o.recommended && !o.past) return o.id;
  }
  for (final TimingOption o in options) {
    if (!o.past) return o.id;
  }
  return null;
}

/// "5:30 pm" from "17:30".
String clockLabel(String hm) {
  final RegExpMatch? m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(hm.trim());
  if (m == null) return hm;
  final int h = int.parse(m.group(1)!);
  final String suffix = h >= 12 ? 'pm' : 'am';
  final int h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m.group(2)} $suffix';
}

/// Today's date (`YYYY-MM-DD`) in the user's preference zone, read off a
/// time option: its `at` is the instant and its `localTime` the clock in that
/// zone, so their difference is the zone's offset. The app carries no zone
/// database; the web reads the zone by name (`savedLine`). Null when the
/// option cannot be read.
String? zoneTodayIso(TimingOption o, DateTime now) {
  final DateTime? at = DateTime.tryParse(o.at)?.toUtc();
  final RegExpMatch? m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(o.localTime);
  if (at == null || m == null) return null;
  final int local = int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
  int offset = local - (at.hour * 60 + at.minute);
  if (offset > 14 * 60) offset -= 24 * 60;
  if (offset < -12 * 60) offset += 24 * 60;
  final DateTime t = now.toUtc().add(Duration(minutes: offset));
  return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}

/// The option's mono kicker.
String timingKicker(TimingOption o) {
  final String base = switch (o.id) {
    'planner' => 'Your planner slot',
    'later' => 'Later today',
    _ => 'This evening',
  };
  return o.recommended ? '$base · Recommended' : base;
}

// ─── Lines ─────────────────────────────────────────────────────────────────

/// Plexa's first line on a planner day.
String planLine(WritePlannedDay planned) {
  final String shape = planned.structureName != null
      ? ', in the shape “${planned.structureName}”'
      : '';
  return planned.idea != null
      ? 'Your plan for ${planned.weekday} is “${planned.idea!.label}”$shape. Shall I write it, or would you like a different topic?'
      : 'For ${planned.weekday} I’d write something useful to your readers, from your field and experience$shape. Shall I, or would you like a different topic?';
}

/// The planner slot a saved chat post goes on (`POST /posts` `planSlot`). A
/// post from the user's own words is on its day as their story; one from their
/// field names no idea, and the day drops the topic it was planned with (the
/// web's `planSlotOf`).
Map<String, dynamic> planSlotOf(Map<String, dynamic> day, WriteDraft? draft) {
  final WriteIdea? idea =
      draft?.idea ??
      (draft?.style == PostStyle.slay
          ? WriteIdea(
              key: 'own_words',
              source: IdeaSource.storyThisWeek,
              label: (draft!.posterTitle ?? '').trim().isEmpty
                  ? 'Your story'
                  : draft.posterTitle!.trim(),
            )
          : null);
  return <String, dynamic>{
    ...day,
    if (idea != null) 'idea': idea.toPlanSlotIdea(),
  };
}

const List<String> _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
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

/// The saved post's line, in the timing answer's own words.
/// `todayIso` is today's date in the user's preference zone.
String savedLine({
  required bool approved,
  String? localTime,
  String? dateIso,
  String? todayIso,
}) {
  if (!approved || localTime == null) {
    return 'Saved as a draft. It’s in Posts whenever you want it.';
  }
  final String time = clockLabel(localTime);
  final RegExpMatch? m = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})$',
  ).firstMatch(dateIso ?? '');
  if (m == null) return 'Approved. It goes out at $time.';
  if (todayIso == dateIso) return 'Approved. It goes out at $time today.';
  final DateTime d = DateTime.utc(
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    int.parse(m.group(3)!),
  );
  return 'Approved. It goes out at $time on ${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}.';
}

/// Where the chat returns after a write failed.
ChatStep stepAfterFailedWrite({
  required bool hasDraft,
  required bool hasMaterial,
}) {
  if (hasDraft) return ChatStep.draft;
  return hasMaterial ? ChatStep.structure : ChatStep.topic;
}

/// The one short line a screen reader hears for each step.
String stepAnnouncement(ChatStep step, String? question) => switch (step) {
  ChatStep.structure => 'Plexa is choosing a shape for it.',
  ChatStep.writing => 'Writing your post…',
  ChatStep.question => question ?? 'Plexa has a question.',
  ChatStep.draft => 'Here’s your post.',
  ChatStep.image => 'Add an image?',
  ChatStep.timing => 'When should it go out?',
  ChatStep.finalCheck => 'Here’s how it looks on LinkedIn.',
  _ => '',
};

/// "Nothing this week" — the web's `NOTHING_THIS_WEEK` (lib/idea-pool.ts).
const String nothingThisWeek = 'Nothing happened this week';

// ─── The "Written by Plexa" marker ─────────────────────────────────────────

const int keptRunWords = 5;

List<String> _wordsOf(String text) => RegExp(
  r"[\p{L}\p{N}']+",
  unicode: true,
).allMatches(text.toLowerCase()).map((RegExpMatch m) => m.group(0)!).toList();

/// True while some of the AI's text survives in the draft.
bool keepsAiText(String content, String aiText) {
  final List<String> draft = _wordsOf(content);
  final List<String> ai = _wordsOf(aiText);
  if (draft.isEmpty || ai.isEmpty) return false;
  if (ai.length < keptRunWords) {
    return ' ${draft.join(' ')} '.contains(' ${ai.join(' ')} ');
  }
  final Set<String> runs = <String>{
    for (int i = 0; i + keptRunWords <= draft.length; i++)
      draft.sublist(i, i + keptRunWords).join(' '),
  };
  for (int i = 0; i + keptRunWords <= ai.length; i++) {
    if (runs.contains(ai.sublist(i, i + keptRunWords).join(' '))) return true;
  }
  return false;
}

/// What a save sends as `aiWritten` / `aiEdited` (the web's
/// `aiWrittenMarker`, components/create/ai-written.ts).
///
/// [openedAiText] is a post opened from Posts that Plexa wrote and the
/// person had already edited: the AI's own text is not kept, so the text as
/// opened stands in for it.
({bool aiWritten, bool aiEdited}) aiWrittenMarker(
  String content,
  String? aiBaseline, {
  String? openedAiText,
}) {
  if (content.trim().isEmpty) return (aiWritten: false, aiEdited: false);
  if (aiBaseline != null) {
    if (content == aiBaseline) return (aiWritten: true, aiEdited: false);
    final bool kept = keepsAiText(content, aiBaseline);
    return (aiWritten: kept, aiEdited: kept);
  }
  if (openedAiText != null) {
    final bool kept = keepsAiText(content, openedAiText);
    return (aiWritten: kept, aiEdited: kept);
  }
  return (aiWritten: false, aiEdited: false);
}

/// Structures by category, in the week's order; those with none last.
List<({StructureRole? role, List<WriteStructure> items})> structuresByRole(
  List<WriteStructure> all,
) {
  final List<({StructureRole? role, List<WriteStructure> items})> rows =
      <({StructureRole? role, List<WriteStructure> items})>[
        for (final StructureRole r in StructureRole.values)
          (
            role: r,
            items: all.where((WriteStructure s) => s.role == r).toList(),
          ),
        (
          role: null,
          items: all.where((WriteStructure s) => s.role == null).toList(),
        ),
      ];
  return rows
      .where(
        (({StructureRole? role, List<WriteStructure> items}) r) =>
            r.items.isNotEmpty,
      )
      .toList();
}
