import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../home/application/home_controllers.dart';
import '../../home/domain/roadmap_level.dart';
import '../../home/domain/roadmap_planets.dart' show roadmapTotalDays;
import '../../home/domain/roadmap_progress.dart';
import '../../missions/data/missions_repositories.dart';
import '../../persona/data/persona_writes_repository.dart';
import '../../persona/domain/reach_reading.dart';
import '../../planner/data/planner_repositories.dart';
import '../../planner/domain/post_formats.dart' show RefineResult;
import '../../pricing/application/pricing_controller.dart'
    show planAllowancesProvider;
import '../data/post_counts_reader.dart';
import '../data/post_library_repositories.dart';
import '../domain/post_counts.dart';
import '../domain/post_library_repository.dart';
import '../../../core/ui/motion/app_haptics.dart';

part 'post_library_controllers.freezed.dart';
part 'post_library_controllers.g.dart';

/// The library's tabs — the web's `/posts` tabs, in the web's order, each
/// on the same server-side `?status=` filter (app/(dashboard)/posts/page.tsx
/// `TABS`). "Scheduled" is the approved posts; "All" sends no filter.
///
/// The library opens on [published], as the web does.
enum PostLibraryFilter {
  approval('Needs you', PostLibraryStatus.pendingApproval),
  failed('Didn’t go out', PostLibraryStatus.failed),
  scheduled('Scheduled', PostLibraryStatus.approved),
  published('Published', PostLibraryStatus.published),
  drafts('Drafts', PostLibraryStatus.draft),
  rejected('Rejected', PostLibraryStatus.rejected),
  all('All', null);

  const PostLibraryFilter(this.label, this.status);

  final String label;

  /// Null for [all] — no `?status=` parameter at all.
  final PostLibraryStatus? status;

  /// The tabs drawn as cards, each with its way out; the rest are tiles.
  bool get asCards => this == approval || this == failed;
}

/// The whole library as the screen sees it: every page loaded so far, plus
/// enough bookkeeping to render "Load more" and per-row busy states.
@freezed
abstract class PostLibraryState with _$PostLibraryState {
  const PostLibraryState._();

  const factory PostLibraryState({
    @Default(<LibraryPost>[]) List<LibraryPost> posts,
    String? nextCursor,
    @Default(false) bool hasMore,
    @Default(false) bool loadingMore,

    /// Server ids with a mutation in flight. Per-id rather than a single
    /// boolean because the list shows an Approve button on every row, and one
    /// global flag would spin all of them for a tap on one.
    @Default(<String>{}) Set<String> busyIds,
  }) = _PostLibraryState;

  bool isBusy(String id) => busyIds.contains(id);
}

/// Which tab is selected. UI state, so it lives in its own tiny notifier and
/// [PostLibrary] watches it — selecting a tab re-runs the server-side filter
/// rather than filtering a list the client already has.
@riverpod
class PostFilter extends _$PostFilter {
  @override
  PostLibraryFilter build() => PostLibraryFilter.published;

  void select(PostLibraryFilter next) {
    if (state != next) state = next;
  }
}

/// The post library — the web's `/posts`.
///
/// Reads are paginated futures off the mobile API, NOT the Drift stream the
/// rest of this feature uses. The library is the server's list: it has to show
/// posts this device never created (the auto-post chain writes most of them),
/// and a local mirror would show a user an empty library on a fresh install.
@riverpod
class PostLibrary extends _$PostLibrary {
  @override
  Future<PostLibraryState> build() async {
    final PostLibraryFilter filter = ref.watch(postFilterProvider);
    final PostPage page = await ref
        .watch(postLibraryRepositoryProvider)
        .fetchPage(status: filter.status?.wire);
    return PostLibraryState(
      posts: page.posts,
      nextCursor: page.nextCursor,
      hasMore: page.hasMore,
    );
  }

