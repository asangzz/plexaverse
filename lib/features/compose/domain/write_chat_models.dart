/// The chat Write screen's data — the web's `hooks/queries/useWriteChat.ts`
/// and `hooks/mutations/useWriteChat.ts` types, read from the app's twins of
/// `/api/write/**` and `/api/structures/**` (the mobile envelope's `data`).
///
/// Plain immutable classes with lenient readers: every field the server may
/// leave out has a default, so an older or newer server never breaks a read.
library;

Map<String, dynamic> _obj(Object? v) =>
    v is Map<String, dynamic> ? v : const <String, dynamic>{};
String _str(Object? v) => v is String ? v : '';
String? _strOrNull(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
List<String> _strings(Object? v) => v is List
    ? v.whereType<String>().toList(growable: false)
    : const <String>[];

/// Where an idea comes from — the card's kicker (`IDEA_SOURCE_LABEL`).
enum IdeaSource {
  /// A topic that helps the reader, with its own poster (24 Dec 2026).
  audienceBank('audience_bank', 'For your readers'),
  storyThisWeek('story_this_week', 'Your story this week'),
  storyBank('story_bank', 'From your Substance Bank'),
  experience('experience', 'From your experience'),
  bestPost('best_post', 'Like your best post'),
  structure('structure', 'A proven structure');

  const IdeaSource(this.wire, this.label);
  final String wire;
  final String label;

  static IdeaSource parse(Object? v) => IdeaSource.values.firstWhere(
    (IdeaSource s) => s.wire == v,
    orElse: () => IdeaSource.storyBank,
  );

  /// The source of an idea on the wire. The key decides for a bank topic: the
  /// planner sends its day under a source older builds know (the web's
  /// `slotsForShippedApps`).
  static IdeaSource of(Object? key, Object? source) =>
      isBankKey(key) ? IdeaSource.audienceBank : parse(source);
}

/// Whether an idea's key is an audience bank topic's (`bank:<id>`).
bool isBankKey(Object? key) => key is String && key.startsWith('bank:');

/// How a post is written: for the reader, or the user's own story in SLAY
/// (the web's `PostStyle`, lib/audience-brief.ts).
enum PostStyle {
  slay,
  audience;

  static PostStyle? parse(Object? v) => switch (v) {
    'audience' => PostStyle.audience,
    'slay' => PostStyle.slay,
    _ => null,
  };
}

/// One topic from the idea pool.
class WriteIdea {
  const WriteIdea({
    required this.key,
    required this.source,
    required this.label,
    this.proof = '',
    this.steps = const <String>[],
  });

  factory WriteIdea.fromJson(Map<String, dynamic> j) => WriteIdea(
    key: _str(j['key']),
    source: IdeaSource.of(j['key'], j['source']),
    label: _str(j['label']),
    proof: _str(j['proof']),
    steps: _strings(j['steps']),
  );

  static WriteIdea? read(Object? v) {
    final Map<String, dynamic> j = _obj(v);
    return _str(j['key']).isEmpty ? null : WriteIdea.fromJson(j);
  }

  final String key;
  final IdeaSource source;
  final String label;
  final String proof;
  final List<String> steps;

  Map<String, dynamic> toPlanSlotIdea() => <String, dynamic>{
    'key': key,
    'source': source.wire,
    'label': label,
    'chosen': true,
  };
}

/// A planner day's plan: its idea, or none (written from field and experience).
class WritePlannedDay {
  const WritePlannedDay({required this.weekday, this.idea, this.structureName});

  final String weekday;
  final WriteIdea? idea;
  final String? structureName;
}

/// The idea pool — `GET /write/ideas`.
class WriteIdeas {
  const WriteIdeas({required this.ideas, this.question, this.planned});

  factory WriteIdeas.fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> p = _obj(j['planned']);
    return WriteIdeas(
      ideas: (j['ideas'] is List ? j['ideas'] as List : const <Object?>[])
          .map(WriteIdea.read)
          .whereType<WriteIdea>()
          .toList(growable: false),
      question: _strOrNull(j['question']),
      planned: _str(p['weekday']).isEmpty
          ? null
          : WritePlannedDay(
              weekday: _str(p['weekday']),
              idea: WriteIdea.read(p['idea']),
              structureName: _strOrNull(p['structureName']),
            ),
    );
  }

  final List<WriteIdea> ideas;

  /// Plexa's one question when there is nothing real to write from.
  final String? question;
  final WritePlannedDay? planned;
}

