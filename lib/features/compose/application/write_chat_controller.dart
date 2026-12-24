import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/plan/plan_refusal.dart';
import '../data/write_chat_repositories.dart';
import '../domain/compose_repository.dart' show ComposeFailure;
import '../domain/write_chat_models.dart';
import '../domain/write_chat_repository.dart';
import '../domain/write_chat_rules.dart';

/// The planner day the chat opens on (`/create?week=&day=[&season=]`), or
/// all null for today. A record, so the family key compares by value.
typedef WriteChatDay = ({int? week, int? day, int? season});

/// A line in the chat's history.
class ChatTurn {
  const ChatTurn({
    required this.mine,
    required this.text,
    required this.afterDraft,
  });
  final bool mine;
  final String text;
  final bool afterDraft;
}

/// What the save did, for the Saved step.
class ChatSaved {
  const ChatSaved({required this.line, required this.firstCommentSaved});
  final String line;
  final bool firstCommentSaved;
}

/// The whole chat — every async flag and result lives here, never on the
/// widget (test/architecture/no_async_state_in_widgets_test.dart). Cloned
/// per change, so a listener always sees a new object.
class WriteChatState {
  WriteChatState();

  ChatStep step = ChatStep.topic;

  // The pool.
  WriteIdeas? ideas;
  bool ideasLoading = true;
  bool ideasFailed = false;

  // The topic.
  WriteIdea? topicIdea;
  String? topicText;

  /// A planner day's first answer: 'plan' | 'other' | null.
  String? planChoice;
  String notes = '';
  String? question;

  // The shape.
  WriteStructures? structures;
  bool structuresLoading = false;
  ShapePick? pick;
  bool recommending = false;
  String? selectedId;
  String? structureId;
  String? structureName;
  bool structureChosen = false;
  bool stealing = false;
  String? stealError;

  // The draft.
  WriteDraft? draft;
  String content = '';
  String? aiBaseline;
  List<ChangedSpan> changes = const <ChangedSpan>[];
  bool editing = false;
  bool rewriting = false;
  List<ChatTurn> turns = const <ChatTurn>[];
  String? writeFailed;

  // The image.
  ChatImage? image;
  bool makingCard = false;
  String? photoError;

  // The time.
  WriteTiming? timing;
  bool timingLoading = false;
  bool timingFailed = false;
  String? timingId;
  String? timingNotice;

  // The final check and the save.
  String firstComment = '';
  String? commentFor;

  /// 'approved' | 'draft' while a save is on its way.
  String? saving;
  String? saveError;
  ChatSaved? saved;

  /// A plan refusal waiting for its sheet; the page clears it once shown.
  PlanRefusal? refusal;

  /// The one short line the screen reader hears.
  String announce = '';

  WriteChatState clone() => WriteChatState()
    ..step = step
    ..ideas = ideas
    ..ideasLoading = ideasLoading
    ..ideasFailed = ideasFailed
    ..topicIdea = topicIdea
    ..topicText = topicText
    ..planChoice = planChoice
    ..notes = notes
    ..question = question
    ..structures = structures
    ..structuresLoading = structuresLoading
    ..pick = pick
    ..recommending = recommending
    ..selectedId = selectedId
    ..structureId = structureId
    ..structureName = structureName
    ..structureChosen = structureChosen
    ..stealing = stealing
    ..stealError = stealError
    ..draft = draft
    ..content = content
    ..aiBaseline = aiBaseline
    ..changes = changes
    ..editing = editing
    ..rewriting = rewriting
    ..turns = turns
    ..writeFailed = writeFailed
    ..image = image
    ..makingCard = makingCard
    ..photoError = photoError
    ..timing = timing
    ..timingLoading = timingLoading
    ..timingFailed = timingFailed
    ..timingId = timingId
    ..timingNotice = timingNotice
    ..firstComment = firstComment
    ..commentFor = commentFor
    ..saving = saving
    ..saveError = saveError
    ..saved = saved
    ..refusal = refusal
    ..announce = announce;

