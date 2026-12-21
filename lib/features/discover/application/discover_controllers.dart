import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/plan/plan_refusal.dart';
import '../../contest/application/contest_controllers.dart';
import '../../contest/application/feed_comments_controllers.dart';
import '../../notifications/application/notification_controllers.dart';
import '../../notifications/data/notification_repositories.dart';
import '../data/discover_repositories.dart';
import '../domain/discover.dart';

export '../domain/discover.dart';
export '../domain/discover_words.dart';

part 'discover_controllers.g.dart';

// Discover's server reads and writes (owner, 14–15 Dec 2026), with their busy
// and error state off the widgets. Each is one mobile route; no rule of the
// server's (who is shown, what counts, one per author a day) is restated here.

String discoverMessage(Object e) => e is DiscoverFailure
    ? e.message
    : e is PlanRefusal
    ? e.message
    : 'That did not come through. Try again.';

// ── Reads ───────────────────────────────────────────────────────────────────

/// `GET /discover/membership` — shown or not, 18+, settings, hidden members.
@riverpod
class DiscoverMembershipController extends _$DiscoverMembershipController {
  @override
  Future<DiscoverMembership> build() =>
      ref.watch(discoverRepositoryProvider).fetchMembership();

  /// The server's answer to a write, kept as the membership.
  void settle(DiscoverMembership m) => state = AsyncData<DiscoverMembership>(m);
}

/// The feed so far: every page read, today's count, and the next cursor.
class DiscoverFeedState {
  const DiscoverFeedState({
    required this.posts,
    required this.today,
    this.nextBefore,
    this.loadingMore = false,
    this.moreError,
  });

  final List<DiscoverPost> posts;
  final DiscoverToday today;
  final String? nextBefore;
  final bool loadingMore;
  final String? moreError;

  bool get hasMore => nextBefore != null;

  DiscoverFeedState copyWith({
    List<DiscoverPost>? posts,
    DiscoverToday? today,
    String? nextBefore,
    bool clearNext = false,
    bool? loadingMore,
    String? moreError,
  }) => DiscoverFeedState(
    posts: posts ?? this.posts,
    today: today ?? this.today,
    nextBefore: clearNext ? null : (nextBefore ?? this.nextBefore),
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: moreError,
  );
}

/// `GET /discover/feed` page by page ("Show older posts").
@riverpod
class DiscoverFeedController extends _$DiscoverFeedController {
  @override
  Future<DiscoverFeedState> build() async {
    final DiscoverFeedPage first = await ref
        .watch(discoverRepositoryProvider)
        .fetchFeed();
    return DiscoverFeedState(
      posts: first.posts,
      today: first.today,
      nextBefore: first.nextBefore,
    );
  }

  Future<void> loadMore() async {
    final DiscoverFeedState? now = state.value;
    if (now == null || !now.hasMore || now.loadingMore) return;
    state = AsyncData<DiscoverFeedState>(now.copyWith(loadingMore: true));
    try {
      final DiscoverFeedPage page = await ref
          .read(discoverRepositoryProvider)
          .fetchFeed(before: now.nextBefore);
      if (!ref.mounted) return;
      final Set<String> seen = <String>{
        for (final DiscoverPost p in now.posts) p.id,
      };
      state = AsyncData<DiscoverFeedState>(
        DiscoverFeedState(
          posts: <DiscoverPost>[
            ...now.posts,
            for (final DiscoverPost p in page.posts)
              if (!seen.contains(p.id)) p,
          ],
          today: now.today,
          nextBefore: page.nextBefore,
        ),
      );
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = AsyncData<DiscoverFeedState>(
        now.copyWith(loadingMore: false, moreError: discoverMessage(e)),
      );
    }
  }