/// The week roles a structure is filed under (Teach / Story / Opinion).
enum StructureRole {
  teach('teach', 'Teach', 'Something worth saving'),
  story('story', 'Story', 'Who you are, with proof'),
  opinion('opinion', 'Opinion', 'What you believe');

  const StructureRole(this.wire, this.label, this.purpose);
  final String wire;
  final String label;
  final String purpose;

  static StructureRole? parse(Object? v) {
    for (final StructureRole r in StructureRole.values) {
      if (r.wire == v) return r;
    }
    return null;
  }
}

/// What a structure is FOR in the week — the web's `structureRole`
/// (lib/idea-pool.ts), read from the hook and the steps' kinds.
StructureRole structureRoleOf(String hookType, List<String> kinds) {
  bool has(String k) => kinds.contains(k);
  switch (hookType) {
    case 'contrarian':
    case 'question':
      return StructureRole.opinion;
    case 'list':
      return StructureRole.teach;
    case 'moment':
    case 'before_after':
    case 'quote':
      return StructureRole.story;
    case 'confession':
    case 'mistake':
      if (has('steps') || has('fix')) return StructureRole.teach;
      return has('contrast') && !has('moment')
          ? StructureRole.opinion
          : StructureRole.story;
    default:
      if (has('moment') || (has('change') && has('result'))) {
        return StructureRole.story;
      }
      if ((has('contrast') || has('rule')) && !has('steps')) {
        return StructureRole.opinion;
      }
      return StructureRole.teach;
  }
}

/// A structure card as `/structures` answers it (StructureView).
class WriteStructure {
  const WriteStructure({
    required this.id,
    required this.name,
    this.role,
    this.hookLabel = '',
    this.sequence = '',
    this.steps = const <String>[],
    this.lengthLine = '',
    this.sourceLine = '',
    this.savedLine,
    this.badge = '',
    this.own = false,
  });

  /// The server's StructureView carries no role: like the web
  /// (`readStructure` in hooks/queries/useWriteChat.ts), it is read from the
  /// hook and the steps' kinds by [structureRoleOf].
  factory WriteStructure.fromJson(Map<String, dynamic> j) {
    final List<Map<String, dynamic>> raw =
        (j['steps'] is List ? j['steps'] as List : const <Object?>[])
            .map(_obj)
            .where((Map<String, dynamic> s) => _str(s['label']).isNotEmpty)
            .toList(growable: false);
    final List<String> labels = raw
        .map((Map<String, dynamic> s) => _str(s['label']))
        .toList(growable: false);
    final String sequence = _str(j['sequence']);
    return WriteStructure(
      id: _str(j['id']),
      name: _str(j['name']),
      role:
          StructureRole.parse(j['role']) ??
          structureRoleOf(
            _str(j['hookType']),
            raw.map((Map<String, dynamic> s) => _str(s['kind'])).toList(),
          ),
      hookLabel: _str(j['hookLabel']),
      sequence: sequence.isNotEmpty ? sequence : labels.join(' → '),
      steps: labels,
      lengthLine: _str(j['lengthLine']),
      sourceLine: _str(j['sourceLine']),
      savedLine: _strOrNull(j['savedLine']),
      badge: _str(j['badge']),
      own: j['own'] == true,
    );
  }

  final String id;
  final String name;
  final StructureRole? role;
  final String hookLabel;
  final String sequence;
  final List<String> steps;
  final String lengthLine;
  final String sourceLine;
  final String? savedLine;
  final String badge;
  final bool own;
}