  bool get hasTopic => topicIdea != null || topicText != null;

  /// The times with `past` re-judged now.
  List<TimingOption> timingOptions([DateTime? now]) => withLivePast(
    timing?.options ?? const <TimingOption>[],
    now ?? DateTime.now(),
  );

  /// The chosen time, while it is still to come.
  TimingOption? chosenTime([DateTime? now]) {
    for (final TimingOption o in timingOptions(now)) {
      if (o.id == timingId && !o.past) return o;
    }
    return null;
  }

  /// The first comment was written for another version of the post.
  bool get commentStale =>
      firstComment.trim().isNotEmpty &&
      commentFor != null &&
      content != commentFor;

  /// "“label” · shape: …" — what the draft was written from.
  String? get writtenFrom {
    final String? shape = structureName ?? draft?.structureLabel;
    final String tail = shape != null ? ' · shape: $shape' : '';
    if (topicIdea != null) return '“${topicIdea!.label}”$tail';
    // "Nothing happened this week": Plexa took a topic, and names it.
    if (topicText != null && draft?.idea != null) {
      return '“${draft!.idea!.label}”$tail';
    }
    if (topicText != null) return 'your words$tail';
    return null;
  }

  /// What the composer at the foot is for now, or null when it is hidden.
  String? get composerMode => switch (step) {
    ChatStep.topic => 'topic',
    ChatStep.question => 'answer',
    ChatStep.draft when !editing => 'rewrite',
    _ => null,
  };
}

const int notesMax = 1500;
const int instructionMax = 500;

/// The chat Write screen's step machine — the web's `WriteChat.tsx` state,
/// moved off the widget.
class WriteChatController extends Notifier<WriteChatState> {
  WriteChatController(this.dayArg);

  final WriteChatDay dayArg;

  WriteDayRef? get day => dayArg.week != null && dayArg.day != null
      ? WriteDayRef(
          weekNumber: dayArg.week!,
          dayIndex: dayArg.day!,
          season: dayArg.season,
        )
      : null;

  WriteChatRepository get _repo => ref.read(writeChatRepositoryProvider);

  /// Bumped by every restart, so an answer for an earlier chat is dropped.
  int _generation = 0;

  /// The last card drawn, and for which text and design.
  ({String content, int variant, String dataUri})? _lastCard;
  int _cardVariant = 0;
  String? _autoCardFor;

  @override
  WriteChatState build() {
    Future<void>.microtask(loadIdeas);
    return WriteChatState();
  }

  void _set(void Function(WriteChatState s) change) {
    final WriteChatState next = state.clone();
    change(next);
    state = next;
  }

  /// A refusal opens its sheet; returns whether it was one.
  bool _refused(Object err) {
    if (err is ComposeFailure && err.refusal != null) {
      _set((WriteChatState s) => s.refusal = err.refusal);
      return true;
    }
    return false;
  }

  String _message(Object err, String fallback) =>
      err is ComposeFailure && err.message.isNotEmpty ? err.message : fallback;

  void clearRefusal() => _set((WriteChatState s) => s.refusal = null);

  // ── The pool ─────────────────────────────────────────────────────────────

  Future<void> loadIdeas() async {
    final int gen = _generation;
    _set((WriteChatState s) {
      s.ideasLoading = true;
      s.ideasFailed = false;
    });
    try {
      final WriteIdeas ideas = await _repo.fetchIdeas(day);
      if (gen != _generation || !ref.mounted) return;
      _set((WriteChatState s) {
        s.ideas = ideas;
        s.ideasLoading = false;
      });
    } on Object {
      if (gen != _generation || !ref.mounted) return;
      _set((WriteChatState s) {
        s.ideasLoading = false;
        s.ideasFailed = true;
      });
    }
  }

