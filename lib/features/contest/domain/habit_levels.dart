import 'package:freezed_annotation/freezed_annotation.dart';

import 'contest_path.dart';

part 'habit_levels.freezed.dart';
part 'habit_levels.g.dart';

// The habit levels (owner, 3 Dec 2026 — the web's lib/habit-levels.ts and
// lib/contest-path-types.ts): Sunday's stories, Tuesday's steal, Saturday's
// numbers import and the 0-XP first comment. Each paid one is SETTLED from a
// fact the server can see (two Substance items this week; a structure saved
// on its Tuesday; an import that matched a post) — never from a tap.

/// Where a paid habit level stands. Unknown reads as unavailable.
enum HabitStatus { unavailable, open, done }

/// Why it is not open. Unknown reads as null ("not open right now").
enum HabitReason {
  @JsonValue('not_running')
  notRunning,
  @JsonValue('not_joined')
  notJoined,
  @JsonValue('not_this_week')
  notThisWeek,
  @JsonValue('wrong_day')
  wrongDay,
}

/// `GET /contest/tasks/{stories,steal,import}` → `{view}`.
@freezed
abstract class HabitLevelView with _$HabitLevelView {
  const HabitLevelView._();

  const factory HabitLevelView({
    /// `stories`, `steal` or `numbers_import`.
    @Default('') String kind,
    @JsonKey(unknownEnumValue: HabitStatus.unavailable)
    @Default(HabitStatus.unavailable)
    HabitStatus status,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    HabitReason? reason,
    String? dayKey,
    @Default(0) int points,

    /// Null until settled; 0 when settled while scoring was paused.
    int? pointsApplied,
    @Default(NodeProgress()) NodeProgress progress,
  }) = _HabitLevelView;

  factory HabitLevelView.fromJson(Map<String, dynamic> json) =>
      _$HabitLevelViewFromJson(json);

  bool get isDone => status == HabitStatus.done;
  bool get isOpen => status == HabitStatus.open;
}

/// `POST /contest/tasks/{stories,steal,import}` → `{result}`.
@freezed
abstract class HabitSettleResult with _$HabitSettleResult {
  const factory HabitSettleResult({
    @Default(HabitLevelView()) HabitLevelView view,
    @Default(0) int pointsApplied,
  }) = _HabitSettleResult;

  factory HabitSettleResult.fromJson(Map<String, dynamic> json) =>
      _$HabitSettleResultFromJson(json);
}

/// Why there is nothing to post a first comment under yet.
enum FirstCommentReason {
  @JsonValue('not_running')
  notRunning,
  @JsonValue('not_joined')
  notJoined,
  @JsonValue('not_found')
  notFound,
  @JsonValue('not_live')
  notLive,
  @JsonValue('not_claimed')
  notClaimed,
}

/// `GET /contest/tasks/first-comment?postId=|?article=` → `{view}`.
@freezed
abstract class FirstCommentView with _$FirstCommentView {
  const FirstCommentView._();

  const factory FirstCommentView({
    @JsonKey(unknownEnumValue: HabitStatus.unavailable)
    @Default(HabitStatus.unavailable)
    HabitStatus status,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    FirstCommentReason? reason,

    /// `post` or `article`.
    @Default('post') String target,

    /// What POST takes back (`post:<id>` / `article:<occurrence>`).
    @Default('') String occurrence,
    String? postId,
    String? article,
    String? title,

    /// The comment Plexa drafted; null when there is none.
    String? comment,

    /// The post on LinkedIn, or the article's claimed link. Opened, never
    /// fetched.
    String? openUrl,
    String? opensAt,
  }) = _FirstCommentView;

  factory FirstCommentView.fromJson(Map<String, dynamic> json) =>
      _$FirstCommentViewFromJson(json);

  bool get isArticle => target == 'article';
}

/// `POST /contest/tasks/first-comment` → `{result}`.
@freezed
abstract class FirstCommentResult with _$FirstCommentResult {
  const factory FirstCommentResult({
    @Default(FirstCommentView()) FirstCommentView view,
    @Default(false) bool alreadyDone,
  }) = _FirstCommentResult;

  factory FirstCommentResult.fromJson(Map<String, dynamic> json) =>
      _$FirstCommentResultFromJson(json);
}

/// One part of a structure, in order.
@freezed
abstract class StructureStep with _$StructureStep {
  const factory StructureStep({
    @Default('') String kind,
    @Default('') String label,
    @Default('') String guide,
  }) = _StructureStep;

  factory StructureStep.fromJson(Map<String, dynamic> json) =>
      _$StructureStepFromJson(json);
}

/// The structure Plexa read off a post — NOT saved. Kept as the raw JSON
/// too, so "Save to my structures" sends back exactly what the server gave.
@freezed
abstract class StolenStructure with _$StolenStructure {
  const factory StolenStructure({
    @Default('') String name,
    @Default('') String hookType,
    @Default('') String hookLine,
    @Default('') String hookLabel,
    @Default(<StructureStep>[]) List<StructureStep> steps,
    @Default('') String lengthLine,
    @Default('') String whyItWorked,
  }) = _StolenStructure;