/// `GET /structures`.
class WriteStructures {
  const WriteStructures({
    this.familyLabel = '',
    this.mine = const <WriteStructure>[],
    this.library = const <WriteStructure>[],
  });

  factory WriteStructures.fromJson(Map<String, dynamic> j) {
    List<WriteStructure> list(Object? v) => (v is List ? v : const <Object?>[])
        .whereType<Map<String, dynamic>>()
        .map(WriteStructure.fromJson)
        .where((WriteStructure s) => s.id.isNotEmpty)
        .toList(growable: false);
    return WriteStructures(
      familyLabel: _str(j['familyLabel']),
      mine: list(j['mine']),
      library: list(j['library']),
    );
  }

  final String familyLabel;
  final List<WriteStructure> mine;
  final List<WriteStructure> library;

  /// Every structure once, the user's own first.
  List<WriteStructure> get all {
    final Set<String> seen = <String>{};
    return <WriteStructure>[
      for (final WriteStructure s in <WriteStructure>[...mine, ...library])
        if (seen.add(s.id)) s,
    ];
  }
}

/// The shape Plexa recommends — `POST /write/shape`.
class ShapePick {
  const ShapePick({required this.structureId, this.reason = ''});

  static ShapePick? read(Object? v) {
    final Map<String, dynamic> j = _obj(v);
    final String id = _str(j['structureId']);
    return id.isEmpty
        ? null
        : ShapePick(structureId: id, reason: _str(j['reason']));
  }

  final String structureId;
  final String reason;
}

/// A draft — `POST /write/draft` (kind 'draft').
class WriteDraft {
  const WriteDraft({
    required this.content,
    this.style = PostStyle.slay,
    this.posterTitle,
    this.firstComment,
    this.idea,
    this.structureLabel,
    this.substanceIds = const <String>[],
  });

  factory WriteDraft.fromJson(Map<String, dynamic> j) => WriteDraft(
    content: _str(j['content']),
    style: PostStyle.parse(j['style']),
    posterTitle: _strOrNull(j['posterTitle']),
    firstComment: _strOrNull(j['firstComment']),
    idea: WriteIdea.read(j['idea']),
    structureLabel: _strOrNull(_obj(j['structure'])['label']),
    substanceIds: _strings(j['substanceIds']),
  );

  final String content;

  /// Which four tags the draft shows (SLAY's when null), and how a rewrite
  /// keeps writing it. Null when the server did not say.
  final PostStyle? style;
  final String? posterTitle;
  final String? firstComment;
  final WriteIdea? idea;
  final String? structureLabel;
  final List<String> substanceIds;

  WriteDraft withContent(String text, {PostStyle? style}) => WriteDraft(
    content: text,
    style: style ?? this.style,
    posterTitle: posterTitle,
    firstComment: firstComment,
    idea: idea,
    structureLabel: structureLabel,
    substanceIds: substanceIds,
  );
}

/// The draft route's answer: a draft, or Plexa's one question (not counted).
sealed class DraftAnswer {
  const DraftAnswer();

  factory DraftAnswer.fromJson(Map<String, dynamic> j) =>
      j['kind'] == 'question'
      ? DraftQuestion(_str(j['question']))
      : DraftWritten(WriteDraft.fromJson(_obj(j['draft'])));
}

class DraftWritten extends DraftAnswer {
  const DraftWritten(this.draft);
  final WriteDraft draft;
}

class DraftQuestion extends DraftAnswer {
  const DraftQuestion(this.question);
  final String question;
}

/// A span of the NEW text a rewrite changed (end exclusive).
class ChangedSpan {
  const ChangedSpan(this.start, this.end);
  final int start;
  final int end;
}

/// `POST /write/rewrite`.
class RewriteResult {
  const RewriteResult({
    required this.content,
    this.changes = const <ChangedSpan>[],
    this.style,
  });

