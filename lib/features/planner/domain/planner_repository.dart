import 'dart:typed_data';

import '../../../core/plan/plan_refusal.dart';
import 'plan_slot.dart';
import 'post_formats.dart';
import 'video_script.dart';
import 'weekly_article.dart';

/// Reads and writes the week plan.
///
/// Backed by `/planner` and `/planner/article` on the mobile API. Those routes
/// did not exist until the web-alignment work added them — the planner is the
/// spine of the product, and the mobile app had no way to reach it.
abstract class PlannerRepository {
  /// The current week, or a specific one.
  Future<PlannerState> fetchWeek({int? week, int? season});

  /// Updates one slot — a title edit, or approving a generated draft.
  ///
  /// The server refuses to mark a slot `published` unless its post actually
  /// reached LinkedIn, so that transition is not something the client can
  /// drive; it happens as a side effect of publishing.
  Future<WeekPlan> updateSlot({
    required String planId,
    required int slotIndex,
    String? title,
    bool? titleEditedByUser,
    SlotStatus? status,
    String? posterTag,
  });

  /// Approves a generated draft.
  ///
  /// Separate from [updateSlot] because approving is two writes on the server,
  /// not one: the plan slot AND the Post row it points at, which is what
  /// actually queues the thing for publishing. Sending it through the generic
  /// slot patch is how mobile ended up marking slots "Approved" while the
  /// post stayed a draft and the day passed with nothing published.
  Future<ApproveResult> approveSlot({
    required String planId,
    required int slotIndex,
  });

  /// Writes the post for [slotIndex], or replaces it when [force] is true.
  ///
  /// Paid by the plan. Throws [PlannerGenerateFailure] rather than returning a
  /// sentinel, because the reasons are genuinely different actions for the
  /// user — get a plan, wait for a limit, connect an account, or simply try
  /// again — and collapsing
  /// them into null would lose the only thing that tells them which.
  Future<GeneratedSlot> generateSlotPost({
    required String planId,
    required int slotIndex,
    bool force = false,
  });

  /// The carousel counterpart of [generateSlotPost], for a slot whose format
  /// is `carousel`. Separate because the server route is separate; the caller
  /// branches on the slot's format rather than the repository guessing.
  Future<GeneratedSlot> generateSlotCarousel({
    required String planId,
    required int slotIndex,
    bool force = false,
  });

  /// Draws the poster for a slot that has just been written.
  ///
  /// A SECOND call on purpose. `generatePlannerPost` returns a body and no
  /// image — the poster is a separate, separately-priced model call, and the
  /// server has never drawn one as part of generating — so a client that stops
  /// at the first call leaves the day imageless. The web's planner makes
  /// exactly this pair, in this order; mobile made only the first half, which
  /// is why every planner post on the phone arrived as bare text.
  ///
  /// One image generation against the plan's limit, so it is only ever worth
  /// calling for a slot this request actually wrote.
  ///
  /// Returns the poster as a base64 `data:` URI, or null when none came back.
  Future<String?> generateSlotPoster({
    required String topic,
    required String content,
    required String posterTitle,

    /// The slot's post type — 'niche', 'general', 'productive', 'light'. Picks
    /// the poster's visual category AND keeps this path on the same provider
    /// the unattended chain would have used for the same day.
    required String slotType,
    required String userName,
    String? profileImageUrl,

    /// The style the WEEK chose. Null is a quiet downgrade to an unstyled
    /// poster — which is what every poster was before the reference library
    /// existed — not a failure.
    String? posterTag,
  });

  /// Hangs an image on a post that already exists.
  ///
  /// [imageUrl] is the raw `data:` URI [generateSlotPoster] returned, and that
  /// is deliberate: the server's own guard in `updateUserPost` turns it into a
  /// Storage upload. Uploading it from the phone first would be a second code
  /// path for the same bytes, and the one that pays mobile data for it.
  Future<void> attachPostImage({
    required String postId,
    required String imageUrl,
  });

