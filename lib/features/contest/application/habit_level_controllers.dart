import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/platform/file_picking.dart';
import '../../../core/platform/image_picking.dart';
import '../../posts/data/post_library_repositories.dart';
import '../../posts/domain/library_post.dart';
import '../../posts/domain/post_library_repository.dart';
import '../data/habit_level_repositories.dart';
import '../domain/contest_failures.dart';
import '../domain/habit_level_words.dart';
import 'contest_controllers.dart';

part 'habit_level_controllers.g.dart';

// The habit levels' state (owner, 3 Dec 2026), off the widgets as every
// level's is (test/architecture/no_async_state_in_widgets_test.dart). Each
// paid level is SETTLED from the fact once it holds (POST /contest/tasks/
// <kind>), and a settle that lands re-reads everything XP moves.

/// `GET /contest/tasks/<kind>` — where a paid habit level stands.
@riverpod
Future<HabitLevelView> habitLevel(Ref ref, HabitKind kind) =>
    ref.watch(habitLevelRepositoryProvider).fetchHabit(kind);

/// Settle [kind] once its fact holds; refreshes the level and the standing.
/// Returns what it paid, or throws the refusal.
Future<HabitSettleResult> _settle(Ref ref, HabitKind kind) async {
  final HabitSettleResult r = await ref
      .read(habitLevelRepositoryProvider)
      .settleHabit(kind);
  ref.invalidate(habitLevelProvider(kind));
  refreshContestStanding(ref.invalidate);
  return r;
}

// ── Sunday: the stories check-in ─────────────────────────────────────────

/// One bubble of the check-in.
class CheckinTurn {
  const CheckinTurn({required this.fromPlexa, required this.text});

  final bool fromPlexa;
  final String text;
}

/// The check-in's conversation, and the save in flight.
class StoriesCheckinState {
  const StoriesCheckinState({
    this.turns = const <CheckinTurn>[],
    this.index = 0,
    this.saved = 0,
    this.baseline = 0,
    this.started = false,
    this.busy = false,
    this.error,
    this.paid,
    this.settleError,
  });

  final List<CheckinTurn> turns;

  /// Which question is asked now; past the last there is none.
  final int index;

  /// Stories saved on this visit.
  final int saved;

  /// The server's count when the visit began.
  final int baseline;
  final bool started;
  final bool busy;
  final String? error;

  /// What settling paid, once it did.
  final int? paid;
  final String? settleError;

  CheckinPrompt? get prompt =>
      index < kCheckinPrompts.length ? kCheckinPrompts[index] : null;

  StoriesCheckinState copyWith({
    List<CheckinTurn>? turns,
    int? index,
    int? saved,
    int? baseline,
    bool? started,
    bool? busy,
    String? error,
    bool clearError = false,
    int? paid,
    String? settleError,
  }) => StoriesCheckinState(
    turns: turns ?? this.turns,
    index: index ?? this.index,
    saved: saved ?? this.saved,
    baseline: baseline ?? this.baseline,
    started: started ?? this.started,
    busy: busy ?? this.busy,
    error: clearError ? null : error ?? this.error,
    paid: paid ?? this.paid,
    settleError: settleError ?? this.settleError,
  );
}

/// Plexa's Sunday check-in: four questions, each answer filed in the
/// Substance Bank (`POST /substance`, source `weekly_chat`); once the week
/// has the stories it asks for, the level is settled.
@riverpod
class StoriesCheckin extends _$StoriesCheckin {
  @override
  StoriesCheckinState build() => const StoriesCheckinState();

  /// Plexa opens with the first question once the level is known.
  void start(HabitLevelView view) {
    if (state.started || view.status == HabitStatus.unavailable) return;
    final CheckinPrompt first = kCheckinPrompts.first;
    state = state.copyWith(
      started: true,
      baseline: view.progress.done,
      turns: <CheckinTurn>[
        const CheckinTurn(fromPlexa: true, text: kCheckinIntro),
        CheckinTurn(fromPlexa: true, text: '${first.ask}\n${first.hint}'),
      ],
    );
  }

  /// How many stories the week has, on this visit's count.
  int added(HabitLevelView? view) {
    final int server = view?.progress.done ?? 0;
    final int mine = state.baseline + state.saved;
    return server > mine ? server : mine;
  }

