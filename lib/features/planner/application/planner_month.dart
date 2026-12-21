import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/network/failure.dart';

import '../../posts/data/post_library_repositories.dart'
    show postLibraryRepositoryProvider;
import '../../posts/domain/post_library_repository.dart';
import '../data/planner_repositories.dart';
import '../domain/plan_slot.dart';
import '../domain/planner_repository.dart';
import '../domain/weekly_article.dart';
import '../presentation/month/month_model.dart';

part 'planner_month.g.dart';

/// One month of the Planner, read at once (LandingPlanner, 30 Nov 2026): the
/// web's `useMonthPlans` — every planner week that overlaps the month, and
/// the newsletter of each planned one.
///
/// The app's planner reads ONE week (`plannerControllerProvider`); the month
/// view needs up to six, so this reads them side by side through the same
/// repository calls. The week the day sheet works on is still the
/// controller's: the page lays that week's live plan over this read, so a
/// post written, approved or given an image shows on its card at once.
class PlannerMonthRead {
  const PlannerMonthRead({
    required this.month,
    required this.currentWeekNumber,
    required this.season,
    required this.anchor,
    required this.weeks,
    required this.plans,
    required this.articles,
    required this.readAt,
  });

  final PlannerMonth month;
  final int currentWeekNumber;
  final int season;

  /// Week 1's Sunday.
  final DateTime anchor;
  final List<MonthWeek> weeks;

  /// Each week's stored plan; null while the week is not planned yet.
  final Map<int, WeekPlan?> plans;

  /// Each planned week's newsletter (absent when its read failed).
  final Map<int, ArticleState> articles;

  /// When this read landed — "your month as of 6:41 pm" once a refresh fails.
  final DateTime readAt;
}

@riverpod
Future<PlannerMonthRead> plannerMonth(Ref ref, PlannerMonth month) async {
  final PlannerRepository repo = ref.watch(plannerRepositoryProvider);
  final PlannerState now = await repo.fetchWeek();
  final int current = now.currentWeekNumber;
  final int season = now.plan?.season ?? now.currentSeason;
  final DateTime anchor = journeyAnchorFor(
    currentWeekNumber: current,
    today: DateTime.now(),
  );
  final List<MonthWeek> weeks = monthWeeks(month, anchor);

  final List<WeekPlan?> plans = await Future.wait(<Future<WeekPlan?>>[
    for (final MonthWeek w in weeks)
      w.weekNumber == current
          ? Future<WeekPlan?>.value(now.plan)
          : repo
                .fetchWeek(week: w.weekNumber, season: season)
                .then((PlannerState s) => s.plan),
  ]);
  final Map<int, WeekPlan?> byWeek = <int, WeekPlan?>{
    for (int i = 0; i < weeks.length; i++) weeks[i].weekNumber: plans[i],
  };

  // A newsletter is read only for a planned week whose article day falls in
  // the month; a failed read leaves the card on what the plan says.
  final List<MonthWeek> withLetter = <MonthWeek>[
    for (final MonthWeek w in weeks)
      if (byWeek[w.weekNumber] != null &&
          weekDays(w, byWeek[w.weekNumber]).any(
            (MonthDay d) =>
                d.kind == MonthDayKind.article && month.contains(d.date),
          ))
        w,
  ];
  final List<ArticleState?> letters = await Future.wait(<Future<ArticleState?>>[
    for (final MonthWeek w in withLetter)
      repo
          .fetchArticle(week: w.weekNumber, season: season)
          .then<ArticleState?>((ArticleState a) => a)
          .catchError((Object _) => null),
  ]);

  return PlannerMonthRead(
    month: month,
    currentWeekNumber: current,
    season: season,
    anchor: anchor,
    weeks: weeks,
    plans: byWeek,
    articles: <int, ArticleState>{
      for (int i = 0; i < withLetter.length; i++)
        if (letters[i] case final ArticleState a) withLetter[i].weekNumber: a,
    },
    readAt: DateTime.now(),
  );
}

/// A week's article body: the mobile article read carries none, and the
/// newsletter card counts its words and copies it.
@Riverpod(keepAlive: true)
Future<String> plannerArticleBody(Ref ref, int week, int season) => ref
    .watch(plannerRepositoryProvider)
    .fetchArticleBody(week: week, season: season);

/// How the server begins Publish now's refusal when the publish gate holds a
/// post (`publishUserPostNow`): "This post still breaks a LinkedIn writing
/// rule: … Edit it, then publish." The web's `REVIEW_HOLD_MESSAGE_PREFIX`.
const String kReviewHoldMessagePrefix =
    'This post still breaks a LinkedIn writing rule';