  /// Replaces the week's topic and rewrites the unwritten days.
  ///
  /// Free, and non-destructive by design: days already generated, approved or
  /// published keep the posts they have. Returns the re-planned week.
  Future<WeekPlan> changeTopic({required String planId, required String topic});

  /// Rewrites one day's title. Free. Returns the new title.
  ///
  /// Clears the server's `titleEditedByUser` flag, so a title the user typed
  /// by hand is only ever replaced when they ask for it here.
  Future<String> regenerateTitle({
    required String planId,
    required int slotIndex,
  });

  /// The week's video scripts, in day order.
  ///
  /// Never throws for a read failure — the service swallows its own and
  /// returns an empty list, and this mirrors that: a database hiccup costs the
  /// planner its scripts, not its week.
  ///
  /// [week] and [season] are REQUIRED, unlike the article's. The route has no
  /// "current week" default, and the caller has better numbers anyway: the
  /// loaded plan's own, which guarantees the scripts belong to the week on
  /// screen rather than to whatever the server thinks today is.
  Future<List<VideoScript>> fetchWeekScripts({
    required int week,
    required int season,
  });

  /// Records that the user filmed and posted one.
  ///
  /// The ONLY way a script is ever closed out. LinkedIn's video upload is a
  /// different API from a text share and this product does not speak it, so no
  /// share URN ever comes back to match — exactly the newsletter's situation.
  ///
  /// Returns null when the slot has no script to close.
  Future<VideoScript?> markScriptPosted({
    required int weekNumber,
    required int season,
    required int dayIndex,
  });

  /// Writes the script for one slot on demand.
  ///
  /// Scripts are written on Sunday with the rest of the week; this is the
  /// path for when that did not happen, or when the user wants it early.
  /// Costs a model call, so the server rate-limits it as AI_EXPENSIVE.
  Future<VideoScript> generateScript({
    required int weekNumber,
    required int season,
    required int dayIndex,
    bool force,
  });

  /// The week's long-form article — Thursday's newsletter.
  /// "Fix with AI" for one post day (POST /planner/refine-post). Throws
  /// [PlannerActionFailure].
  Future<RefineResult> refinePost({
    required int weekNumber,
    required int season,
    required int dayIndex,
  });

  /// Stores the day's photo privately (POST /planner/photo multipart).
  /// Throws [PlannerActionFailure].
  Future<SlotPhotoUpload> uploadSlotPhoto({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required Uint8List bytes,
    required String filename,
  });

  /// Makes the day's image and writes it to the post (POST /planner/image).
  /// `consent` is the user ticking "send my photo to OpenAI" — never sent
  /// unasked. Throws [PlannerActionFailure].
  Future<SlotImageMade> makeSlotImage({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required SlotImageMode mode,
    bool consent = false,

    /// "Try another design" on the designed card (mode card; 1–1000).
    int? variant,

    /// A company page's poster style for this poster (mode poster).
    String? posterStyle,
  });

  /// "No image · Text only" on the image step, or back (PUT /planner/image).
  /// Calls no model and counts nothing. Throws [PlannerActionFailure].
  Future<bool> setSlotTextOnly({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required bool textOnly,
  });

  /// A company page's poster style for one day (the planner PATCH,
  /// `updates.posterStyle`); null goes back to the page's default. Calls no
  /// model. Throws [PlannerActionFailure].
  Future<void> setSlotPosterStyle({
    required String planId,
    required int slotIndex,
    required String? posterStyle,
  });

  /// Builds this week's first plan (POST /ai/init-week-plan) — a new user
  /// whose week has none yet. Idempotent on the server. Throws
  /// [PlannerActionFailure] with the server's sentence.
  Future<void> initWeekPlan();

  /// "Write it now" / "Pick another post" on the newsletter card (POST
  /// /write/article). Gated and counted as a post only when an article is
  /// written. Throws [PlannerActionFailure] (refusal set for the plan gate).
  Future<ArticleWritten> writeArticle({
    required int weekNumber,
    required int season,
    bool force = false,
    String? sourcePostId,
  });

