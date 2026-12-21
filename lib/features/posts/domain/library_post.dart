import 'package:freezed_annotation/freezed_annotation.dart';

part 'library_post.freezed.dart';
part 'library_post.g.dart';

/// Where a post is in its life, as the SERVER reports it.
///
/// These are the `Post.status` strings the web's `statusConfig` keys on in
/// `app/(dashboard)/posts/page.tsx` plus the two the calendar's `STATUS_META`
/// adds (`scheduled`, `failed`). The column is a free-text string server-side,
/// so the parse is deliberately tolerant: an unrecognised value falls back to
/// [draft], which is exactly what the web does (its `statusConfig[...]` lookup
/// misses and it renders the grey/neutral treatment).
///
/// This is NOT the same enum as the Drift mirror's old `PostStatus`. That one
/// describes the OFFLINE Drift mirror, which only ever holds four states. This
/// one is the server's vocabulary, and the two must not be conflated — the
/// server's `pending_approval` and `approved` have no Drift equivalent and are
/// precisely the states the library screen exists to let the user resolve.
enum PostLibraryStatus {
  @JsonValue('draft')
  draft,

  /// Written, waiting on the user (or Slack) to approve it.
  @JsonValue('pending_approval')
  pendingApproval,

  /// Approved — Cloud Tasks will publish it.
  @JsonValue('approved')
  approved,

  /// Has a `scheduledFor` and is queued.
  @JsonValue('scheduled')
  scheduled,

  /// Live on LinkedIn.
  @JsonValue('published')
  published,

  @JsonValue('rejected')
  rejected,

  /// The publish attempt failed. `Post.failureReason` records why (not exposed
  /// on the mobile API yet — see the summary).
  @JsonValue('failed')
  failed;

  /// The exact string the API expects back in a `?status=` filter or a PATCH.
  String get wire => switch (this) {
    PostLibraryStatus.draft => 'draft',
    PostLibraryStatus.pendingApproval => 'pending_approval',
    PostLibraryStatus.approved => 'approved',
    PostLibraryStatus.scheduled => 'scheduled',
    PostLibraryStatus.published => 'published',
    PostLibraryStatus.rejected => 'rejected',
    PostLibraryStatus.failed => 'failed',
  };

  /// The inverse of [wire] — a wire string back to the enum.
  ///
  /// Unknown strings fall to [draft] rather than throwing. A status this
  /// client has not been taught yet must not take a whole list down; the row
  /// still renders and the user can still open it.
  static PostLibraryStatus fromWire(Object? value) => switch (value) {
    'draft' => PostLibraryStatus.draft,
    'pending_approval' => PostLibraryStatus.pendingApproval,
    'approved' => PostLibraryStatus.approved,
    'scheduled' => PostLibraryStatus.scheduled,
    'published' => PostLibraryStatus.published,
    'rejected' => PostLibraryStatus.rejected,
    'failed' => PostLibraryStatus.failed,
    _ => PostLibraryStatus.draft,
  };

  /// The label the web prints in the status pill.
  String get label => switch (this) {
    PostLibraryStatus.draft => 'Draft',
    PostLibraryStatus.pendingApproval => 'Pending',
    PostLibraryStatus.approved => 'Approved',
    PostLibraryStatus.scheduled => 'Scheduled',
    PostLibraryStatus.published => 'Published',
    PostLibraryStatus.rejected => 'Rejected',
    PostLibraryStatus.failed => 'Failed',
  };
}

/// Engagement counters for a post.
///
/// `reactions` is only populated by the detail endpoint — the list endpoint's
/// `select` deliberately omits it to keep the row narrow, so it is 0 in a list
/// payload and the list must not claim to show reactions.
@freezed
abstract class PostMetrics with _$PostMetrics {
  const factory PostMetrics({
    @Default(0) int impressions,
    @Default(0) int comments,
    @Default(0) int shares,
    @Default(0) int reactions,
  }) = _PostMetrics;

  factory PostMetrics.fromJson(Map<String, dynamic> json) =>
      _$PostMetricsFromJson(json);
}

/// The LinkedIn account a post belongs to. Detail payload only.
@freezed
abstract class PostAuthor with _$PostAuthor {
  const factory PostAuthor({required String id, String? profileName}) =
      _PostAuthor;

  factory PostAuthor.fromJson(Map<String, dynamic> json) =>
      _$PostAuthorFromJson(json);
}

bool _trueOnly(Object? v) => v == true;

