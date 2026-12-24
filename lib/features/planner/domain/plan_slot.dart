import 'package:freezed_annotation/freezed_annotation.dart';

// DayKind lives in core/week, not here: the home roadmap reads it too, to
// decide whether a day gets a "Publish a post" mission, and neither feature
// should depend on the other. The web splits it out for the same reason.
export '../../../core/week/week_shape.dart' show DayKind;

import '../../../core/week/week_shape.dart';
import 'post_formats.dart';

part 'plan_slot.freezed.dart';
part 'plan_slot.g.dart';

/// Where a slot is in its life. Mirrors `DailyPostSlot['status']` in the web's
/// `lib/services/week-plan.service.ts`.
///
/// The order matters — it is the progression a slot moves through, and the
/// server reconciles a slot forward against the real post on every read.
enum SlotStatus {
  /// The week has a title for this day, but nothing is written yet.
  planned,

  /// Generation is in flight.
  generating,

  /// A draft exists and is waiting for the user to approve it.
  generated,

  /// Approved and scheduled. It will go out on its own.
  approved,

  /// Actually on LinkedIn.
  ///
  /// The server will only report this when the post has a real LinkedIn share
  /// URN — a client cannot claim it. A historic bug stamped slots 'published'
  /// on a FAILED publish, so the server now demotes any slot whose post never
  /// reached LinkedIn.
  published;

  static SlotStatus parse(String? raw) => switch (raw) {
    'generating' => SlotStatus.generating,
    'generated' => SlotStatus.generated,
    'approved' => SlotStatus.approved,
    'published' => SlotStatus.published,
    _ => SlotStatus.planned,
  };

  String get wire => name;
}