  Future<void> _loadStructures() async {
    // An empty list is a read that failed: ask again.
    if ((state.structures?.all.isNotEmpty ?? false) ||
        state.structuresLoading) {
      return;
    }
    _set((WriteChatState s) => s.structuresLoading = true);
    try {
      final WriteStructures list = await _repo.fetchStructures();
      if (!ref.mounted) return;
      _set((WriteChatState s) {
        s.structures = list;
        s.structuresLoading = false;
      });
    } on Object {
      if (!ref.mounted) return;
      _set((WriteChatState s) {
        s.structures = const WriteStructures();
        s.structuresLoading = false;
      });
    }
  }

  // ── The topic ────────────────────────────────────────────────────────────

  void pickIdea(WriteIdea idea) {
    _set((WriteChatState s) {
      s.topicIdea = idea;
      s.topicText = null;
    });
    // "Another post like your best one" and a topic for the readers carry
    // their own shape: write it now.
    if (idea.source == IdeaSource.bestPost ||
        idea.source == IdeaSource.audienceBank) {
      write(structureId: null, clearStructure: true);
      return;
    }
    _toShape();
  }

  /// The user's own words as the topic.
  void sendTopic(String text) {
    final String t = text.trim();
    if (t.isEmpty) return;
    final String clipped = t.length > notesMax ? t.substring(0, notesMax) : t;
    _set((WriteChatState s) {
      s.topicIdea = null;
      s.topicText = clipped;
      s.notes = clipped;
    });
    _toShape();
  }

  /// "Nothing this week": write from the user's field and experience.
  void sendNothingThisWeek() => sendTopic(nothingThisWeek);

  /// A planner day: write what the planner planned.
  void keepPlan() {
    final WritePlannedDay? p = state.ideas?.planned;
    if (p == null) return;
    _set((WriteChatState s) => s.planChoice = 'plan');
    if (p.idea != null) {
      pickIdea(p.idea!);
    } else {
      sendNothingThisWeek();
    }
  }

  void otherTopic() => _set((WriteChatState s) {
    s.planChoice = 'other';
    s.announce = 'Pick another topic, or tell Plexa something new.';
  });

  /// After the topic: Plexa recommends a shape — or, on a planner day,
  /// straight to writing (a planner day's shape is the planner's).
  void _toShape() {
    if (day != null) {
      write(structureId: null, clearStructure: true);
      return;
    }
    _set((WriteChatState s) {
      s.step = ChatStep.structure;
      s.announce = stepAnnouncement(ChatStep.structure, null);
    });
    _loadStructures();
    _recommend();
  }

  Future<void> _recommend() async {
    final int gen = _generation;
    _set((WriteChatState s) {
      s.pick = null;
      s.selectedId = null;
      s.recommending = true;
    });
    try {
      final ShapePick? pick = await _repo.recommendShape(
        ideaKey: state.topicIdea?.key,
        notes: state.notes.trim().isEmpty ? null : state.notes.trim(),
      );
      if (gen != _generation || !ref.mounted) return;
      _set((WriteChatState s) {
        s.pick = pick;
        s.selectedId = pick?.structureId;
        s.recommending = false;
        s.announce = pick != null
            ? 'Plexa recommends a shape. Write your post with it, or pick another.'
            : 'Pick a shape, or write it and Plexa chooses.';
      });
    } on Object catch (e) {
      if (gen != _generation || !ref.mounted) return;
      _set((WriteChatState s) => s.recommending = false);
      _refused(e);
    }
  }

  // ── The shape ────────────────────────────────────────────────────────────

  void selectStructure(String id) =>
      _set((WriteChatState s) => s.selectedId = id);

  /// "Write my post": in the selected shape (none: Plexa chooses).
  void writeSelected() {
    final String? id = state.selectedId;
    String? name;
    for (final WriteStructure s
        in state.structures?.all ?? const <WriteStructure>[]) {
      if (s.id == id) name = s.name;
    }
    _set((WriteChatState s) {
      s.structureId = id;
      s.structureName = id == null ? null : (name ?? 'the recommended shape');
      s.structureChosen = true;
    });
    write(structureId: id);
  }