  /// A claim landed: the post shows "You commented", and today moves on.
  void applyClaim(String postId, DiscoverClaimResult r) {
    final DiscoverFeedState? now = state.value;
    if (now == null) return;
    state = AsyncData<DiscoverFeedState>(
      now.copyWith(
        posts: <DiscoverPost>[
          for (final DiscoverPost p in now.posts)
            p.id == postId
                ? p.withMyComment(
                    DiscoverMyComment(
                      id: r.id,
                      outcome: r.outcome,
                      points: r.points,
                    ),
                  )
                : p,
        ],
        today: r.today,
      ),
    );
  }

  /// A member hidden or reported: their posts leave the feed at once.
  void dropAuthor(String key) {
    final DiscoverFeedState? now = state.value;
    if (now == null) return;
    state = AsyncData<DiscoverFeedState>(
      now.copyWith(
        posts: <DiscoverPost>[
          for (final DiscoverPost p in now.posts)
            if (p.author.key != key) p,
        ],
      ),
    );
  }
}

/// `GET /discover/people`.
@riverpod
Future<List<DiscoverPerson>> discoverPeople(Ref ref) =>
    ref.watch(discoverRepositoryProvider).fetchPeople();

/// `GET /discover/member/<key>`.
@riverpod
Future<DiscoverMemberPage> discoverMember(Ref ref, String key) =>
    ref.watch(discoverRepositoryProvider).fetchMember(key);

/// `GET /discover/activity`.
@riverpod
Future<DiscoverActivity> discoverActivity(Ref ref) =>
    ref.watch(discoverRepositoryProvider).fetchActivity();

/// Opening Activity reads its notices: each unread one is marked read on the
/// server (the notifications route, as the drawer does), then Activity is
/// read again so the tab's count clears. Idempotent; a failure leaves the
/// count for the next visit and never surfaces. Kept alive: it is only ever
/// `read`, and an auto-disposed notifier would be gone (`ref.mounted` false)
/// by the time its marks land, so the count would never clear. The bell's
/// cache is re-synced too, so its badge drops with the tab's.
@Riverpod(keepAlive: true)
class DiscoverActivitySeen extends _$DiscoverActivitySeen {
  @override
  void build() {}

  Future<void> markSeen(List<String> ids) async {
    if (ids.isEmpty) return;
    bool any = false;
    for (final String id in ids) {
      try {
        await ref.read(notificationRepositoryProvider).markRead(id);
        any = true;
      } on Object {
        // Left unread; the next visit tries again.
      }
    }
    if (!any || !ref.mounted) return;
    ref
      ..invalidate(discoverActivityProvider)
      ..invalidate(notificationSyncProvider);
  }
}

// ── Membership writes ───────────────────────────────────────────────────────

class DiscoverSave {
  const DiscoverSave({this.saving = false, this.error, this.saved});
  final bool saving;
  final String? error;

  /// What the last successful write did, in a sentence.
  final String? saved;
}

/// Join, comment-only (18+), settings and leave. Each success settles the
/// membership from the server's answer and re-reads what it moves.
@riverpod
class DiscoverMembershipActions extends _$DiscoverMembershipActions {
  @override
  DiscoverSave build() => const DiscoverSave();

  void reset() {
    if (!state.saving) state = const DiscoverSave();
  }

  /// The `discover` consent (and the 18+ tick, sent only when ticked).
  Future<bool> join({bool adult = false, String? linkedinUrl}) => _write(
    () => ref
        .read(discoverRepositoryProvider)
        .join(adult: adult, linkedinUrl: linkedinUrl),
  );

  /// The 18+ declaration alone: read and comment without being shown.
  Future<bool> commentOnly() => _write(() async {
    final DiscoverRepository repo = ref.read(discoverRepositoryProvider);
    await repo.declareAdult();
    return repo.fetchMembership();
  });

  Future<bool> leave() => _write(
    () => ref.read(discoverRepositoryProvider).leave(),
    saved: 'You left Discover.',
  );

  Future<bool> setNotify(bool value) => _write(
    () => ref
        .read(discoverRepositoryProvider)
        .updateSettings(notifyComments: value),
  );