  void _ask(int next, String? lead) {
    final CheckinPrompt? p = next < kCheckinPrompts.length
        ? kCheckinPrompts[next]
        : null;
    state = state.copyWith(
      index: next,
      turns: <CheckinTurn>[
        ...state.turns,
        if (lead != null) CheckinTurn(fromPlexa: true, text: lead),
        CheckinTurn(
          fromPlexa: true,
          text: p == null ? kCheckinEnd : '${p.ask}\n${p.hint}',
        ),
      ],
    );
  }

  /// "Skip this question".
  void skipQuestion() {
    if (state.busy || state.prompt == null) return;
    _ask(state.index + 1, 'No problem.');
  }

  /// Send one answer. Returns true once it was saved.
  Future<bool> send(String raw, HabitLevelView view) async {
    final String text = raw.trim();
    final CheckinPrompt? prompt = state.prompt;
    if (text.isEmpty || prompt == null || state.busy) return false;
    state = state.copyWith(busy: true, clearError: true);
    try {
      await ref
          .read(habitLevelRepositoryProvider)
          .addStory(text: text, kind: prompt.kind);
    } on Object catch (e) {
      if (ref.mounted) {
        state = state.copyWith(busy: false, error: contestMessage(e));
      }
      return false;
    }
    if (!ref.mounted) return true;
    final int nowAdded = added(view) + 1;
    final int required = view.progress.required > 0
        ? view.progress.required
        : 2;
    state = state.copyWith(
      busy: false,
      saved: state.saved + 1,
      turns: <CheckinTurn>[
        ...state.turns,
        CheckinTurn(fromPlexa: false, text: text),
      ],
    );
    _ask(state.index + 1, checkinSavedLine(nowAdded, required));
    // The web's useAddStory: the level's own count moves with each story.
    ref.invalidate(habitLevelProvider(HabitKind.stories));
    if (nowAdded >= required && view.status != HabitStatus.done) {
      try {
        final HabitSettleResult r = await _settle(ref, HabitKind.stories);
        if (ref.mounted) state = state.copyWith(paid: r.pointsApplied);
      } on Object catch (e) {
        if (ref.mounted) state = state.copyWith(settleError: contestMessage(e));
      }
    }
    return true;
  }
}

// ── Tuesday: steal a structure ───────────────────────────────────────────

/// The steal page's state: what is being read, what came back, the save.
class StealState {
  const StealState({
    this.image,
    this.reading = false,
    this.result,
    this.saving = false,
    this.saved = false,
    this.error,
    this.plan,
    this.saveError,
    this.paid,
  });

  /// The screenshot chosen, not yet read.
  final PickedImage? image;
  final bool reading;
  final StealResult? result;
  final bool saving;
  final bool saved;

  /// Why reading failed, in words.
  final String? error;

  /// The plan refusal behind [error], when it was one (402).
  final ContestPlanRefused? plan;
  final String? saveError;
  final int? paid;
}

@riverpod
class StealActions extends _$StealActions {
  @override
  StealState build() => const StealState();

  /// Opens the photo library for a screenshot of the post.
  Future<void> chooseImage() async {
    if (state.reading) return;
    final ImagePickResult r = await ref
        .read(imagePickingProvider)
        .pick(ImageSourceKind.gallery);
    if (!ref.mounted) return;
    switch (r) {
      case final PickedImage picked:
        state = picked.bytes.length > kMaxHabitImageBytes
            ? const StealState(error: 'That image is larger than 8 MB.')
            : StealState(image: picked);
      case ImagePickCancelled():
        return;
      case ImagePickFailure(:final String? message):
        state = StealState(
          error: message ?? 'Could not open your photos. Try again.',
        );
    }
  }

  /// Read the pasted [text], or the chosen screenshot when [useImage].
  Future<void> read({String? text, required bool useImage}) async {
    if (state.reading) return;
    final PickedImage? image = state.image;
    if (useImage) {
      if (image == null) {
        state = const StealState(error: 'Choose a screenshot first.');
        return;
      }
    } else {
      final String? problem = stealTextProblem(text ?? '');
      if (problem != null) {
        state = StealState(error: problem);
        return;
      }
    }
    state = StealState(image: image, reading: true);
    try {
      final StealResult result = await ref
          .read(habitLevelRepositoryProvider)
          .stealStructure(
            text: useImage ? null : text!.trim(),
            image: useImage ? image!.bytes : null,
            filename: useImage ? image!.name : null,
          );
      if (ref.mounted) state = StealState(image: image, result: result);
    } on Object catch (e) {
      if (ref.mounted) {
        state = StealState(
          image: image,
          error: contestMessage(e),
          plan: e is ContestPlanRefused ? e : null,
        );
      }
    }
  }