  /// Appends the next page. A no-op while one is already in flight or when the
  /// server has told us there is nothing after this.
  Future<void> loadMore() async {
    final PostLibraryState? current = state.value;
    if (current == null ||
        current.loadingMore ||
        !current.hasMore ||
        current.nextCursor == null) {
      return;
    }

    state = AsyncData<PostLibraryState>(current.copyWith(loadingMore: true));

    try {
      final PostPage page = await ref
          .read(postLibraryRepositoryProvider)
          .fetchPage(
            status: ref.read(postFilterProvider).status?.wire,
            cursor: current.nextCursor,
          );
      state = AsyncData<PostLibraryState>(
        current.copyWith(
          posts: <LibraryPost>[...current.posts, ...page.posts],
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
          loadingMore: false,
        ),
      );
    } on Object {
      // Keep what we already have and drop the spinner. A failed "load more"
      // must not throw away the pages the user is already reading.
      state = AsyncData<PostLibraryState>(
        current.copyWith(loadingMore: false, hasMore: false),
      );
    }
  }

  /// Approve — `PATCH /posts/{id} {status:'approved'}`.
  ///
  /// The single most-tapped action in the library, so it is optimistic: the row
  /// flips immediately and is reconciled from the server's response. A
  /// round-trip of dead UI here reads as a broken button.
  Future<void> approve(String id) => _mutate(
    id,
    (PostLibraryRepository repo) =>
        repo.update(id, status: PostLibraryStatus.approved),
    optimistic: (LibraryPost p) =>
        p.copyWith(status: PostLibraryStatus.approved),
  );

  /// Approve for a time — `PATCH /posts/{id} {status:'approved',
  /// scheduledFor}`: "Pick a time" on a post that did not go out.
  Future<void> approveAt(String id, DateTime at) => _mutate(
    id,
    (PostLibraryRepository repo) =>
        repo.update(id, status: PostLibraryStatus.approved, scheduledFor: at),
    optimistic: (LibraryPost p) =>
        p.copyWith(status: PostLibraryStatus.approved, scheduledFor: at),
  );

  /// Publish now — `POST /posts/{id}/publish`. Returns the LinkedIn share URL
  /// when the server reports one, so the caller can offer it.
  ///
  /// NOT optimistic: publishing can fail at LinkedIn for reasons we cannot
  /// predict (a revoked token, a rejected asset), and a row that says
  /// "Published" when nothing reached LinkedIn is the one lie this screen must
  /// never tell.
  ///
  /// With no list loaded (a post's own page opened straight from a link) the
  /// publish is still sent — only the list bookkeeping is skipped. Returning
  /// without a call there told the screen it had worked.
  Future<String?> publish(String id) async {
    final PostLibraryState? current = state.value;
    if (current == null) {
      return ref.read(postLibraryRepositoryProvider).publish(id);
    }

    state = AsyncData<PostLibraryState>(current.copyWith(busyIds: _with(id)));
    try {
      final String? url = await ref
          .read(postLibraryRepositoryProvider)
          .publish(id);
      final LibraryPost fresh = await ref
          .read(postLibraryRepositoryProvider)
          .fetchOne(id);
      state = AsyncData<PostLibraryState>(
        _replace(current, fresh).copyWith(busyIds: _without(id)),
      );
      AppHaptics.success();
      return url;
    } on Object {
      state = AsyncData<PostLibraryState>(
        current.copyWith(busyIds: _without(id)),
      );
      AppHaptics.warning();
      rethrow;
    }
  }

  /// Delete — `DELETE /posts/{id}`.
  ///
  /// Optimistic removal with a restore on failure, matching the web's
  /// `useDeletePost`: the row leaves the list at once and comes back if the
  /// server refuses.
  Future<void> delete(String id) async {
    final PostLibraryState? current = state.value;
    if (current == null) return;

    state = AsyncData<PostLibraryState>(
      current.copyWith(
        posts: current.posts
            .where((LibraryPost p) => p.id != id)
            .toList(growable: false),
      ),
    );

    try {
      await ref.read(postLibraryRepositoryProvider).delete(id);
    } on Object {
      state = AsyncData<PostLibraryState>(current);
      rethrow;
    }
  }

  /// Drops a row the DETAIL screen has already deleted server-side.
  ///
  /// Separate from [delete] on purpose: [delete] also calls the API, and the
  /// detail screen has already done that. Reusing it there would issue a second
  /// DELETE for a post that no longer exists and surface the 404 as a failure.
  void removeLocally(String id) {
    final PostLibraryState? current = state.value;
    if (current == null) return;
    state = AsyncData<PostLibraryState>(
      current.copyWith(
        posts: current.posts
            .where((LibraryPost p) => p.id != id)
            .toList(growable: false),
      ),
    );
  }