  factory RewriteResult.fromJson(Map<String, dynamic> j) => RewriteResult(
    content: _str(j['content']),
    changes: (j['changes'] is List ? j['changes'] as List : const <Object?>[])
        .map(_obj)
        .where((Map<String, dynamic> c) => c['start'] is int && c['end'] is int)
        .map(
          (Map<String, dynamic> c) =>
              ChangedSpan(c['start'] as int, c['end'] as int),
        )
        .toList(growable: false),
    style: PostStyle.parse(j['style']),
  );

  final String content;
  final List<ChangedSpan> changes;

  /// Null when the server did not say: the draft keeps its own.
  final PostStyle? style;
}

/// One of the three times — `GET /write/timing`.
class TimingOption {
  const TimingOption({
    required this.id,
    required this.at,
    required this.localTime,
    this.recommended = false,
    this.reason = '',
    this.past = false,
  });

  factory TimingOption.fromJson(Map<String, dynamic> j) => TimingOption(
    id: _str(j['id']),
    at: _str(j['at']),
    localTime: _str(j['localTime']),
    recommended: j['recommended'] == true,
    reason: _str(j['reason']),
    past: j['past'] == true,
  );

  /// 'planner' | 'later' | 'evening'.
  final String id;
  final String at;
  final String localTime;
  final bool recommended;
  final String reason;
  final bool past;

  TimingOption withPast(bool value) => TimingOption(
    id: id,
    at: at,
    localTime: localTime,
    recommended: recommended,
    reason: reason,
    past: value,
  );
}

class WriteTiming {
  const WriteTiming({
    required this.dateIso,
    required this.timezone,
    required this.options,
  });

  factory WriteTiming.fromJson(Map<String, dynamic> j) => WriteTiming(
    dateIso: _str(j['dateIso']),
    timezone: _str(j['timezone']),
    options: (j['options'] is List ? j['options'] as List : const <Object?>[])
        .whereType<Map<String, dynamic>>()
        .map(TimingOption.fromJson)
        .toList(growable: false),
  );

  final String dateIso;
  final String timezone;
  final List<TimingOption> options;
}

/// A steal: the structure read from a pasted post or a screenshot (not saved).
class StealResult {
  const StealResult({required this.draft, this.match});

  factory StealResult.fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> m = _obj(j['match']);
    return StealResult(
      draft: _obj(j['draft']),
      match: _str(m['id']).isEmpty ? null : WriteStructure.fromJson(m),
    );
  }

  /// Sent back verbatim to `POST /structures { structure }` to keep it.
  final Map<String, dynamic> draft;

  /// The library structure it matches, when there is one.
  final WriteStructure? match;
}

/// The image the chat post goes out with.
sealed class ChatImage {
  const ChatImage();
}

/// The designed card, drawn on our server (free, never counted).
class ChatCardImage extends ChatImage {
  const ChatCardImage(this.dataUri);
  final String dataUri;
}

/// The user's own photo.
class ChatPhotoImage extends ChatImage {
  const ChatPhotoImage(this.dataUri);
  final String dataUri;
}

/// Text only.
class ChatNoImage extends ChatImage {
  const ChatNoImage();
}

/// What a save sends — `POST /posts` with the chat's additive fields.
class ChatPostToSave {
  const ChatPostToSave({
    required this.content,
    required this.status,
    this.title,
    this.accountId,
    this.imageUrl,
    this.imageThumbUrl,
    this.scheduledFor,
    this.substanceIds = const <String>[],
    this.ideaKey,
    this.aiWritten = true,
    this.aiEdited = false,
    this.planSlot,
  });

  final String content;

  /// 'approved' | 'draft'.
  final String status;
  final String? title;
  final String? accountId;
  final String? imageUrl;
  final String? imageThumbUrl;
  final String? scheduledFor;
  final List<String> substanceIds;

  /// The topic it was written from: a bank topic is not offered again.
  final String? ideaKey;
  final bool aiWritten;
  final bool aiEdited;
  final Map<String, dynamic>? planSlot;
}