  /// Whether the news search is on, and whether the system searches for
  /// this user (GET /planner/news). Never throws: off on any failure.
  Future<NewsStatus> fetchNewsStatus();

  /// Finds or refreshes the week's headlines (POST /planner/news). Throws
  /// [PlannerActionFailure].
  Future<NewsResult> findNews({required int weekNumber, required int season});

  /// Picks a headline while the day is open (PUT /planner/news). Throws
  /// [PlannerActionFailure].
  Future<NewsResult> pickNews({
    required int weekNumber,
    required int season,
    required int pickedIndex,
  });

  Future<ArticleState> fetchArticle({int? week, int? season});

  /// The article's BODY, fetched when it is actually read.
  ///
  /// [fetchArticle] returns the summary the planner screen draws and leaves
  /// the body out — it was ninety percent of that response for text the
  /// screen does not show. This is the call the article sheet and Copy make.
  Future<String> fetchArticleBody({int? week, int? season});

  /// Records the name of the newsletter the user created on LinkedIn.
  ///
  /// The only way this value is ever set. Nothing syncs it because nothing
  /// can, and until it is set `isFirstArticle` stays true — so the planner
  /// keeps asking the user to create a newsletter they already have, and every
  /// caption that mentions the article refers to it generically.
  ///
  /// Returns the stored name, which is [name] trimmed.
  Future<String> setNewsletterName(String name);

  /// Sets — or clears — the reminder for the week's article.
  ///
  /// **This does not publish anything**, and no caller should suggest it
  /// does. There is no articles endpoint on the scopes this product holds, so
  /// the only thing a time buys is a notification at it; the user still pastes
  /// the article across by hand.
  ///
  /// Null clears both the stored time and the booked task.
  ///
  /// Throws [PlannerScheduleRefused] when the article is already published or
  /// the time has passed — both of which carry the server's own sentence,
  /// because it says what to do next.
  Future<WeeklyArticle?> setArticleSchedule({
    required int weekNumber,
    required int season,
    required DateTime? when,
  });

  /// Records that the user pasted the article into LinkedIn themselves.
  Future<WeeklyArticle?> markArticlePublished({
    required int weekNumber,
    required int season,
    String? publishedUrl,
  });

  /// Saves the user's own edits ("Read and edit") — the title, the body, or
  /// both. Answers the body-less article.
  ///
  /// Throws [ArticleEditRefused] with the server's sentence for an empty or
  /// over-long value, a week with no article, or a published one (frozen).
  Future<WeeklyArticle?> editArticle({
    required int weekNumber,
    required int season,
    String? title,
    String? body,
  });

  /// "Not this week": the article did not go out. Not counted as published,
  /// any reminder cleared, and still markable as published afterwards.
  ///
  /// Throws [ArticleEditRefused] with the server's sentence.
  Future<WeeklyArticle?> skipArticle({
    required int weekNumber,
    required int season,
  });
}

/// The server refused an edit to — or "Not this week" on — the article, and
/// said why.
class ArticleEditRefused implements Exception {
  const ArticleEditRefused(this.message);

  final String message;

  @override
  String toString() => message;
}

/// What "Write it now" came to.
class ArticleWritten {
  const ArticleWritten({
    required this.article,
    this.firstComment,
    this.written = false,
  });

  final WeeklyArticle article;
  final String? firstComment;

  /// False when the stored article came back untouched.
  final bool written;
}

/// The server refused a reminder, and said why.
///
/// A typed failure rather than a bool because the two reasons need different
/// words — "you already published this one" and "pick a time that has not
/// passed" are different instructions — and the server's own sentence is
/// better than anything the client could compose from a code.
class PlannerScheduleRefused implements Exception {
  const PlannerScheduleRefused(this.message);

  final String message;

  @override
  String toString() => message;
}

