import '../../../core/plan/plan_refusal.dart';
import '../../home/domain/roadmap_progress.dart';
import '../../plexa/domain/plexa_day.dart';
import 'comment_draft.dart';
import 'connection_target.dart';
import 'top_voice.dart';

export '../../home/domain/roadmap_progress.dart';
export 'comment_draft.dart';
export 'connection_target.dart';
export '../../plexa/domain/plexa_day.dart'
    show PlexaLane, PlexaSession, plexaItemId;
export 'top_voice.dart';
export 'engagement_mission.dart';

/// Why a generation could not happen.
///
/// The two daily habits are the only screens in the app that can be refused for
/// a reason the user can DO something about, so the refusal is typed rather
/// than collapsed into one "unavailable". Each value maps to a different screen
/// and a different next action; a single error card would send a user with an
/// empty profile to the pricing page.
enum EngagementBlock {
  /// 402 `INSUFFICIENT_XP` (reason `NOT_ENTITLED`) — no plan. The code name
  /// is a leftover from wallet XP, which is retired. Next action: see plans.
  needsPlan,

  /// 402 `LIMIT_REACHED` — the plan covers this, but today's or this month's
  /// allowance is used. Next action: wait; the message says until when.
  limitReached,

  /// 400 `PROFILE_INCOMPLETE` — no profession on the profile, or a placeholder
  /// one ("Professional", "User"). Next action: finish the profile. The server
  /// refuses BEFORE the generation counts against the plan, which is the
  /// point of the check.
  profileIncomplete,

  /// Anything else — a model failure, a dropped connection, a 5xx. Retryable.
  unavailable,
}

/// A refusal from an engagement endpoint.
///
/// Carries the server's own sentence where there is one: the backend words
/// these better than a client-side guess can, and quoting it is how the user
/// finds out that (say) their headline is the problem rather than their plan.
class EngagementFailure implements Exception {
  const EngagementFailure(this.kind, {this.message, this.refusal});

  final EngagementBlock kind;

  /// The backend's message, when the envelope carried one.
  final String? message;

  /// The parsed plan refusal for [EngagementBlock.needsPlan] and
  /// [EngagementBlock.limitReached] — carries when a limit resets.
  final PlanRefusal? refusal;

  @override
  String toString() => 'EngagementFailure($kind, $message)';
}

/// Seam between the two daily-habit screens and the backend.
///
/// One repository for both screens because they are one habit: the roadmap
/// pairs "Comment on posts" and "Send connection requests" on every one of the
/// 66 days, and both close out through the same `/roadmap/progress` write.
abstract class EngagementRepository {
  /// `POST /ai/comments`.
  ///
  /// [topic] is normally empty — the server picks a broad, high-volume topic
  /// from the user's niche, and the web's topic field is unreachable in
  /// practice. It is passed through for the golden-hour deep link, which names
  /// the topic the user's own post is about.
  ///
  /// [force] asks for a different set — the web's "New set". It is the only
  /// call here that counts against today's limit again; a plain call replays
  /// the day's batch.
  Future<CommentBatch> generateComments({String? topic, bool force = false});

  /// `POST /ai/connections`.
  ///
  /// No input: the server reads the target audience off the user's profile
  /// (headline, falling back to profession) and refuses with
  /// [EngagementBlock.profileIncomplete] when there is nothing usable there.
  ///
  /// [force] asks for a different set, as [generateComments]'s does.
  Future<ConnectionBatch> findConnections({bool force = false});

  /// `POST /ai/style-memory` — fire and forget.
  ///
  /// Called when the user has rewritten a draft comment. Teaching the model the
  /// user's own edit is the entire mechanism behind the product's "sounds like
  /// me" claim, and it must never surface an error: the user did not ask for
  /// this call and cannot act on its failure.
  Future<void> teachStyle({required String text, String? topic});

  /// `GET /top-voices` — today's curated five, generating on the first ask.
  ///
  /// The upper half of the comments screen. Unlike [generateComments] this one
  /// has no cheap replay to hide behind: the service stores its picks before it
  /// returns, so the first call of the day is the one the plan counts and
  /// every later one is a replay, including the one Open Plexa makes through
  /// its own aggregate.
  ///
  /// Throws an [EngagementFailure] with [EngagementBlock.needsPlan] or
  /// [EngagementBlock.limitReached] when the plan refuses.
  Future<TopVoiceDay> fetchTopVoices();

  /// `PATCH /top-voices` — stamp that the user opened one to comment.
  ///
  /// The durable half of this screen's progress. The niche drafts below are
  /// marked sent in memory only; this one is a column, so it survives the app
  /// and is what Open Plexa reads and writes too.
  ///
  /// Returns false when the row was already stamped — by Plexa, or by a second
  /// tap. Not an error: the button has done its job either way.
  Future<bool> markTopVoiceActed(String shownId);

  /// `GET /plexa/day` — which individual items the user has already cleared.
  ///
  /// The two halves of a daily habit are kept in ONE row, which Open Plexa
  /// also reads and writes. These screens used to track it in memory only, and
  /// the controllers are auto-dispose: tapping through to the dashboard and
  /// back already showed `0 of 10` over work that had been done, while the
  /// chat two taps away showed the correct count. Two surfaces openly
  /// disagreeing about the same day.
  ///
  /// Only the session is read. The aggregate's `items` belong to the chat —
  /// these screens have their own batches and their own rendering.
  Future<PlexaSession> fetchDaySession();

  /// `POST /plexa/day` — record that one item was cleared, or undo it.
  ///
  /// [itemId] comes from [plexaItemId], which mirrors the server's scheme.
  Future<PlexaSession> setDayItemDone({
    required PlexaLane lane,
    required String itemId,
    bool done,
  });

  /// `GET /roadmap/progress` — which day it is and what is already done.
  Future<RoadmapProgress> fetchRoadmapProgress();

  /// `POST /roadmap/progress` — credit the step.
  ///
  /// Idempotent server-side, so a double tap cannot double-award.
  Future<void> completeStep({required int levelId, required int stepId});
}