  Future<bool> saveLinkedin(String raw) {
    final String v = raw.trim();
    return _write(
      () => ref
          .read(discoverRepositoryProvider)
          .updateSettings(
            linkedinUrl: v.isEmpty ? null : v,
            clearLinkedinUrl: v.isEmpty,
          ),
      saved: 'Saved.',
    );
  }

  Future<bool> _write(
    Future<DiscoverMembership> Function() send, {
    String? saved,
  }) async {
    if (state.saving) return false;
    state = const DiscoverSave(saving: true);
    try {
      final DiscoverMembership m = await send();
      if (!ref.mounted) return false;
      state = DiscoverSave(saved: saved);
      ref.read(discoverMembershipControllerProvider.notifier).settle(m);
      ref
        ..invalidate(discoverFeedControllerProvider)
        ..invalidate(discoverPeopleProvider)
        ..invalidate(discoverActivityProvider);
      return true;
    } on Object catch (e) {
      if (!ref.mounted) return false;
      state = DiscoverSave(error: discoverMessage(e));
      ref.invalidate(discoverMembershipControllerProvider);
      return false;
    }
  }
}

// ── Follow, hide, report, "I can't find it" ─────────────────────────────────

class DiscoverPending {
  const DiscoverPending({this.busy = const <String>{}, this.error});

  /// The keys (or ids) with a write in flight.
  final Set<String> busy;
  final String? error;
}

@riverpod
class DiscoverSocialActions extends _$DiscoverSocialActions {
  @override
  DiscoverPending build() => const DiscoverPending();

  Future<bool> follow(String key, {required bool follow}) => _run(
    key,
    () =>
        ref.read(discoverRepositoryProvider).setFollowing(key, follow: follow),
    after: () => ref
      ..invalidate(discoverPeopleProvider)
      ..invalidate(discoverMemberProvider(key))
      ..invalidate(discoverMembershipControllerProvider),
  );

  /// Hide (also unfollows) or show again.
  Future<bool> hide(String key, {required bool hide}) => _run(
    key,
    () => ref.read(discoverRepositoryProvider).setHidden(key, hide: hide),
    after: () {
      if (hide) {
        ref.read(discoverFeedControllerProvider.notifier).dropAuthor(key);
      } else {
        ref.invalidate(discoverFeedControllerProvider);
      }
      ref
        ..invalidate(discoverPeopleProvider)
        ..invalidate(discoverMemberProvider(key))
        ..invalidate(discoverMembershipControllerProvider);
    },
  );

  /// Report a post (also hides its author for the viewer).
  Future<bool> report(DiscoverPost post, String reason) => _run(
    post.id,
    () => ref.read(discoverRepositoryProvider).reportPost(post.id, reason),
    after: () {
      ref
          .read(discoverFeedControllerProvider.notifier)
          .dropAuthor(post.author.key);
      ref.invalidate(discoverMembershipControllerProvider);
    },
  );

  /// The post's author cannot find a comment on LinkedIn.
  Future<bool> reportMissing(String commentId) => _run(
    commentId,
    () => ref.read(discoverRepositoryProvider).reportMissing(commentId),
    after: () => ref.invalidate(discoverActivityProvider),
  );

  void clearError() {
    if (state.error != null) state = DiscoverPending(busy: state.busy);
  }

  Future<bool> _run(
    String id,
    Future<Object?> Function() send, {
    required void Function() after,
  }) async {
    if (state.busy.contains(id)) return false;
    state = DiscoverPending(busy: <String>{...state.busy, id});
    try {
      await send();
      if (!ref.mounted) return false;
      state = DiscoverPending(busy: <String>{...state.busy}..remove(id));
      after();
      return true;
    } on Object catch (e) {
      if (!ref.mounted) return false;
      state = DiscoverPending(
        busy: <String>{...state.busy}..remove(id),
        error: discoverMessage(e),
      );
      return false;
    }
  }
}

// ── The comment sheet ───────────────────────────────────────────────────────

enum CommentStep { write, back, done }

class DiscoverCommentState {
  const DiscoverCommentState({
    this.step = CommentStep.write,
    this.angle = DiscoverAngle.experience,
    this.draft,
    this.draftSeq = 0,
    this.drafting = false,
    this.draftError,
    this.refusal,
    this.claiming = false,
    this.claimError,
    this.result,
  });