/// What approving a slot actually did.
class ApproveResult {
  const ApproveResult({
    required this.plan,
    this.scheduledFor,
    this.postUpdated = false,
    this.held = false,
  });

  /// The publish gate held this AI-written post (it still breaks a playbook
  /// rule) and nothing changed since, so it was NOT approved again — it would
  /// only be held again at send time. Additive on the server (25 Nov 2026).
  final bool held;

  final WeekPlan plan;

  /// When it will publish, or null when the slot's moment has already passed
  /// (approved, but the user publishes it by hand) or there is no roadmap
  /// start to place it on. Never a past time — the server refuses to
  /// back-date.
  final DateTime? scheduledFor;

  /// False when the slot had no post to move — the plan was approved and
  /// nothing was queued. Worth saying out loud rather than implying success.
  final bool postUpdated;
}

/// The post a slot generation produced.
class GeneratedSlot {
  const GeneratedSlot({
    required this.postId,
    this.alreadyGenerated = false,
    this.content,
    this.posterTitle,
  });

  final String? postId;

  /// True when another request had already claimed the slot — a double-tap,
  /// or a retry that raced the first attempt. Success, not an error, and
  /// nothing was generated the second time.
  final bool alreadyGenerated;

  /// The body the model wrote.
  ///
  /// Carried back rather than re-read off the post, because the poster is
  /// drawn FROM this text and re-fetching what the server just handed us is a
  /// round-trip the user waits through for nothing.
  final String? content;

  /// The headline the server put on the slot, for the poster's title overlay.
  final String? posterTitle;
}

/// Why a slot generation did not produce a post.
class PlannerGenerateFailure implements Exception {
  const PlannerGenerateFailure({
    required this.kind,
    this.message,
    this.refusal,
    this.code,
  });

  final PlannerGenerateFailureKind kind;

  /// The server's error code, when it sent one — `NO_IDEA` is a SLAY day
  /// with no story: [message] is then Plexa's one question, answered in the
  /// chat Write.
  final String? code;

  /// A SLAY day with no story yet: [message] is Plexa's question.
  bool get isNoIdea => code == 'NO_IDEA';

  /// The server's own words where it sent them — a limit message names the
  /// feature and the period, which a generic string would lose.
  final String? message;

  /// The parsed plan refusal for [PlannerGenerateFailureKind.needsPlan] and
  /// [PlannerGenerateFailureKind.limitReached].
  final PlanRefusal? refusal;
}

enum PlannerGenerateFailureKind {
  /// 402 `INSUFFICIENT_XP` (reason `NOT_ENTITLED`) — no plan. The code name is
  /// left over from wallet XP, which is retired. Next action: see plans.
  needsPlan,

  /// 402 `LIMIT_REACHED` — the plan's allowance for this is used up. Next
  /// action: wait until it resets.
  limitReached,

  /// 400. Nothing to publish to, so nothing to generate for.
  noLinkedinAccount,

  /// 400 `NOT_A_POST_DAY`. This day is a video script, the newsletter, or
  /// rest — there is nothing for the post generator to make.
  ///
  /// A retry can never succeed, which is what separates it from [failed]: the
  /// answer is not "try again" but "this is not that kind of day". The server
  /// refuses before anything counts against the plan.
  notAPostDay,

  /// Anything else — the slot has been rolled back and a retry is sensible.
  failed,
}

/// A refusal from one of the playbook routes (refine, photo, image, news).
///
/// [refusal] is set for the plan gate (402 NOT_ENTITLED / LIMIT_REACHED) so
/// the screen can show [PlanLimitSheet]; otherwise [code] is the server's
/// (CONSENT_REQUIRED, NO_PHOTO, NO_POST, DAY_PASSED, TOO_EARLY, …) and
/// [message] its own sentence, shown as it is.
class PlannerActionFailure implements Exception {
  const PlannerActionFailure({this.code, this.message, this.refusal});

  final String? code;
  final String? message;
  final PlanRefusal? refusal;

  @override
  String toString() => message ?? code ?? 'PlannerActionFailure';
}
