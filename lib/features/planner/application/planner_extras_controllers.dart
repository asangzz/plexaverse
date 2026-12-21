import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../posts/application/post_library_controllers.dart'
    show postDetailProvider;
import '../data/planner_extras_repositories.dart';
import '../data/planner_repositories.dart';
import '../domain/planner_extras.dart';
import '../domain/planner_repository.dart';
import 'planner_controller.dart';
import 'planner_month.dart';

part 'planner_extras_controllers.g.dart';

/// This week's first plan (the web's `needsFirstPlan` / `initPlan`): a new
/// user whose current week has no plan gets one built once, on arrival. The
/// page shows "Building your content plan…", then the month; a failure is
/// "Couldn't build your plan" with Try again. Kept alive so a second visit in
/// the same session does not fire it again.
enum FirstPlanPhase { idle, building, waiting, failed }

class FirstPlanState {
  const FirstPlanState(this.phase, {this.message});

  final FirstPlanPhase phase;

  /// The server's sentence on a failure.
  final String? message;
}

@Riverpod(keepAlive: true)
class FirstPlanController extends _$FirstPlanController {
  bool _attempted = false;

  @override
  FirstPlanState build() => const FirstPlanState(FirstPlanPhase.idle);

  /// Fires the build once per session; [retry] fires it again.
  Future<void> ensure({bool retry = false}) async {
    if (_attempted && !retry) return;
    if (state.phase == FirstPlanPhase.building) return;
    _attempted = true;
    state = const FirstPlanState(FirstPlanPhase.building);
    try {
      await ref.read(plannerRepositoryProvider).initWeekPlan();
      // Awaited: the "Building…" state holds until the new plan is read.
      ref.invalidate(plannerControllerProvider);
      ref.invalidate(plannerMonthProvider);
      state = const FirstPlanState(FirstPlanPhase.waiting);
    } on PlannerActionFailure catch (e) {
      state = FirstPlanState(
        FirstPlanPhase.failed,
        message: e.message ?? 'Something went wrong.',
      );
    } on Object {
      state = const FirstPlanState(
        FirstPlanPhase.failed,
        message: 'Something went wrong.',
      );
    }
  }
}

/// "Write it now" / "Pick another post" on one week's newsletter card.
/// The state is the write in flight (loading) or its last failure (error,
/// a [PlannerActionFailure] — the plan refusal set for a 402).
@riverpod
class ArticleWrite extends _$ArticleWrite {
  @override
  AsyncValue<ArticleWritten?> build(int week, int season) =>
      const AsyncData<ArticleWritten?>(null);

  Future<ArticleWritten?> write({
    String? sourcePostId,
    bool force = false,
  }) async {
    if (state.isLoading) return null;
    state = const AsyncLoading<ArticleWritten?>();
    try {
      final ArticleWritten r = await ref
          .read(plannerRepositoryProvider)
          .writeArticle(
            weekNumber: week,
            season: season,
            force: force,
            sourcePostId: sourcePostId,
          );
      ref.invalidate(plannerMonthProvider);
      ref.invalidate(articleControllerProvider);
      ref.invalidate(plannerArticleBodyProvider(week, season));
      if (ref.mounted) state = AsyncData<ArticleWritten?>(r);
      return r;
    } on Object catch (e, st) {
      if (ref.mounted) {
        state = AsyncError<ArticleWritten?>(plannerExtrasFailure(e), st);
      }
      return null;
    }
  }

  void clear() => state = const AsyncData<ArticleWritten?>(null);
}

/// One post's or the article's first comment, with its draft and edit.
@riverpod
class FirstComment extends _$FirstComment {
  @override
  Future<FirstCommentView> build(FirstCommentTarget kind, String id) =>
      ref.watch(plannerExtrasRepositoryProvider).firstComment(kind, id);

  /// Drafts one ([force] redrafts). Throws [PlannerActionFailure]; the
  /// stored view stays on screen.
  Future<void> draft({bool force = false}) => _write(
    () => ref
        .read(plannerExtrasRepositoryProvider)
        .draftFirstComment(kind, id, force: force),
  );

  Future<void> save(String text) => _write(
    () => ref
        .read(plannerExtrasRepositoryProvider)
        .saveFirstComment(kind, id, text),
  );

  Future<void> _write(Future<FirstCommentView> Function() run) async {
    final FirstCommentBusy work = ref.read(
      firstCommentBusyProvider(kind, id).notifier,
    );
    if (ref.read(firstCommentBusyProvider(kind, id)).busy) return;
    work.set(busy: true);
    try {
      final FirstCommentView view = await run();
      if (ref.mounted) state = AsyncData<FirstCommentView>(view);
      work.set(busy: false);
    } on Object catch (e) {
      final PlannerActionFailure failure = plannerExtrasFailure(e);
      // A plan refusal is the caller's to show (the plan sheet); any other
      // failure is the fold's line.
      work.set(
        busy: false,
        error: failure.refusal != null
            ? null
            : failure.message ?? 'Couldn’t draft the first comment. Try again.',
      );
      throw failure;
    }
  }
}

/// A first comment's draft or save in flight and its last failure — beside
/// the comment's own state, so the stored text stays on screen meanwhile.
typedef FirstCommentWork = ({bool busy, String? error});

@Riverpod(keepAlive: true)
class FirstCommentBusy extends _$FirstCommentBusy {
  @override
  FirstCommentWork build(FirstCommentTarget kind, String id) =>
      (busy: false, error: null);

  void set({required bool busy, String? error}) =>
      state = (busy: busy, error: error);
}

/// "Try five opening lines" for one written post. Null until asked.
@riverpod
class HookPicker extends _$HookPicker {
  @override
  AsyncValue<List<HookOption>?> build(String postId) =>
      const AsyncData<List<HookOption>?>(null);

  Future<void> generate() async {
    if (state.isLoading) return;
    state = const AsyncLoading<List<HookOption>?>();
    try {
      final List<HookOption> hooks = await ref
          .read(plannerExtrasRepositoryProvider)
          .hooks(postId);
      if (ref.mounted) state = AsyncData<List<HookOption>?>(hooks);
    } on Object catch (e, st) {
      if (ref.mounted) {
        state = AsyncError<List<HookOption>?>(plannerExtrasFailure(e), st);
      }
    }
  }

  /// Swaps the post's opening for [hook]; the post and the week re-read.
  /// Throws [PlannerActionFailure].
  Future<HookApplied> apply(String hook) async {
    try {
      final HookApplied r = await ref
          .read(plannerExtrasRepositoryProvider)
          .applyHook(postId, hook);
      ref.invalidate(postDetailProvider(postId));
      ref.invalidate(plannerControllerProvider);
      ref.invalidate(plannerMonthProvider);
      if (ref.mounted) state = const AsyncData<List<HookOption>?>(null);
      return r;
    } on Object catch (e) {
      throw plannerExtrasFailure(e);
    }
  }
}

/// The ChatGPT connector (the planner's "Fill this week with ChatGPT").
@riverpod
class McpConnectionController extends _$McpConnectionController {
  @override
  Future<McpConnection> build() =>
      ref.watch(plannerExtrasRepositoryProvider).mcpConnection();

  /// Revokes every token. Throws [PlannerActionFailure].
  Future<void> disconnect() async {
    state = const AsyncLoading<McpConnection>();
    try {
      await ref.read(plannerExtrasRepositoryProvider).disconnectMcp();
    } on Object catch (e) {
      throw plannerExtrasFailure(e);
    } finally {
      if (ref.mounted) ref.invalidateSelf();
    }
  }
}