  void _pickStructure(WriteStructure st) {
    _set((WriteChatState s) {
      s.structureId = st.id;
      s.structureName = st.name;
      s.structureChosen = true;
    });
    write(structureId: st.id);
  }

  /// "Choose another shape" after a failed write.
  void chooseAnotherShape() => _set((WriteChatState s) {
    s.writeFailed = null;
    s.structureChosen = false;
  });

  Future<void> stealText(String text) =>
      _steal(() => _repo.stealFromText(text));

  Future<void> stealScreenshot(List<int> bytes, String name) =>
      _steal(() => _repo.stealFromScreenshot(bytes, name));

  Future<void> _steal(Future<StealResult> Function() read) async {
    _set((WriteChatState s) {
      s.stealing = true;
      s.stealError = null;
    });
    StealResult result;
    try {
      result = await read();
    } on Object catch (e) {
      if (!ref.mounted) return;
      _set((WriteChatState s) => s.stealing = false);
      if (!_refused(e)) {
        _set(
          (WriteChatState s) =>
              s.stealError = _message(e, 'Plexa couldn’t read that post.'),
        );
      }
      return;
    }
    try {
      final WriteStructure saved = await _repo.saveOwnStructure(result.draft);
      if (!ref.mounted) return;
      _set((WriteChatState s) {
        s.stealing = false;
        s.turns = <ChatTurn>[
          ...s.turns,
          ChatTurn(
            mine: false,
            text:
                'I kept its shape: ${saved.sequence}. Writing your post with it.',
            afterDraft: false,
          ),
        ];
      });
      _pickStructure(saved);
    } on Object catch (e) {
      if (!ref.mounted) return;
      _set((WriteChatState s) => s.stealing = false);
      // Too many of their own, or a save that failed: the library match still works.
      if (result.match != null) {
        _pickStructure(result.match!);
        return;
      }
      _set(
        (WriteChatState s) =>
            s.stealError = _message(e, 'Could not keep that structure.'),
      );
    }
  }

  // ── Writing ──────────────────────────────────────────────────────────────

  /// The draft. A failure is never counted, and goes back to the draft
  /// it already had, else the shape step, else the topic.
  Future<void> write({
    String? structureId,
    bool clearStructure = false,
    String? notes,
  }) async {
    final int gen = _generation;
    final String n = notes ?? state.notes;
    final String? sid = clearStructure
        ? null
        : (structureId ?? state.structureId);
    _set((WriteChatState s) {
      s.writeFailed = null;
      s.step = ChatStep.writing;
      s.announce = stepAnnouncement(ChatStep.writing, null);
    });
    try {
      final DraftAnswer answer = await _repo.writeDraft(
        ideaKey: state.topicIdea?.key,
        structureId: sid,
        notes: n.trim().isEmpty ? null : n.trim(),
        day: day,
      );
      if (gen != _generation || !ref.mounted) return;
      switch (answer) {
        case DraftQuestion(:final String question):
          _set((WriteChatState s) {
            s.question = question;
            s.step = ChatStep.question;
            s.announce = stepAnnouncement(ChatStep.question, question);
          });
        case DraftWritten(:final WriteDraft draft):
          _set((WriteChatState s) {
            s.draft = draft;
            s.content = draft.content;
            s.aiBaseline = draft.content;
            s.changes = const <ChangedSpan>[];
            s.firstComment = draft.firstComment ?? '';
            s.commentFor = draft.content;
            s.step = ChatStep.draft;
            s.announce = stepAnnouncement(ChatStep.draft, null);
          });
      }
    } on Object catch (e) {
      if (gen != _generation || !ref.mounted) return;
      final bool refused = _refused(e);
      final ChatStep back = stepAfterFailedWrite(
        hasDraft: state.draft != null,
        hasMaterial: state.hasTopic || n.trim().isNotEmpty,
      );
      _set((WriteChatState s) {
        if (back == ChatStep.draft) {
          if (!refused) {
            s.turns = <ChatTurn>[
              ...s.turns,
              ChatTurn(
                mine: false,
                text:
                    '${_message(e, 'Plexa couldn’t write it again.')} Your post is as it was. It wasn’t counted.',
                afterDraft: true,
              ),
            ];
          }
        } else if (!refused) {
          s.writeFailed = _message(e, 'Plexa couldn’t write the post.');
        }
        s.step = back;
      });
      // A topic written at once never opened the shapes: they are offered now.
      if (back == ChatStep.structure && day == null) _loadStructures();
    }
  }