  /// Folds a post the detail screen has just changed back into the list, so
  /// popping back does not show a stale row while a refetch runs.
  void mergeUpdated(LibraryPost post) {
    final PostLibraryState? current = state.value;
    if (current == null) return;
    if (!current.posts.any((LibraryPost p) => p.id == post.id)) return;
    state = AsyncData<PostLibraryState>(_replace(current, post));
  }

  Future<void> _mutate(
    String id,
    Future<LibraryPost> Function(PostLibraryRepository repo) call, {
    LibraryPost Function(LibraryPost post)? optimistic,
  }) async {
    final PostLibraryState? current = state.value;
    if (current == null) {
      // No list to keep in step, but the write is still the user's.
      await call(ref.read(postLibraryRepositoryProvider));
      return;
    }

    PostLibraryState next = current.copyWith(busyIds: _with(id));
    if (optimistic != null) {
      next = next.copyWith(
        posts: next.posts
            .map((LibraryPost p) => p.id == id ? optimistic(p) : p)
            .toList(growable: false),
      );
    }
    state = AsyncData<PostLibraryState>(next);

    try {
      final LibraryPost updated = await call(
        ref.read(postLibraryRepositoryProvider),
      );
      state = AsyncData<PostLibraryState>(
        _replace(next, updated).copyWith(busyIds: _without(id)),
      );
    } on Object {
      // Put the server's truth back. A failed approve that still looks
      // approved is worse than one that visibly did not take.
      state = AsyncData<PostLibraryState>(
        current.copyWith(busyIds: _without(id)),
      );
      rethrow;
    }
  }

  PostLibraryState _replace(PostLibraryState from, LibraryPost post) =>
      from.copyWith(
        posts: from.posts
            .map((LibraryPost p) => p.id == post.id ? post : p)
            .toList(growable: false),
      );

  Set<String> _with(String id) => <String>{...?state.value?.busyIds, id};

  Set<String> _without(String id) => <String>{
    for (final String each in state.value?.busyIds ?? const <String>{})
      if (each != id) each,
  };
}

/// One post — the web's `/posts/[id]`.
///
/// Keyed by the SERVER id. There is no variant that takes the local Drift row
/// id, deliberately: the detail screen's publish button is exactly where the
/// wrong id used to produce a silent 404.
@riverpod
class PostDetail extends _$PostDetail {
  @override
  Future<LibraryPost> build(String postId) =>
      ref.watch(postLibraryRepositoryProvider).fetchOne(postId);

  /// The roadmap's progress, read BEFORE an approve or publish is sent:
  /// the server names today's pending post only while it is still pending
  /// (the web's `creditSocialProofIfApplicable`, review 17 Dec 2026). A
  /// failed read is no credit, never a failed write.
  Future<RoadmapProgress?> _progressBefore() async {
    try {
      return await ref.read(roadmapProgressControllerProvider.future);
    } on Object {
      return null;
    }
  }

  /// Approving or publishing today's pending post here completes the day's
  /// "Publish a post" step on the roadmap, as the web's post page does.
  /// Never fails the write it follows.
  Future<void> _creditRoadmap(RoadmapProgress? progress) async {
    try {
      if (progress == null || progress.pendingPostIdToday != postId) return;
      final int day = progress.currentDay.clamp(1, roadmapTotalDays);
      RoadmapStep? step;
      for (final RoadmapLevel level in buildRoadmap(progress)) {
        if (level.id != day) continue;
        for (final RoadmapStep s in level.steps) {
          if (s.key == 'publish-post') step = s;
        }
      }
      if (step == null) return;
      await ref
          .read(missionsRepositoryProvider)
          .completeStep(levelId: day, stepId: step.id);
      ref.invalidate(roadmapProgressControllerProvider);
    } on Object {
      // The post went through; the roadmap catches up on its next read.
    }
  }

  Future<void> approve() async {
    final RoadmapProgress? before = await _progressBefore();
    await _apply(
      (PostLibraryRepository repo) =>
          repo.update(postId, status: PostLibraryStatus.approved),
    );
    await _creditRoadmap(before);
  }