  /// "Save to my structures", then settle the level when it is open. The
  /// pasted words and the screenshot are forgotten once the shape is kept.
  Future<void> save({required bool settle}) async {
    final StealResult? result = state.result;
    if (result == null || state.saving || state.saved) return;
    state = StealState(result: result, saving: true);
    try {
      await ref.read(habitLevelRepositoryProvider).saveStructure(result.raw);
    } on Object catch (e) {
      if (ref.mounted) {
        state = StealState(result: result, saveError: contestMessage(e));
      }
      return;
    }
    if (!ref.mounted) return;
    // The web's useSaveStructure: the level re-reads its fact.
    ref.invalidate(habitLevelProvider(HabitKind.steal));
    state = StealState(result: result, saved: true);
    if (!settle) return;
    try {
      final HabitSettleResult r = await _settle(ref, HabitKind.steal);
      if (ref.mounted) {
        state = StealState(result: result, saved: true, paid: r.pointsApplied);
      }
    } on Object catch (e) {
      if (ref.mounted) {
        state = StealState(
          result: result,
          saved: true,
          saveError: contestMessage(e),
        );
      }
    }
  }
}

// ── Saturday: import your numbers ────────────────────────────────────────

/// `GET /reach/import` — the last import and the best recent post.
@riverpod
Future<ReachImportStatus> reachImportStatus(Ref ref) =>
    ref.watch(habitLevelRepositoryProvider).fetchImportStatus();

/// The learner's published posts, for "Which post is it?" under a
/// screenshot — the first page, up to 30.
@riverpod
Future<List<LibraryPost>> importablePosts(Ref ref) async {
  final PostPage page = await ref
      .watch(postLibraryRepositoryProvider)
      .fetchPage(status: 'published');
  return page.posts.take(30).toList();
}

class NumbersImportState {
  const NumbersImportState({
    this.busy = false,
    this.result,
    this.error,
    this.plan,
    this.paid,
  });

  final bool busy;
  final ReachImportResult? result;
  final String? error;
  final ContestPlanRefused? plan;
  final int? paid;
}

@riverpod
class NumbersImportActions extends _$NumbersImportActions {
  @override
  NumbersImportState build() => const NumbersImportState();

  /// Pick LinkedIn's export and read it. A dismissed picker says nothing.
  Future<void> importExport({required bool settle}) async {
    if (state.busy) return;
    final FilePickResult r = await ref
        .read(filePickingProvider)
        .pick(extensions: const <String>['xlsx']);
    if (!ref.mounted) return;
    switch (r) {
      case final PickedFile f:
        await _send(f.bytes, f.name, settle: settle);
      case FilePickCancelled():
        return;
      case FilePickFailure(:final String? message):
        state = NumbersImportState(
          error: message ?? 'Could not open your files. Try again.',
        );
    }
  }

  /// Pick a screenshot of one post's analytics and read it.
  Future<void> importScreenshot(String postId, {required bool settle}) async {
    if (state.busy) return;
    final ImagePickResult r = await ref
        .read(imagePickingProvider)
        .pick(ImageSourceKind.gallery);
    if (!ref.mounted) return;
    switch (r) {
      case final PickedImage p:
        await _send(p.bytes, p.name, postId: postId, settle: settle);
      case ImagePickCancelled():
        return;
      case ImagePickFailure(:final String? message):
        state = NumbersImportState(
          error: message ?? 'Could not open your photos. Try again.',
        );
    }
  }

  Future<void> _send(
    Uint8List bytes,
    String name, {
    String? postId,
    required bool settle,
  }) async {
    state = const NumbersImportState(busy: true);
    final ReachImportResult result;
    try {
      result = await ref
          .read(habitLevelRepositoryProvider)
          .importNumbers(bytes: bytes, filename: name, postId: postId);
    } on Object catch (e) {
      if (ref.mounted) {
        state = NumbersImportState(
          error: contestMessage(e),
          plan: e is ContestPlanRefused ? e : null,
        );
      }
      return;
    }
    if (!ref.mounted) return;
    state = NumbersImportState(result: result);
    ref.invalidate(reachImportStatusProvider);
    // The web's useReachImport: an import that matched before Saturday turns
    // the level to "Counted — pays on Saturday", so it is read again.
    ref.invalidate(habitLevelProvider(HabitKind.numbersImport));
    if (!settle || result.matched <= 0) return;
    try {
      final HabitSettleResult r = await _settle(ref, HabitKind.numbersImport);
      if (ref.mounted) {
        state = NumbersImportState(result: result, paid: r.pointsApplied);
      }
    } on Object catch (e) {
      if (ref.mounted) {
        state = NumbersImportState(result: result, error: contestMessage(e));
      }
    }
  }
}