  /// "Write it again".
  void writeAgain() => write();

  /// The composer's send: the topic, an answer to Plexa's question, or a
  /// rewrite instruction — by the step.
  void send(String raw) {
    final String text = raw.trim();
    if (text.isEmpty) return;
    switch (state.composerMode) {
      case 'topic':
        sendTopic(text);
      case 'answer':
        final String joined = <String>[
          state.notes,
          text,
        ].where((String x) => x.isNotEmpty).join('\n');
        final String next = joined.length > notesMax
            ? joined.substring(0, notesMax)
            : joined;
        final String asked = state.question ?? '';
        _set((WriteChatState s) {
          s.turns = <ChatTurn>[
            ...s.turns,
            ChatTurn(mine: false, text: asked, afterDraft: false),
            ChatTurn(mine: true, text: text, afterDraft: false),
          ];
          s.notes = next;
          s.question = null;
        });
        write(notes: next);
      case 'rewrite':
        _rewrite(
          text.length > instructionMax
              ? text.substring(0, instructionMax)
              : text,
        );
    }
  }

  Future<void> _rewrite(String instruction) async {
    _set((WriteChatState s) {
      s.rewriting = true;
      s.turns = <ChatTurn>[
        ...s.turns,
        ChatTurn(mine: true, text: instruction, afterDraft: true),
      ];
    });
    try {
      final RewriteResult r = await _repo.rewrite(
        text: state.content,
        instruction: instruction,
        ideaKey: state.draft?.idea?.key ?? state.topicIdea?.key,
        notes: state.notes.isEmpty ? null : state.notes,
        style: state.draft?.style,
      );
      if (!ref.mounted) return;
      final String commentNote =
          r.changes.isNotEmpty && state.firstComment.trim().isNotEmpty
          ? ' Your first comment is as it was — check it still fits at the end.'
          : '';
      final String line = '${changedLine(r.changes.length)}$commentNote';
      _set((WriteChatState s) {
        s.rewriting = false;
        s.content = r.content;
        s.changes = r.changes;
        s.draft = s.draft?.withContent(r.content, style: r.style);
        s.aiBaseline = r.content;
        s.turns = <ChatTurn>[
          ...s.turns,
          ChatTurn(mine: false, text: line, afterDraft: true),
        ];
        s.announce = line;
      });
    } on Object catch (e) {
      if (!ref.mounted) return;
      _set((WriteChatState s) => s.rewriting = false);
      if (!_refused(e)) {
        _set(
          (WriteChatState s) => s.turns = <ChatTurn>[
            ...s.turns,
            ChatTurn(
              mine: false,
              text:
                  '${_message(e, 'I couldn’t change it.')} Your post is as it was.',
              afterDraft: true,
            ),
          ],
        );
      }
    }
  }

  void startEditing() => _set((WriteChatState s) {
    s.editing = true;
    s.changes = const <ChangedSpan>[];
  });

  void editContent(String text) => _set((WriteChatState s) => s.content = text);

  void doneEditing() => _set((WriteChatState s) => s.editing = false);

  // ── The image ────────────────────────────────────────────────────────────

  /// "Looks good — add an image": the step opens on the designed card.
  void toImage() {
    _set((WriteChatState s) {
      s.step = ChatStep.image;
      s.announce = stepAnnouncement(ChatStep.image, null);
    });
    _loadTiming();
    if (state.image == null &&
        state.content.trim().isNotEmpty &&
        _autoCardFor != state.content) {
      _autoCardFor = state.content;
      makeCard();
    }
  }