  factory StolenStructure.fromJson(Map<String, dynamic> json) =>
      _$StolenStructureFromJson(json);
}

/// A library structure with the same shape, as the steal names it.
@freezed
abstract class StructureMatch with _$StructureMatch {
  const factory StructureMatch({
    @Default('') String id,
    @Default('') String name,
    @Default('') String sourceLine,
    String? savedLine,
  }) = _StructureMatch;

  factory StructureMatch.fromJson(Map<String, dynamic> json) =>
      _$StructureMatchFromJson(json);
}

/// `POST /structures/steal` → `{draft, match, family}`.
class StealResult {
  const StealResult({required this.draft, required this.raw, this.match});

  factory StealResult.fromJson(Map<String, dynamic> json) {
    final Object? d = json['draft'];
    final Map<String, dynamic> raw = d is Map<String, dynamic>
        ? d
        : <String, dynamic>{};
    final Object? m = json['match'];
    return StealResult(
      draft: StolenStructure.fromJson(raw),
      raw: raw,
      match: m is Map<String, dynamic> ? StructureMatch.fromJson(m) : null,
    );
  }

  final StolenStructure draft;

  /// The draft as the server sent it, for the save.
  final Map<String, dynamic> raw;
  final StructureMatch? match;
}

/// The user's best post of the last seven days, by their logged reach.
@freezed
abstract class BestPost with _$BestPost {
  const factory BestPost({
    @Default('') String postId,
    String? title,
    @Default('') String excerpt,
    String? publishedAt,
    int? impressions,
    int? reactions,
    int? comments,
    int? reposts,
  }) = _BestPost;

  factory BestPost.fromJson(Map<String, dynamic> json) =>
      _$BestPostFromJson(json);
}

/// The last import, as `GET /reach/import` reads it.
@freezed
abstract class LastReachImport with _$LastReachImport {
  const factory LastReachImport({
    @Default('') String at,
    @Default('linkedin_export') String source,
    @Default(0) int matched,
    int? followers,
  }) = _LastReachImport;

  factory LastReachImport.fromJson(Map<String, dynamic> json) =>
      _$LastReachImportFromJson(json);
}

/// `GET /reach/import` → the import screen's read.
@freezed
abstract class ReachImportStatus with _$ReachImportStatus {
  const factory ReachImportStatus({
    LastReachImport? lastImport,
    BestPost? best,
  }) = _ReachImportStatus;

  factory ReachImportStatus.fromJson(Map<String, dynamic> json) =>
      _$ReachImportStatusFromJson(json);
}

/// `POST /reach/import` → what one file gave.
@freezed
abstract class ReachImportResult with _$ReachImportResult {
  const factory ReachImportResult({
    /// `linkedin_export` or `screenshot`.
    @Default('linkedin_export') String source,
    @Default(0) int matched,
    @Default(0) int unmatched,
    int? followers,
    BestPost? best,
  }) = _ReachImportResult;

  factory ReachImportResult.fromJson(Map<String, dynamic> json) =>
      _$ReachImportResultFromJson(json);
}

/// One appeal as the learner sees it (`meta.appeal`, never who decided).
@freezed
abstract class AppealRecord with _$AppealRecord {
  const factory AppealRecord({
    @Default('') String message,
    @Default('') String at,

    /// `open`, `upheld` or `reversed`.
    @Default('open') String status,
    @Default('') String respondBy,
    String? decidedAt,
    String? note,
    int? restored,
  }) = _AppealRecord;

  factory AppealRecord.fromJson(Map<String, dynamic> json) =>
      _$AppealRecordFromJson(json);
}

/// One removed claim — the web's `RevokedClaim`.
@freezed
abstract class RevokedClaim with _$RevokedClaim {
  const factory RevokedClaim({
    @Default('') String taskId,
    @Default('') String kind,
    @Default('') String kindLabel,
    @Default('') String occurrence,

    /// `revoked` while it stands; `reinstated` once reversed on appeal.
    @Default('revoked') String state,
    String? reason,
    @Default(0) int pointsDeducted,
    @Default('') String revokedAt,
    @Default('') String appealBy,
    @Default(false) bool canAppeal,
    AppealRecord? appeal,
  }) = _RevokedClaim;

  factory RevokedClaim.fromJson(Map<String, dynamic> json) =>
      _$RevokedClaimFromJson(json);
}

/// `GET /contest/appeals` → the learner's removed claims and the rules the
/// page states.
@freezed
abstract class MyRevokedClaims with _$MyRevokedClaims {
  const factory MyRevokedClaims({
    @Default(<RevokedClaim>[]) List<RevokedClaim> claims,
    @Default(15) int windowDays,
    @Default(15) int decisionDays,
    @Default(30) int authorityDays,
  }) = _MyRevokedClaims;

  factory MyRevokedClaims.fromJson(Map<String, dynamic> json) =>
      _$MyRevokedClaimsFromJson(json);
}