// ── The first comment ────────────────────────────────────────────────────

/// Which first comment: under a post, or the week's article.
typedef FirstCommentTarget = ({String? postId, String? article});

@riverpod
Future<FirstCommentView> firstComment(Ref ref, FirstCommentTarget target) => ref
    .watch(habitLevelRepositoryProvider)
    .fetchFirstComment(postId: target.postId, article: target.article);

class FirstCommentActionsState {
  const FirstCommentActionsState({
    this.posting = false,
    this.drafting = false,
    this.drafted,
    this.error,
    this.plan,
    this.done = false,
  });

  final bool posting;
  final bool drafting;

  /// A comment Plexa drafted on this visit.
  final String? drafted;
  final String? error;
  final ContestPlanRefused? plan;
  final bool done;
}

@riverpod
class FirstCommentActions extends _$FirstCommentActions {
  @override
  FirstCommentActionsState build(FirstCommentTarget target) =>
      const FirstCommentActionsState();

  /// "I've posted it" — the learner's word; it pays no XP.
  Future<void> markPosted(String occurrence) async {
    if (state.posting) return;
    state = FirstCommentActionsState(posting: true, drafted: state.drafted);
    try {
      await ref
          .read(habitLevelRepositoryProvider)
          .markFirstCommentPosted(occurrence);
      ref.invalidate(firstCommentProvider(target));
      refreshContestStanding(ref.invalidate);
      if (ref.mounted) {
        state = FirstCommentActionsState(done: true, drafted: state.drafted);
      }
    } on Object catch (e) {
      if (e is ContestLocked || e is ContestWrongDay) {
        ref.invalidate(contestPathProvider);
      }
      if (ref.mounted) {
        state = FirstCommentActionsState(
          error: contestMessage(e),
          drafted: state.drafted,
        );
      }
    }
  }

  /// "Ask Plexa to draft one" (posts only; gated as a post).
  Future<void> draft(String postId) async {
    if (state.drafting) return;
    state = const FirstCommentActionsState(drafting: true);
    try {
      final String? c = await ref
          .read(habitLevelRepositoryProvider)
          .draftFirstComment(postId);
      if (!ref.mounted) return;
      state = c == null
          ? const FirstCommentActionsState(
              error: 'Plexa could not draft one this time. Try again.',
            )
          : FirstCommentActionsState(drafted: c);
    } on Object catch (e) {
      if (ref.mounted) {
        state = FirstCommentActionsState(
          error: contestMessage(e),
          plan: e is ContestPlanRefused ? e : null,
        );
      }
    }
  }
}

// ── Appeals ──────────────────────────────────────────────────────────────

/// `GET /contest/appeals` — the learner's removed claims.
@riverpod
Future<MyRevokedClaims> contestAppeals(Ref ref) =>
    ref.watch(habitLevelRepositoryProvider).fetchAppeals();

class AppealSend {
  const AppealSend({this.busyTaskId, this.error, this.errorTaskId});

  final String? busyTaskId;
  final String? error;
  final String? errorTaskId;

  String? errorFor(String taskId) => errorTaskId == taskId ? error : null;
}

@riverpod
class AppealActions extends _$AppealActions {
  @override
  AppealSend build() => const AppealSend();

  /// Send the one appeal a claim allows. True once it was filed.
  Future<bool> send(String taskId, String message) async {
    if (state.busyTaskId != null) return false;
    final String? problem = appealMessageProblem(message);
    if (problem != null) {
      state = AppealSend(error: problem, errorTaskId: taskId);
      return false;
    }
    state = AppealSend(busyTaskId: taskId);
    try {
      await ref
          .read(habitLevelRepositoryProvider)
          .fileAppeal(taskId: taskId, message: message.trim());
      ref.invalidate(contestAppealsProvider);
      if (ref.mounted) state = const AppealSend();
      return true;
    } on Object catch (e) {
      if (ref.mounted) {
        state = AppealSend(error: contestMessage(e), errorTaskId: taskId);
      }
      return false;
    }
  }
}