/// Why a `failed` post did not go out — `PostFailure` in `lib/post-failure.ts`.
/// Detail payload only; never the raw reason the publish pipeline wrote.
///
/// [kind] is `held` (it still breaks a writing rule), `reconnect` (the
/// LinkedIn connection expired, or none was connected — [noAccount]),
/// `refused` (LinkedIn said no) or anything else, read as `other`.
@freezed
abstract class PostFailure with _$PostFailure {
  const factory PostFailure({
    @Default('other') String kind,

    /// When it was stopped, when known.
    DateTime? at,

    /// For a held post: the writing rules it still breaks, in words.
    @Default(<String>[]) List<String> notes,
    @JsonKey(fromJson: _trueOnly) @Default(false) bool noAccount,
  }) = _PostFailure;

  factory PostFailure.fromJson(Map<String, dynamic> json) =>
      _$PostFailureFromJson(json);
}

/// A Substance Bank item a post was written from — the user's own words.
/// Detail payload only (`writtenFrom` in `DetailedPost`).
@freezed
abstract class PostMaterial with _$PostMaterial {
  const factory PostMaterial({
    @Default('') String text,
    @Default('') String kind,
    DateTime? addedAt,
  }) = _PostMaterial;

  factory PostMaterial.fromJson(Map<String, dynamic> json) =>
      _$PostMaterialFromJson(json);
}

/// The stored playbook review of a post's text — `SlotReview` in
/// `lib/services/post.service.ts` (`storedSlotReview`). Detail payload only.
@freezed
abstract class PostReview with _$PostReview {
  const factory PostReview({
    @Default(false) bool ok,
    @Default(<String>[]) List<String> errors,
    @Default(<String>[]) List<String> warnings,
    @JsonKey(fromJson: _trueOnly) @Default(false) bool refined,
  }) = _PostReview;

  factory PostReview.fromJson(Map<String, dynamic> json) =>
      _$PostReviewFromJson(json);
}

/// The planner day a post fills (`plannedSlot`). Detail payload only; null
/// for a post no planner day points at — "Fix with AI" needs one.
@freezed
abstract class PostPlannedSlot with _$PostPlannedSlot {
  const factory PostPlannedSlot({
    required int weekNumber,
    required int dayIndex,
  }) = _PostPlannedSlot;

  factory PostPlannedSlot.fromJson(Map<String, dynamic> json) =>
      _$PostPlannedSlotFromJson(json);
}

/// The figures the user typed for a published post (`reach`): LinkedIn
/// shares none with apps. A figure nobody reported stays null, never 0.
@freezed
abstract class PostReach with _$PostReach {
  const factory PostReach({
    int? impressions,
    int? reactions,
    int? comments,
    int? reposts,
  }) = _PostReach;

  factory PostReach.fromJson(Map<String, dynamic> json) =>
      _$PostReachFromJson(json);
}

/// A LinkedIn poll a post carries (`Post.pollData`, `PollData` on the web):
/// the question, two to four options and how many days it runs. Detail
/// payload only. The column is free JSON, so [tryParse] reads it the way the
/// web's preview does — a question and at least two options, else no poll.
class PostPoll {
  const PostPoll({
    required this.question,
    required this.options,
    required this.duration,
  });

  final String question;
  final List<String> options;

  /// Days the poll runs; 0 when the stored row does not say.
  final int duration;

  static PostPoll? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final Object? q = raw['question'];
    final Object? opts = raw['options'];
    if (q is! String || q.trim().isEmpty || opts is! List) return null;
    final List<String> options = <String>[
      for (final Object? o in opts)
        if (o is String && o.trim().isNotEmpty) o,
    ];
    if (options.length < 2) return null;
    final Object? d = raw['duration'];
    return PostPoll(
      question: q,
      options: options,
      duration: d is num ? d.toInt() : int.tryParse('$d') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'question': question,
    'options': options,
    'duration': duration,
  };
}

PostPoll? _pollOf(Object? raw) => PostPoll.tryParse(raw);
Object? _pollToJson(PostPoll? poll) => poll?.toJson();

/// A post as the mobile API serves it — `ListedPost` / `DetailedPost` in
/// `lib/services/post.service.ts`.
///
/// **[id] is the server id (a cuid).** It is never the local Drift
/// autoincrement the deleted Drift mirror carried. Every `/posts/{id}` route keys on
/// this value, and interpolating the local int is what made every publish,
/// schedule and retry 404 in the previous version of this app. The two models
/// are kept apart precisely so the wrong id cannot be passed by accident: there
/// is no conversion between them anywhere in this slice.
@freezed
abstract class LibraryPost with _$LibraryPost {
  const LibraryPost._();