  final CommentStep step;
  final DiscoverAngle angle;

  /// Plexa's latest draft. [draftSeq] moves with each, so the field knows to
  /// take it (and keeps the person's own edits otherwise).
  final String? draft;
  final int draftSeq;
  final bool drafting;
  final String? draftError;

  /// The plan said no: the sheet gives way to the plan sheet.
  final PlanRefusal? refusal;
  final bool claiming;
  final String? claimError;
  final DiscoverClaimResult? result;

  DiscoverCommentState copyWith({
    CommentStep? step,
    DiscoverAngle? angle,
    bool? drafting,
    bool? claiming,
  }) => DiscoverCommentState(
    step: step ?? this.step,
    angle: angle ?? this.angle,
    draft: draft,
    draftSeq: draftSeq,
    drafting: drafting ?? this.drafting,
    refusal: refusal,
    claiming: claiming ?? this.claiming,
    result: result,
  );
}

/// One post's comment sheet: draft → copy & open → "I've posted it".
/// We post nothing: the member posts on LinkedIn themselves.
@riverpod
class DiscoverCommentController extends _$DiscoverCommentController {
  @override
  DiscoverCommentState build(String postId) => const DiscoverCommentState();

  /// A post already claimed opens on its outcome.
  void openDone() => state = state.copyWith(step: CommentStep.done);

  Future<void> draft({DiscoverAngle? angle, String? avoid}) async {
    if (state.drafting) return;
    final DiscoverAngle a = angle ?? state.angle;
    state = state.copyWith(angle: a, drafting: true);
    try {
      final String text = await ref
          .read(discoverRepositoryProvider)
          .draftComment(postId, angle: a, avoid: avoid);
      if (!ref.mounted) return;
      state = DiscoverCommentState(
        step: state.step,
        angle: a,
        draft: text,
        draftSeq: state.draftSeq + 1,
      );
    } on PlanRefusal catch (r) {
      if (!ref.mounted) return;
      state = DiscoverCommentState(
        angle: a,
        draft: state.draft,
        draftSeq: state.draftSeq,
        refusal: r,
      );
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = DiscoverCommentState(
        angle: a,
        draft: state.draft,
        draftSeq: state.draftSeq,
        draftError: discoverMessage(e),
      );
    }
  }

  /// After Copy & open LinkedIn.
  void toBack() => state = state.copyWith(step: CommentStep.back);
  void toWrite() => state = state.copyWith(step: CommentStep.write);

  Future<bool> claim() async {
    if (state.claiming) return false;
    state = state.copyWith(claiming: true);
    try {
      final DiscoverClaimResult r = await ref
          .read(discoverRepositoryProvider)
          .claimComment(postId);
      if (!ref.mounted) return false;
      state = DiscoverCommentState(
        step: CommentStep.done,
        angle: state.angle,
        draft: state.draft,
        draftSeq: state.draftSeq,
        result: r,
      );
      ref.read(discoverFeedControllerProvider.notifier).applyClaim(postId, r);
      ref
        ..invalidate(discoverActivityProvider)
        // A member page open behind the sheet shows the claim too.
        ..invalidate(discoverMemberProvider);
      // A counted comment moves the comments level and the levels' standing.
      if (r.counted) {
        ref.invalidate(feedCommentsProvider);
        refreshContestStanding(ref.invalidate);
      }
      return true;
    } on Object catch (e) {
      if (!ref.mounted) return false;
      state = DiscoverCommentState(
        step: CommentStep.back,
        angle: state.angle,
        draft: state.draft,
        draftSeq: state.draftSeq,
        claimError: discoverMessage(e),
      );
      return false;
    }
  }

  /// The plan sheet was shown; the refusal is spent.
  void clearRefusal() => state = DiscoverCommentState(
    angle: state.angle,
    draft: state.draft,
    draftSeq: state.draftSeq,
  );
}