/// Tolerant reader for the slot's JSON objects (`review`, `news`,
/// `referencePhoto`): one malformed value must not fail the week's parse.
Map<String, dynamic>? _mapOrNull(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

Object? _passThrough(Map<String, dynamic>? v) => v;

bool _boolOrFalse(Object? v) => v == true;

String? _stringOrNull(Object? v) => v is String && v.isNotEmpty ? v : null;

/// One day of the week's plan.
///
/// ## The playbook week (25 Nov 2026)
///
/// `WEEK_SHAPE` in the web's `lib/week-shape.ts`:
///
///   Mon  post, role teach     we write it, the chain publishes it
///   Tue  rest
///   Wed  post, role story
///   Thu  article              the newsletter, pasted in by the user
///   Fri  post, role opinion
///   Sat  rest
///   Sun  rest
///
/// A post day planned in the playbook week also carries `role`, `formatId`,
/// `imageKind`, `formatFellBack`, `review`, `cardText`, `referencePhoto` and,
/// on the week's news day, `news` — all additive and absent on legacy rows.
/// Weeks planned before the change keep `video_script` on their lived days.
@freezed
abstract class PlanSlot with _$PlanSlot {
  const PlanSlot._();

  const factory PlanSlot({
    /// 'Monday' … 'Sunday'.
    required String day,

    /// The content type — 'niche', 'general', 'productive', 'poll'.
    @Default('general') String type,

    /// 'text' | 'image' | 'poll' | 'carousel'.
    @Default('text') String format,

    /// The day's poster, when one has been generated.
    ///
    /// Derived by the server on read (`getWeekPlan`) from the post this slot
    /// points at — a thumbnail where one exists, never an inline `data:` URI.
    /// Absent until the day is generated, and absent for a slot that produces
    /// no image.
    String? previewImageUrl,

    /// The same poster at full size, for the tap-to-open sheet.
    ///
    /// Separate from [previewImageUrl] because that one is a 160px thumbnail —
    /// right for the card, a smear at full width.
    String? fullImageUrl,

    /// The editorial angle the model was given. Free text it may rewrite.
    @Default('') String angle,
    @Default('') String title,
    @Default(false) bool titleEditedByUser,
    @Default(<String>[]) List<String> hashtags,
    @JsonKey(unknownEnumValue: SlotStatus.planned)
    @Default(SlotStatus.planned)
    SlotStatus status,

    /// The server id of the generated post, once one exists.
    String? postId,

    /// What this day produces. **Absent on every plan written before the
    /// pivot**, which is why it is nullable and why nothing reads it directly
    /// — go through [kind], the mirror of the web's `slotKind()`.
    ///
    /// Reading the raw field would resolve those rows to null and blank the
    /// grid for anyone mid-week when this shipped.
    @JsonKey(name: 'kind') String? rawKind,

    /// A maintenance-mode rest day. Reduced-cadence users get these.
    ///
    /// Pre-pivot rows carry only this, which is how [kind] reconstructs their
    /// kind: the product had exactly two states then, rest or a post.
    @Default(false) bool restDay,

    /// This slot carries a takeaway in its first comment. Decided by the
    /// planner rather than at generation time, so the user can see which days
    /// will have one before any of them are written.
    String? artifact,

    /// Which poster style this day gets — 'comparison', 'infographic', …
    /// A property of the WEEK, not a coin flip per post.
    String? posterTag,

    /// The role the day asked for (`teach | story | opinion`). Go through
    /// [role], which falls back to the format's own.
    @JsonKey(name: 'role', fromJson: _stringOrNull) String? rawRole,

    /// The playbook format (`numbered_steps`, `timeline`, …). Null on a
    /// legacy day — never [format], which shipped builds print raw.
    @JsonKey(fromJson: _stringOrNull) String? formatId,

    /// How the image is made. Go through [imageKind].
    @JsonKey(name: 'imageKind', fromJson: _stringOrNull) String? rawImageKind,

    /// The role's own formats had no facts behind them, so the day fell back
    /// to another list ("Add a real story to unlock story posts").
    @JsonKey(fromJson: _boolOrFalse) @Default(false) bool formatFellBack,

    /// The playbook review the server stored. Go through [review].
    @JsonKey(name: 'review', fromJson: _mapOrNull, toJson: _passThrough)
    Map<String, dynamic>? rawReview,

    /// The text a quote or text card prints.
    @JsonKey(fromJson: _stringOrNull) String? cardText,

    /// `{ path, uploadedAt }` in the PRIVATE bucket — a path, never a URL.
    @JsonKey(name: 'referencePhoto', fromJson: _mapOrNull, toJson: _passThrough)
    Map<String, dynamic>? rawReferencePhoto,

    /// The week's news headlines, on the news day only. Go through [news].
    @JsonKey(name: 'news', fromJson: _mapOrNull, toJson: _passThrough)
    Map<String, dynamic>? rawNews,

    /// `'slay'` on a day planned from the idea pool (3 Dec 2026): the post is
    /// written as a SLAY post. Go through [isSlay].
    @JsonKey(fromJson: _stringOrNull) String? writtenAs,

    /// `{ key, source, label, chosen, structureKey }` — where a SLAY day's
    /// idea comes from. Go through [ideaSource] / [ideaLabel].
    @JsonKey(name: 'idea', fromJson: _mapOrNull, toJson: _passThrough)
    Map<String, dynamic>? rawIdea,

    /// The library structure the day is written in ("Shape: …").
    @JsonKey(fromJson: _stringOrNull) String? structureName,

    /// "No image · Text only" was chosen for this day.
    @JsonKey(fromJson: _boolOrFalse) @Default(false) bool textOnly,

    /// A company page's poster style for this day (`professional`, `anime`,
    /// … — the web's `lib/poster-style.ts`), or null for the page's default.
    @JsonKey(fromJson: _stringOrNull) String? posterStyle,
  }) = _PlanSlot;

  factory PlanSlot.fromJson(Map<String, dynamic> json) =>
      _$PlanSlotFromJson(json);

  /// What this day produces, with pre-pivot rows reconstructed.
  ///
  /// The exact mirror of `slotKind()` in the web's `lib/week-shape.ts`:
  /// a row written before `kind` existed carries only `restDay`, so it
  /// resolves to the two states the product had at the time.
  DayKind get kind => rawKind != null
      ? DayKind.parse(rawKind)
      : (restDay ? DayKind.rest : DayKind.post);

  /// True when the chain publishes this day for the user. Mirrors
  /// `slotIsPublishable()`.
  bool get isPublishable => kind.isPublishable;

  /// We prepare it; the user posts it. Video scripts and the newsletter.
  bool get isHandoff => kind.isHandoff;

  /// Something exists to read.
  bool get hasPost => postId != null && postId!.isNotEmpty;

  /// The user has to do something about this one.
  bool get needsApproval => status == SlotStatus.generated;

  /// The day's format, or null for a legacy day (or an id this build does
  /// not know). The web's `slotFormat`.
  PostFormatInfo? get formatSpec => formatInfo(formatId);

  /// A post day planned in the playbook week. Only these get the format, the
  /// image step and the review; every other post day keeps the old UI. The
  /// web's `isNewShapeSlot`.
  bool get isNewShape => isPublishable && formatSpec != null;

  /// The role the day asked for — the stored one, which stays the day's even
  /// when its format fell back. The web's `slotRole`.
  PostRole? get role => PostRole.parse(rawRole) ?? formatSpec?.role;

  /// How this day's image is made, or null on a legacy day. The web's
  /// `slotImageKind`.
  ImageKind? get imageKind => isNewShape
      ? (ImageKind.parse(rawImageKind) ?? formatSpec!.imageKind)
      : null;

  SlotReview? get review => SlotReview.tryParse(rawReview);

  SlotNews? get news => SlotNews.tryParse(rawNews);

  /// The user has given this day a photo (the server holds it privately).
  bool get hasReferencePhoto {
    final Object? path = rawReferencePhoto?['path'];
    return path is String && path.isNotEmpty;
  }

  /// Nothing written yet: a news pick or a search can still change the post.
  bool get isOpen => status == SlotStatus.planned && !hasPost;

  /// A day planned from the idea pool: the user's own story in SLAY, or a
  /// post for the reader ([isForReaders]). The web's `isSlayDay`.
  bool get isSlay => writtenAs == 'slay';

  /// Where a SLAY day's idea comes from — one of the web's `IdeaSource`
  /// values — or null when the day has none (or one this build does not
  /// know). The web's `readSlotIdea(slot.idea)?.source`.
  String? get ideaSource {
    final Map<String, dynamic>? idea = rawIdea;
    final Object? key = idea?['key'];
    if (idea == null || key is! String) return null;
    // An audience bank topic is known by its key: the server sends its day
    // under a source older builds know (`slotsForShippedApps`).
    if (key.startsWith('bank:')) return 'audience_bank';
    final Object? source = idea['source'];
    return source is String && ideaSources.contains(source) ? source : null;
  }

  /// The idea's own words ("From: …"), or null.
  String? get ideaLabel {
    if (ideaSource == null) return null;
    final Object? label = rawIdea?['label'];
    return label is String && label.trim().isNotEmpty ? label.trim() : null;
  }

  /// A pool day written for the reader: a bank topic, or one from the user's
  /// field and experience. The web's `isReaderDay`.
  bool get isForReaders =>
      isSlay && ideaSource != 'story_this_week' && ideaSource != 'story_bank';

  /// The web's `IDEA_SOURCES`.
  static const List<String> ideaSources = <String>[
    'audience_bank',
    'story_this_week',
    'story_bank',
    'experience',
    'best_post',
    'structure',
  ];

  /// Whether the day carries an image at all — a playbook day always does; a
  /// legacy day only when it was planned as `text_image`.
  bool get wantsImage => isNewShape || format == 'text_image';
}

/// A whole week's plan.
@freezed
abstract class WeekPlan with _$WeekPlan {
  const WeekPlan._();

  const factory WeekPlan({
    required String id,
    required int weekNumber,
    required int season,
    String? phase,
    String? topic,
    @Default(<PlanSlot>[]) List<PlanSlot> posts,
    String? generatedAt,
  }) = _WeekPlan;

  factory WeekPlan.fromJson(Map<String, dynamic> json) =>
      _$WeekPlanFromJson(json);

  int get publishedCount =>
      posts.where((PlanSlot s) => s.status == SlotStatus.published).length;

  /// Days the chain publishes — the denominator of "N/M published". The
  /// newsletter and a legacy script are never published by us, so they do not
  /// count against it.
  int get liveSlotCount => posts.where((PlanSlot s) => s.isPublishable).length;

  /// Slots waiting on the user.
  List<PlanSlot> get awaitingApproval =>
      posts.where((PlanSlot s) => s.needsApproval).toList(growable: false);
}

/// The planner endpoint's whole response.
///
/// [plan] is null for a week that has not been generated yet; the
/// [upcomingTopic] / [upcomingTitle] fields then carry the season roadmap's
/// preview for that week so the UI can show a locked card instead of nothing.
@freezed
abstract class PlannerState with _$PlannerState {
  const PlannerState._();

  const factory PlannerState({
    WeekPlan? plan,
    @Default(1) int currentWeekNumber,
    @Default(1) int currentSeason,
    String? upcomingTopic,
    String? upcomingPhase,
    String? upcomingTitle,

    /// The image step's defaults (additive, 21 Dec 2026): who gets an AI
    /// poster and in which style. Go through [imageDefaults].
    @JsonKey(name: 'imageDefaults', fromJson: _mapOrNull, toJson: _passThrough)
    Map<String, dynamic>? rawImageDefaults,
  }) = _PlannerState;

  factory PlannerState.fromJson(Map<String, dynamic> json) =>
      _$PlannerStateFromJson(json);

  /// This week exists and has content.
  bool get isGenerated => plan != null;

  /// The image step's defaults; a personal account in the default style
  /// when the server (an older one) sent none.
  PlannerImageDefaults get imageDefaults =>
      PlannerImageDefaults.fromJson(rawImageDefaults);
}

/// The planner image step's defaults (the web's `PlannerImageDefaults`):
/// AI posters are for company pages only; with the admin switch
/// `company_auto_ai_poster` off a company page is offered its poster but
/// defaults to the designed card.
class PlannerImageDefaults {
  const PlannerImageDefaults({
    this.companyPage = false,
    this.defaultPosterStyle = 'professional',
    this.aiPosterByDefault = false,
  });

  factory PlannerImageDefaults.fromJson(Map<String, dynamic>? json) =>
      PlannerImageDefaults(
        companyPage: json?['companyPage'] == true,
        defaultPosterStyle: switch (json?['defaultPosterStyle']) {
          final String s when s.isNotEmpty => s,
          _ => 'professional',
        },
        aiPosterByDefault: json?['aiPosterByDefault'] == true,
      );

  final bool companyPage;
  final String defaultPosterStyle;
  final bool aiPosterByDefault;
}