  /// Approve for a time — `PATCH /posts/{id} {status:'approved',
  /// scheduledFor}`: "Pick a time" on a post that did not go out, and
  /// "Approve and pick a time" on one whose time has gone.
  Future<void> approveAt(DateTime at) async {
    final RoadmapProgress? before = await _progressBefore();
    await _apply(
      (PostLibraryRepository repo) => repo.update(
        postId,
        status: PostLibraryStatus.approved,
        scheduledFor: at,
      ),
    );
    await _creditRoadmap(before);
  }

  /// Saves the edited body, optionally moving the post to another status.
  ///
  /// [status] is how "Save as draft" works on the web (`handleSave('draft')`);
  /// omitting it leaves the status exactly as it was. The web also saves an
  /// image from here — a phone cannot yet, see the screen's doc comment.
  Future<void> save({
    String? title,
    required String content,
    PostLibraryStatus? status,
  }) => _apply(
    (PostLibraryRepository repo) =>
        repo.update(postId, title: title, content: content, status: status),
  );

  /// Sets or clears the scheduled time.
  ///
  /// Passing null unschedules. That is a real PATCH with an explicit null body
  /// value, not an omitted field — see [PostLibraryRepository.update].
  Future<void> setSchedule(DateTime? at) => _apply(
    (PostLibraryRepository repo) =>
        repo.update(postId, scheduledFor: at, clearSchedule: at == null),
  );

  /// Publish to LinkedIn now. Returns the share URL when there is one.
  Future<String?> publish() async {
    final RoadmapProgress? before = await _progressBefore();
    final String? url = await ref
        .read(postLibraryRepositoryProvider)
        .publish(postId);
    final LibraryPost fresh = await ref
        .read(postLibraryRepositoryProvider)
        .fetchOne(postId);
    state = AsyncData<LibraryPost>(fresh);
    ref.read(postLibraryProvider.notifier).mergeUpdated(fresh);
    await _creditRoadmap(before);
    return url;
  }

  /// "Fix with AI" on a held post — the planner's refine for the day the post
  /// fills (`POST /planner/refine-post`, counted by `ai_refine_post` only when
  /// a rewrite ran). The route reads the user's current journey itself, so
  /// only the week and the day are meaningful; the post is read back after,
  /// since the refine rewrites its text and its review.
  ///
  /// Throws the planner's `PlannerActionFailure` — with `refusal` set for the
  /// plan gate.
  Future<RefineResult> refine(PostPlannedSlot slot) async {
    final RefineResult result = await ref
        .read(plannerRepositoryProvider)
        .refinePost(
          weekNumber: slot.weekNumber,
          season: 0,
          dayIndex: slot.dayIndex,
        );
    ref.invalidate(planAllowancesProvider);
    final LibraryPost fresh = await ref
        .read(postLibraryRepositoryProvider)
        .fetchOne(postId);
    state = AsyncData<LibraryPost>(fresh);
    ref.read(postLibraryProvider.notifier).mergeUpdated(fresh);
    return result;
  }

  /// "The reach you saw" — the figures the user typed for this published
  /// post (`POST /persona/reach/reading` with `postId`; LinkedIn gives apps
  /// none). The save replaces the post's row, so the post is read back.
  Future<void> saveReach(ReachReadingInput input) async {
    await ref.read(personaWritesRepositoryProvider).recordReading(input);
    final LibraryPost fresh = await ref
        .read(postLibraryRepositoryProvider)
        .fetchOne(postId);
    state = AsyncData<LibraryPost>(fresh);
    ref.read(postLibraryProvider.notifier).mergeUpdated(fresh);
  }

  Future<void> delete() async {
    await ref.read(postLibraryRepositoryProvider).delete(postId);
    ref.read(postLibraryProvider.notifier).removeLocally(postId);
  }

  Future<void> _apply(
    Future<LibraryPost> Function(PostLibraryRepository repo) call,
  ) async {
    final LibraryPost updated = await call(
      ref.read(postLibraryRepositoryProvider),
    );
    state = AsyncData<LibraryPost>(updated);
    // Keep the list behind this screen honest without a refetch.
    ref.read(postLibraryProvider.notifier).mergeUpdated(updated);
  }
}

/// What the detail screen can have in flight. One at a time, which is what the
/// screen already enforced by disabling its whole action bar.
enum PostDetailOp { approve, publish, save, schedule, delete, refine, reach }