  const factory LibraryPost({
    required String id,
    String? title,
    @Default('') String content,
    String? imageUrl,

    /// The ~5–15 KB thumbnail the upload pipeline writes. Prefer it in a list;
    /// a library of 50 rows must not pull 50 LinkedIn-sized artifacts.
    String? imageThumbUrl,
    @Default(<String>[]) List<String> imageUrls,
    @JsonKey(unknownEnumValue: PostLibraryStatus.draft)
    @Default(PostLibraryStatus.draft)
    PostLibraryStatus status,
    String? linkedinUrl,
    required DateTime createdAt,
    DateTime? updatedAt,
    DateTime? publishedAt,
    DateTime? scheduledFor,
    PostMetrics? metrics,

    /// Detail payload only.
    PostAuthor? account,

    /// Detail payload only: the user edited the text themselves. The publish
    /// gate passes an edited playbook post as it is, so its review is advice,
    /// not a hold — and "Fix with AI" would rewrite the user's own words.
    @JsonKey(fromJson: _trueOnly) @Default(false) bool contentEdited,

    /// Detail payload only: Plexa wrote it (the meta line's "Written by
    /// Plexa on …", as the web's post page says).
    @JsonKey(fromJson: _trueOnly) @Default(false) bool aiWritten,

    /// Detail payload only: why a `failed` post did not go out.
    PostFailure? failure,

    /// Detail payload only: the material it was written from.
    @Default(<PostMaterial>[]) List<PostMaterial> writtenFrom,

    /// Detail payload only: the stored review of the text it holds.
    PostReview? review,

    /// Detail payload only: the planner day it fills, if any.
    PostPlannedSlot? plannedSlot,

    /// Detail payload only: the figures the user typed, and when they were
    /// true (null when none were typed).
    PostReach? reach,
    DateTime? reachMeasuredAt,

    /// Detail payload only: the LinkedIn poll a poll-format post carries.
    @JsonKey(name: 'pollData', fromJson: _pollOf, toJson: _pollToJson)
    PostPoll? poll,
  }) = _LibraryPost;

  factory LibraryPost.fromJson(Map<String, dynamic> json) =>
      _$LibraryPostFromJson(json);

  /// `getPostTitle` on the web: the title, else the first 60 characters of the
  /// body, else a placeholder. Reproduced exactly, including the ellipsis.
  String get displayTitle {
    final String? t = title;
    if (t != null && t.trim().isNotEmpty) return t;
    if (content.trim().isEmpty) return 'Untitled Post';
    return content.length > 60 ? '${content.substring(0, 60)}...' : content;
  }

  /// `getDisplayDate` on the web.
  ///
  /// A post that is going out later shows WHEN it goes out, not when it was
  /// written — the creation date is always the day before and reading it as the
  /// publish date is the confusion this rule exists to remove.
  DateTime get displayDate =>
      (scheduledFor != null && status != PostLibraryStatus.published)
      ? scheduledFor!
      : createdAt;

  /// `getPostImageSrc` on the web: thumbnail → full image → first carousel
  /// slide. Data URLs are included, because posts generated before the Supabase
  /// upload pipeline was wired into Cloud Tasks store base64 in `imageUrl`.
  String? get imageSrc {
    if (imageThumbUrl != null && imageThumbUrl!.isNotEmpty) {
      return imageThumbUrl;
    }
    if (imageUrl != null && imageUrl!.isNotEmpty) return imageUrl;
    return imageUrls.isNotEmpty ? imageUrls.first : null;
  }

  /// Every image this post carries, whether it came from the carousel array or
  /// the single-image column.
  List<String> get allImages {
    if (imageUrls.isNotEmpty) return imageUrls;
    final String? single = imageUrl;
    return (single != null && single.isNotEmpty)
        ? <String>[single]
        : const <String>[];
  }

  bool get isPublished => status == PostLibraryStatus.published;

  /// A held post that is fixed now: the user rewrote it, or its review
  /// passes (the web's `heldFixed`).
  bool get heldFixed => contentEdited || (review?.ok ?? false);

  /// The web shows Approve for anything not already published or approved.
  bool get canApprove =>
      status != PostLibraryStatus.published &&
      status != PostLibraryStatus.approved;

  /// Approved and waiting on the scheduler — the web's "✓ Ready" badge.
  bool get isReady => status == PostLibraryStatus.approved;

  /// Whether the user has to do something about this one before it can go out.
  bool get needsAttention =>
      status == PostLibraryStatus.pendingApproval ||
      status == PostLibraryStatus.failed ||
      status == PostLibraryStatus.rejected;
}

/// One page of the library.
///
/// The server paginates by keyset: [nextCursor] is the id of the last post in
/// this window, and the next request asks for posts created before it.
@freezed
abstract class PostPage with _$PostPage {
  const factory PostPage({
    @Default(<LibraryPost>[]) List<LibraryPost> posts,
    String? nextCursor,
    @Default(false) bool hasMore,
  }) = _PostPage;
}