  /// `explicit`: the user tapped "Card from the post". `another`: "Try another design".
  Future<void> makeCard({bool explicit = false, bool another = false}) async {
    final String content = state.content;
    if (another) {
      _cardVariant += 1;
    } else if (_lastCard == null || _lastCard!.content != content) {
      _cardVariant = 0;
    }
    final int variant = _cardVariant;
    if (explicit) {
      _set((WriteChatState s) => s.photoError = null);
      final ({String content, int variant, String dataUri})? last = _lastCard;
      if (!another &&
          last != null &&
          last.content == content &&
          last.variant == variant) {
        _set((WriteChatState s) => s.image = ChatCardImage(last.dataUri));
        return;
      }
      if (!another) _set((WriteChatState s) => s.image = null);
    }
    _set((WriteChatState s) => s.makingCard = true);
    try {
      final String uri = await _repo.makeCard(
        content: content,
        title: state.draft?.posterTitle,
        ideaKey: state.draft?.idea?.key,
        variant: variant,
      );
      if (!ref.mounted) return;
      _lastCard = (content: content, variant: variant, dataUri: uri);
      _set((WriteChatState s) {
        s.makingCard = false;
        // A photo or text only picked while it was drawing stays picked.
        if (s.image == null || s.image is ChatCardImage) {
          s.image = ChatCardImage(uri);
        }
      });
    } on Object catch (e) {
      if (!ref.mounted) return;
      if (another) _cardVariant = _cardVariant > 0 ? _cardVariant - 1 : 0;
      _set((WriteChatState s) {
        s.makingCard = false;
        s.turns = <ChatTurn>[
          ...s.turns,
          ChatTurn(
            mine: false,
            text: _message(e, 'The card could not be made. Please try again.'),
            afterDraft: true,
          ),
        ];
      });
    }
  }

  void usePhoto(String dataUri) => _set((WriteChatState s) {
    s.photoError = null;
    s.image = ChatPhotoImage(dataUri);
  });

  void photoFailed(String message) =>
      _set((WriteChatState s) => s.photoError = message);

  void textOnly() => _set((WriteChatState s) {
    s.photoError = null;
    s.image = const ChatNoImage();
  });

  void toTiming() => _set((WriteChatState s) {
    s.step = ChatStep.timing;
    s.announce = stepAnnouncement(ChatStep.timing, null);
  });

  // ── The time ─────────────────────────────────────────────────────────────

  Future<void> _loadTiming() async {
    if (state.timingLoading) return;
    _set((WriteChatState s) {
      s.timingLoading = true;
      s.timingFailed = false;
    });
    try {
      final WriteTiming t = await _repo.fetchTiming(day);
      if (!ref.mounted) return;
      _set((WriteChatState s) {
        s.timing = t;
        s.timingLoading = false;
      });
      tick();
    } on Object {
      if (!ref.mounted) return;
      _set((WriteChatState s) {
        s.timingLoading = false;
        s.timingFailed = true;
      });
    }
  }

  /// Re-judge which times have passed; move off a chosen time once it does.
  void tick() {
    final List<TimingOption> live = state.timingOptions();
    if (live.isEmpty) return;
    final TimingOption? chosen = state.chosenTime();
    if (state.timingId != null && chosen != null) return;
    final String? next = defaultTimingId(live);
    _set((WriteChatState s) => s.timingId = next);
  }

  void pickTime(String id) => _set((WriteChatState s) => s.timingId = id);

  void toFinal() => _set((WriteChatState s) {
    s.timingNotice = null;
    s.step = ChatStep.finalCheck;
    s.announce = stepAnnouncement(ChatStep.finalCheck, null);
  });

  void backToPost() => _set((WriteChatState s) => s.step = ChatStep.draft);