/// True for Publish now's "held by the review" refusal — shown as it is,
/// never read as a lost connection (the web's `isReviewHoldMessage`).
bool isReviewHoldMessage(String? message) =>
    message != null && message.startsWith(kReviewHoldMessagePrefix);

/// What a Publish now came to. The page only shows it.
sealed class PublishOutcome {
  const PublishOutcome();
}

/// LinkedIn took the post.
final class PublishDone extends PublishOutcome {
  const PublishDone();
}

/// The review held the post; [reason] names the fixes, shown as it is.
final class PublishHeld extends PublishOutcome {
  const PublishHeld(this.reason);
  final String reason;
}

/// The LinkedIn connection has expired — reconnect under Accounts.
final class PublishReconnect extends PublishOutcome {
  const PublishReconnect();
}

/// No answer came back (offline, or the request never reached us).
final class PublishNetworkError extends PublishOutcome {
  const PublishNetworkError();
}

/// The request reached us and the answer did not come in time: the post may
/// still go out, so the user checks before trying again.
final class PublishTimedOut extends PublishOutcome {
  const PublishTimedOut();
}

/// The server refused, with its own [reason] when it gave one.
final class PublishFailed extends PublishOutcome {
  const PublishFailed(this.reason);
  final String? reason;
}

/// Reads a failed publish: the server's reason is the [Failure]'s message
/// that the error interceptor puts on `DioException.error`.
PublishOutcome publishOutcomeOf(Object error) {
  final Object? inner = error is DioException ? error.error : error;
  if (inner is! Failure) return const PublishFailed(null);
  final String? reason = inner.message?.trim().isEmpty ?? true
      ? null
      : inner.message!.trim();
  if (isReviewHoldMessage(reason)) return PublishHeld(reason!);
  if (inner.errorCode == 'LINKEDIN_TOKEN_EXPIRED' ||
      (reason != null &&
          RegExp(
            'token|reconnect|expired',
            caseSensitive: false,
          ).hasMatch(reason))) {
    return const PublishReconnect();
  }
  return switch (inner) {
    TimeoutFailure() => const PublishTimedOut(),
    NetworkFailure() when reason == null => const PublishNetworkError(),
    _ => PublishFailed(reason),
  };
}

/// The month's card actions — approve, publish now, back to draft — on any
/// week of the month, not only the week the planner controller holds.
class PlannerMonthActions {
  const PlannerMonthActions(this._planner, this._posts);

  final PlannerRepository _planner;
  final PostLibraryRepository _posts;

  Future<ApproveResult> approve(WeekPlan plan, int slotIndex) =>
      _planner.approveSlot(planId: plan.id, slotIndex: slotIndex);

  /// Publishes the post, then marks its day published. Never throws: a
  /// refusal comes back as a [PublishOutcome]. A failed slot write after
  /// LinkedIn took the post is left for the next read to show.
  Future<PublishOutcome> publish(
    WeekPlan plan,
    int slotIndex,
    String postId,
  ) async {
    try {
      await _posts.publish(postId);
    } on Object catch (e) {
      return publishOutcomeOf(e);
    }
    try {
      await _planner.updateSlot(
        planId: plan.id,
        slotIndex: slotIndex,
        status: SlotStatus.published,
      );
    } on Object {
      // The post went out; the slot catches up on the next read.
    }
    return const PublishDone();
  }

  /// The post back to `draft` with no time, then the slot to `generated` —
  /// the post first, because it is what the publish task reads. If the slot
  /// write fails, the post is put back to approved at [scheduledFor] (the
  /// slot's time), best effort, so the card and the post never disagree
  /// about whether it goes out; the slot's error is rethrown.
  Future<void> backToDraft(
    WeekPlan plan,
    int slotIndex,
    String postId, {
    DateTime? scheduledFor,
  }) async {
    await _posts.update(
      postId,
      status: PostLibraryStatus.draft,
      clearSchedule: true,
    );
    try {
      await _planner.updateSlot(
        planId: plan.id,
        slotIndex: slotIndex,
        status: SlotStatus.generated,
      );
    } on Object {
      try {
        await _posts.update(
          postId,
          status: PostLibraryStatus.approved,
          scheduledFor: scheduledFor,
        );
      } on Object {
        // Best effort: the next read shows where the post stands.
      }
      rethrow;
    }
  }
}

@riverpod
PlannerMonthActions plannerMonthActions(Ref ref) => PlannerMonthActions(
  ref.watch(plannerRepositoryProvider),
  ref.watch(postLibraryRepositoryProvider),
);