/// Which action a post currently has running — null when none does.
///
/// ## Why this is not `_busy` on the page
///
/// It was, and the state said nothing true once the page went away. Every
/// action here is a write the server performs whether or not anyone is still
/// looking: publish reaches LinkedIn, delete removes the row, schedule
/// re-queues a Cloud Task. A user who taps Publish, backs out and comes
/// straight back in found a page rebuilt with `_busy = false` — a live Publish
/// button over a publish that had not come back yet, which is one post sent to
/// LinkedIn twice.
///
/// Keyed by the same server id as [PostDetail], so the answer to "is this post
/// busy?" is one answer and not one per widget that asks.
@riverpod
class PostDetailAction extends _$PostDetailAction {
  @override
  PostDetailOp? build(String postId) {
    // A listen, not a watch. It holds [PostDetail] open for as long as THIS
    // notifier lives — including the stretch after the page is gone, held by
    // the keepAlive in [_run] — without rebuilding this state every time the
    // post changes, which would wipe the op mid-flight. Without it, popping
    // during a publish disposes [PostDetail] before its `state = ...` lands,
    // and writing to a disposed notifier throws: the refreshed post and the
    // outcome are both lost, inside a `catch` that reports it as a failure
    // after the publish actually succeeded.
    ref.listen(postDetailProvider(postId), (_, _) {});
    return null;
  }

  Future<Object?> approve() =>
      _run(PostDetailOp.approve, (PostDetail d) => d.approve());

  /// Approve for a new time — see [PostDetail.approveAt].
  Future<Object?> approveAt(DateTime at) =>
      _run(PostDetailOp.schedule, (PostDetail d) => d.approveAt(at));

  /// The edited body, and optionally a move to another status — see
  /// [PostDetail.save].
  Future<Object?> save({
    String? title,
    required String content,
    PostLibraryStatus? status,
  }) => _run(
    PostDetailOp.save,
    (PostDetail d) => d.save(title: title, content: content, status: status),
  );

  Future<Object?> setSchedule(DateTime? at) =>
      _run(PostDetailOp.schedule, (PostDetail d) => d.setSchedule(at));

  Future<Object?> delete() =>
      _run(PostDetailOp.delete, (PostDetail d) => d.delete());

  /// Save "The reach you saw" — see [PostDetail.saveReach].
  Future<Object?> saveReach(ReachReadingInput input) =>
      _run(PostDetailOp.reach, (PostDetail d) => d.saveReach(input));

  /// Fix with AI — see [PostDetail.refine]. The result, or the failure.
  Future<({RefineResult? result, Object? error})> refine(
    PostPlannedSlot slot,
  ) async {
    RefineResult? result;
    final Object? error = await _run(PostDetailOp.refine, (PostDetail d) async {
      result = await d.refine(slot);
    });
    return (result: result, error: error);
  }

  /// Publish, and hand back the share URL the caller needs to open the post.
  ///
  /// A record rather than a throw, so a caller that has been disposed cannot
  /// turn an unhandled exception into a publish nobody was told about: the
  /// outcome is returned AND the in-flight flag is cleared here either way.
  Future<({String? url, Object? error})> publish() async {
    String? url;
    final Object? error = await _run(PostDetailOp.publish, (
      PostDetail d,
    ) async {
      url = await d.publish();
    });
    return (url: url, error: error);
  }

  /// Returns null on success, the failure otherwise. The copy belongs to the
  /// screen; which action failed is all this layer knows and all it says.
  Future<Object?> _run(
    PostDetailOp op,
    Future<void> Function(PostDetail detail) action,
  ) async {
    // Held for the length of the round-trip, for the reason in [build].
    // Type inferred: `KeepAliveLink` is not exported from riverpod_annotation.
    final link = ref.keepAlive();
    state = op;
    try {
      await action(ref.read(postDetailProvider(postId).notifier));
      state = null;
      return null;
    } on Object catch (error) {
      state = null;
      return error;
    } finally {
      link.close();
    }
  }
}

/// The library's figures (`GET /posts/counts`): the kicker's
/// "N published · N scheduled" and each tab's pill ("Needs you · 2"), exact
/// — never "10+". A failed read is unknown, never 0: the screen then shows
/// no figure.
@riverpod
Future<PostCounts> postCounts(Ref ref) =>
    ref.watch(postCountsReaderProvider).fetchCounts();