  void setFirstComment(String text) => _set(
    (WriteChatState s) =>
        s.firstComment = text.length > 1250 ? text.substring(0, 1250) : text,
  );

  // ── The save ─────────────────────────────────────────────────────────────

  /// Approve (`approved`, at the chosen time) or keep as a draft. The image
  /// goes to our Storage first (post images are only ever our own URLs), the
  /// post with the Substance items it was written from, then its first
  /// comment — best effort: the post is what must not be lost.
  Future<void> save({required bool approve, String? accountId}) async {
    _set((WriteChatState s) => s.saveError = null);
    final TimingOption? time = state.chosenTime();
    if (approve && (time == null || optionPassed(time, DateTime.now()))) {
      // The time passed while the chat was open: never send a time in the past.
      _set((WriteChatState s) {
        s.timingNotice = 'That time has passed. Pick another time.';
        s.step = ChatStep.timing;
        s.timingId = null;
      });
      await _loadTiming();
      return;
    }
    _set((WriteChatState s) => s.saving = approve ? 'approved' : 'draft');
    final ({bool aiWritten, bool aiEdited}) marker = aiWrittenMarker(
      state.content,
      state.aiBaseline,
    );
    try {
      String? url;
      String? thumb;
      final ChatImage? image = state.image;
      final String? inline = switch (image) {
        ChatCardImage(:final String dataUri) => dataUri,
        ChatPhotoImage(:final String dataUri) => dataUri,
        _ => null,
      };
      if (inline != null) {
        final ({String url, String? thumbUrl}) up = await _repo.uploadImage(
          inline,
        );
        url = up.url;
        thumb = up.thumbUrl;
      }
      final WriteDayRef? d = day;
      final String postId = await _repo.savePost(
        ChatPostToSave(
          content: state.content,
          status: approve ? 'approved' : 'draft',
          title: state.draft?.posterTitle,
          accountId: accountId,
          imageUrl: url,
          imageThumbUrl: thumb,
          scheduledFor: approve ? time!.at : null,
          substanceIds: state.draft?.substanceIds ?? const <String>[],
          ideaKey: state.draft?.idea?.key,
          aiWritten: marker.aiWritten,
          aiEdited: marker.aiEdited,
          planSlot: d == null ? null : planSlotOf(d.toJson(), state.draft),
        ),
      );
      bool commentSaved = true;
      if (state.firstComment.trim().isNotEmpty) {
        try {
          await _repo.setFirstComment(postId, state.firstComment);
        } on Object {
          commentSaved = false;
        }
      }
      if (!ref.mounted) return;
      final DateTime now = DateTime.now();
      // Today in the user's preference zone (the timing answer's), never
      // the phone's — as the web's savedLine reads it.
      final String todayIso =
          (approve ? zoneTodayIso(time!, now) : null) ??
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final String line = savedLine(
        approved: approve,
        localTime: approve ? time!.localTime : null,
        dateIso: state.timing?.dateIso,
        todayIso: todayIso,
      );
      _set((WriteChatState s) {
        s.saving = null;
        s.saved = ChatSaved(line: line, firstCommentSaved: commentSaved);
        s.step = ChatStep.saved;
        s.announce = line;
      });
    } on Object catch (e) {
      if (!ref.mounted) return;
      _set((WriteChatState s) {
        s.saving = null;
        s.saveError = _message(e, 'Failed to save the post.');
      });
    }
  }

  /// "Write another": back to an empty chat on the same day, with a fresh
  /// list — the topic just saved is used up.
  void restart() {
    _generation += 1;
    _lastCard = null;
    _cardVariant = 0;
    _autoCardFor = null;
    final WriteStructures? structures = state.structures;
    state = WriteChatState()..structures = structures;
    loadIdeas();
  }
}

/// One chat per planner day (or today). Disposed when the screen goes.
final writeChatControllerProvider = NotifierProvider.autoDispose
    .family<WriteChatController, WriteChatState, WriteChatDay>(
      WriteChatController.new,
    );
