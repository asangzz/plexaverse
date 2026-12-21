import 'package:freezed_annotation/freezed_annotation.dart';

part 'contest_path.freezed.dart';
part 'contest_path.g.dart';

/// What a level on the path is. Mirrors `PathNodeKind` in the web's
/// `lib/contest-path-types.ts`, plus [unknown].
///
/// ## [unknown] is a guard, not a kind
///
/// The web can add a level this build has never heard of. Mapped onto any
/// real kind it would open that kind's screen — a new level's node opening
/// the lesson — so it lands here instead, and [PathNode] draws it locked with
/// nothing to open. The switch over this enum stays exhaustive, so every
/// screen that routes on it has to say what [unknown] does.
enum PathNodeKind {
  lesson,
  @JsonValue('connect_leaders')
  connectLeaders,
  comment,
  @JsonValue('feed_comments')
  feedComments,
  @JsonValue('weekly_invites')
  weeklyInvites,
  @JsonValue('plan_week')
  planWeek,
  article,
  video,

  /// "Follow last round's top learners" (owner, 24 Nov 2026): one node at
  /// the END of today, OUTSIDE the one-at-a-time order — it never waits on a
  /// level, never holds one back and is never skipped. On the path only
  /// because this build asks for it (`?followLevel=1`): a build that predates
  /// it would draw it as a dead locked node.
  @JsonValue('follow_winners')
  followWinners,

  /// TODAY's "Day complete" chest (owner, 1 Dec 2026): after the day's last
  /// level, before the follow level. Not a level — never numbered, never
  /// START, outside the order like the follow level, and never counted as
  /// one of the day's levels. Locked until every level the day asks for is
  /// done, `today` ready to collect (a tap: `POST /contest/day-reward`),
  /// `done` collected, `unavailable` while scoring is paused. A past day
  /// carries one only once collected. Sent because this build asks with
  /// `?dayReward=1`.
  @JsonValue('day_reward')
  dayReward,

  // The habit levels (owner, 3 Dec 2026 — the web's lib/habit-levels.ts),
  // from the week of Sun 6 Dec 2026, sent because this build asks with
  // `?laraLevels=1`. Ordinary gated levels, each skippable when current.

  /// Sunday: "Add this week's stories" — two Substance Bank items this week.
  stories,

  /// Tuesday: "Steal a post's structure" — one saved to the library that day.
  steal,

  /// Saturday, after the invites: "Import your LinkedIn numbers".
  @JsonValue('numbers_import')
  numbersImport,

  /// "Add your first comment" under each post day's post and the article
  /// (0 XP, self-reported). `unavailable` until the post is out.
  @JsonValue('first_comment')
  firstComment,

  /// The learner's first four days: one profile step a day (0 XP).
  profile,
  unknown;

  /// The server's spelling — what a level's id and the web's routes use.
  String get wire => switch (this) {
    PathNodeKind.connectLeaders => 'connect_leaders',
    PathNodeKind.feedComments => 'feed_comments',
    PathNodeKind.weeklyInvites => 'weekly_invites',
    PathNodeKind.planWeek => 'plan_week',
    PathNodeKind.followWinners => 'follow_winners',
    PathNodeKind.dayReward => 'day_reward',
    PathNodeKind.numbersImport => 'numbers_import',
    PathNodeKind.firstComment => 'first_comment',
    _ => name,
  };

  static PathNodeKind parse(String? raw) {
    for (final PathNodeKind k in PathNodeKind.values) {
      if (k != PathNodeKind.unknown && k.wire == raw) return k;
    }
    return PathNodeKind.unknown;
  }

  /// A post-link claim: the planner's article, claimed as a level of the day
  /// it goes out — or a video claim sent before the video levels were
  /// retired (25 Nov 2026), still shown until it is decided.
  bool get isClaim =>
      this == PathNodeKind.article || this == PathNodeKind.video;

  /// Outside today's one-at-a-time order (the web's `OUTSIDE_GATE_KINDS`):
  /// never locked behind a level, never holding one back, never START.
  bool get isOutsideGate =>
      this == PathNodeKind.followWinners || this == PathNodeKind.dayReward;

  /// One of the habit levels (3 Dec 2026).
  bool get isHabit =>
      this == PathNodeKind.stories ||
      this == PathNodeKind.steal ||
      this == PathNodeKind.numbersImport ||
      this == PathNodeKind.firstComment ||
      this == PathNodeKind.profile;
}

/// Which step of a planner post day a Sunday set-up level is. The same
/// [unknown] guard as [PathNodeKind]: a step this build cannot name opens
/// nothing of its own.
enum SetupStep {
  post,
  image,
  unknown;

  String get wire => name;
}

/// Where a level stands. Mirrors `PathNodeState`.
///
/// Every state the server can send is here, and an unknown one reads as
/// [locked]: drawn dark, opening nothing, and passed over by the START
/// bubble. That is the one reading under which a state this build cannot
/// interpret does nothing it was not told to do.
enum PathNodeState {
  /// A day not reached — or, today, a level waiting on the one before it
  /// (`detail` says which: "Unlocks after …").
  locked,

  /// Open now and not done: where START sits.
  today,

  /// Finished and paid.
  done,

  /// A past day's level left undone. It does not come back — and a late
  /// joiner's days before they joined read as missed too, which is the
  /// server's choice and is not a failure of theirs. On a Sunday level
  /// (`openAllWeek`) it means its post day has gone undone: "Day passed",
  /// drawn disabled with its reason.
  missed,

  /// Proof sent, waiting for an admin.
  pending,

  /// Proof approved and paid.
  approved,

  /// Sent back; `detail` says why. It can be sent again, and it counts as
  /// the current level.
  rejected,

  /// Paid, then audited and found a false claim: the XP taken back with a
  /// penalty. Final — it never opens again.
  revoked,

  /// Today, with nothing to do (no post in the learner's topics, a comment
  /// that could not be written). Passed over by the gate.
  unavailable,

  /// Today's level the learner passed over with Skip (owner, 17 Nov 2026).
  /// It stays open — `href` kept — until the contest day ends, lets the next
  /// level open (the gate passes it), and pays as usual if done after all.
  /// Tomorrow it reads [missed]. A state read off the level's own rows (done,
  /// pending, …) always beats it.
  skipped;

  String get wire => name;

  static PathNodeState parse(String? raw) {
    for (final PathNodeState s in PathNodeState.values) {
      if (s.name == raw) return s;
    }
    return PathNodeState.locked;
  }
}

/// Which planner piece a claim is: the Thursday article or a video. The same
/// [unknown] guard as [PathNodeKind] — an unknown piece is never claimed as
/// an article by default.
enum ClaimKind {
  article,
  video,
  unknown;

  String get wire => name;

  static ClaimKind parse(String? raw) => switch (raw) {
    'article' => ClaimKind.article,
    'video' => ClaimKind.video,
    _ => ClaimKind.unknown,
  };
}

/// Where a claim stands on the week card. Mirrors `PostClaim['status']`.
enum ClaimStatus {
  /// Not in the planner yet, or before the day it goes out.
  @JsonValue('not_ready')
  notReady,

  /// Its day has come and nothing is sent: "Share link".
  open,
  pending,
  approved,
  rejected,
}

/// Which part of the day's lesson a lesson node is.
///
/// `index` is 1-based; [start] and [end] are the half-open question range as
/// the SERVER cut it, so the START ring measures the same part the node's
/// detail counts. Absent from a server that predates parts.
@freezed
abstract class NodePart with _$NodePart {
  const factory NodePart({
    @Default(1) int index,
    @Default(1) int total,
    int? start,
    int? end,
  }) = _NodePart;

  factory NodePart.fromJson(Map<String, dynamic> json) =>
      _$NodePartFromJson(json);
}

/// The follow level's count: how many of the top learners in it are followed
/// (both steps), of how many. The web's `PathNode['follow']`.
@freezed
abstract class FollowProgress with _$FollowProgress {
  const factory FollowProgress({@Default(0) int done, @Default(0) int total}) =
      _FollowProgress;

  factory FollowProgress.fromJson(Map<String, dynamic> json) =>
      _$FollowProgressFromJson(json);
}

/// A count of how far something is: the day chest's levels done of those it
/// asks for (`dayReward`), or Sunday's stories added of those asked for
/// (`habit`).
@freezed
abstract class NodeProgress with _$NodeProgress {
  const factory NodeProgress({@Default(0) int done, @Default(0) int required}) =
      _NodeProgress;

  factory NodeProgress.fromJson(Map<String, dynamic> json) =>
      _$NodeProgressFromJson(json);
}

/// What a first comment goes under — the web's `PathNode['firstComment']`.
@freezed
abstract class NodeFirstComment with _$NodeFirstComment {
  const NodeFirstComment._();

  const factory NodeFirstComment({
    /// `post` or `article`.
    @Default('post') String target,

    /// Sent back unchanged to `POST /contest/tasks/first-comment`.
    @Default('') String occurrence,
    String? postId,

    /// The article claim's occurrence, for an article's first comment.
    String? article,

    /// "Open post": the post on LinkedIn (from the URN LinkedIn gave), or the
    /// article's claimed link. Null until it is live. Never fetched here.
    String? openUrl,

    /// When the post goes out, for one not out yet (ISO).
    String? opensAt,
  }) = _NodeFirstComment;

  factory NodeFirstComment.fromJson(Map<String, dynamic> json) =>
      _$NodeFirstCommentFromJson(json);

  bool get isArticle => target == 'article';
}

/// A first-week profile step — the web's `PathNode['profile']`.
@freezed
abstract class NodeProfile with _$NodeProfile {
  const factory NodeProfile({
    /// `headline`, `about`, `banner` or `guide`.
    @Default('') String step,

    /// Which of the four days (1-based).
    @Default(1) int day,
  }) = _NodeProfile;

  factory NodeProfile.fromJson(Map<String, dynamic> json) =>
      _$NodeProfileFromJson(json);
}

/// A Sunday set-up level's planner day and step — the web's
/// `PathNode['setup']`: "Write Monday's post" is `{dayIndex: 0, step: post}`.
/// Absent on "Plan this week" and on every other kind.
@freezed
abstract class NodeSetup with _$NodeSetup {
  const factory NodeSetup({
    /// The planner day: 0 = Monday … 6 = Sunday.
    @Default(0) int dayIndex,
    @JsonKey(unknownEnumValue: SetupStep.unknown)
    @Default(SetupStep.unknown)
    SetupStep step,

    /// What image the post gets (`photo`, `ai_poster`, …), image steps only.
    /// Kept as the server's word: nothing here dispatches on it.
    String? imageKind,

    /// For a photo, what photo to give. The node's `detail` says it in words.
    String? photoGuide,
  }) = _NodeSetup;

  factory NodeSetup.fromJson(Map<String, dynamic> json) =>
      _$NodeSetupFromJson(json);
}

/// The piece a claim node stands for, as the claim endpoint takes it.
@freezed
abstract class NodeClaim with _$NodeClaim {
  const factory NodeClaim({
    @JsonKey(unknownEnumValue: ClaimKind.unknown)
    @Default(ClaimKind.unknown)
    ClaimKind kind,

    /// Opaque. Sent back unchanged with the link — `"<week>:<journey>"` for
    /// the article and `"<week>:<journey>:<day>"` for a video today, but the
    /// shape is the server's to change.
    @Default('') String occurrence,
  }) = _NodeClaim;

  factory NodeClaim.fromJson(Map<String, dynamic> json) =>
      _$NodeClaimFromJson(json);
}

/// One level on the path. Mirrors `PathNode`.
///
/// ## [href] is a web path, and nothing here routes on it
///
/// The server fills it with the WEB's address for the level
/// (`/levels/lesson`, `/connections?from=levels`, …). The app dispatches on
/// [kind] and [claim] instead and reads [href] only as "this level opens":
/// routed blindly, a web path the app does not register is a "Page not
/// found", where an unknown kind simply opens nothing.
@freezed
abstract class PathNode with _$PathNode {
  const PathNode._();

  const factory PathNode({
    /// Opaque and stable within the path: `<day>:lesson:<k>`, `<day>:<kind>`,
    /// and `<day>:<kind>:<occurrence>` for a claim.
    @Default('') String id,
    @JsonKey(unknownEnumValue: PathNodeKind.unknown)
    @Default(PathNodeKind.unknown)
    PathNodeKind kind,

    /// Forced to [PathNodeState.locked] for an [PathNodeKind.unknown] kind,
    /// whatever the server said — see [PathNodeKind.unknown].
    @JsonKey(
      readValue: _stateUnlessUnknown,
      unknownEnumValue: PathNodeState.locked,
    )
    @Default(PathNodeState.locked)
    PathNodeState state,

    /// The server's copy: "Lesson · part 2 of 3", "Comment on a top voice".
    @Default('') String title,

    /// A promise while the level is open, a receipt once it is closed — what
    /// it pays, still could pay, or did pay. Never recomputed here.
    @Default(0) int points,

    /// Null when there is nothing to open. A WEB path — see the class doc.
    @JsonKey(readValue: _hrefUnlessUnknown) String? href,

    /// One line: "5 questions", "2 of 5 answered", "Unlocks after Lesson part
    /// 3 of 3", "Rejected: …", "Removed: … — −80 XP".
    String? detail,

    /// Today's work already part done (some of the day's feed comments
    /// sent): the button says Continue, and [points] is what is left.
    @Default(false) bool started,

    /// Lesson nodes only.
    NodePart? part,

    /// Claim nodes only.
    NodeClaim? claim,

    /// The follow level only: its top learners followed, of how many.
    FollowProgress? follow,

    /// The one level Skip may be pressed on: today's open level (the gate's
    /// first node still holding the chain, in state today or rejected). On at
    /// most one node, and absent everywhere else. Forced false for an
    /// [PathNodeKind.unknown] kind — a level this build cannot open is not
    /// one to pass over either.
    @JsonKey(readValue: _canSkipUnlessUnknown) @Default(false) bool canSkip,

    /// Sunday's planner set-up levels only (kind plan_week): which day and
    /// step. Absent on "Plan this week".
    NodeSetup? setup,

    /// One of the SUNDAY LEVELS (25 Nov 2026; sent because this build asks
    /// with `?setupLevels=1`): this planner week's set-up levels, drawn in
    /// the week's Sunday on every day of the week, in orange. Outside the
    /// one-at-a-time order — never locked behind another level, never
    /// holding one back, never [canSkip], and START only once nothing else
    /// today is open. State `missed` means its post day has gone: drawn
    /// disabled with its "Day passed" reason. False for an unknown kind.
    @JsonKey(readValue: _openAllWeekUnlessUnknown)
    @Default(false)
    bool openAllWeek,

    /// The day chest only: the levels it asks for done, of how many.
    NodeProgress? dayReward,

    /// The first comment only: what it goes under.
    NodeFirstComment? firstComment,

    /// A first-week profile step only.
    NodeProfile? profile,

    /// Sunday's stories only: items added this week, of how many asked for.
    NodeProgress? habit,
  }) = _PathNode;

  factory PathNode.fromJson(Map<String, dynamic> json) =>
      _$PathNodeFromJson(json);

  bool get isLesson => kind == PathNodeKind.lesson;

  /// The "Day complete" chest — drawn as a tile, never as a level.
  bool get isDayChest => kind == PathNodeKind.dayReward;

  /// A planner set-up step ("Write Monday's post"), opened in the Planner
  /// rather than on the plan page.
  bool get isSetupStep => kind == PathNodeKind.planWeek && setup != null;
}

bool _knownKind(Map<dynamic, dynamic> json) =>
    PathNodeKind.parse(json['kind'] as String?) != PathNodeKind.unknown;

Object? _stateUnlessUnknown(Map<dynamic, dynamic> json, String key) =>
    _knownKind(json) ? json[key] : PathNodeState.locked.wire;

Object? _hrefUnlessUnknown(Map<dynamic, dynamic> json, String key) =>
    _knownKind(json) ? json[key] : null;

Object? _canSkipUnlessUnknown(Map<dynamic, dynamic> json, String key) =>
    _knownKind(json) && json[key] == true;

Object? _openAllWeekUnlessUnknown(Map<dynamic, dynamic> json, String key) =>
    _knownKind(json) && json[key] == true;

/// One day of the shown week. Mirrors `PathDay`.
@freezed
abstract class PathDay with _$PathDay {
  const factory PathDay({
    @Default(0) int dayNumber,

    /// `YYYY-MM-DD` in the CONTEST's timezone. Read as a calendar date; a
    /// weekday computed from the device's clock can be a day off.
    @Default('') String dayKey,

    /// 0 = Sunday … 6 = Saturday, from the server.
    @Default(0) int weekday,
    @Default(false) bool isToday,
    @Default(<PathNode>[]) List<PathNode> nodes,
  }) = _PathDay;

  factory PathDay.fromJson(Map<String, dynamic> json) =>
      _$PathDayFromJson(json);
}

/// A planner piece the learner claims by its post link. Mirrors `PostClaim`.
@freezed
abstract class PostClaim with _$PostClaim {
  const PostClaim._();

  const factory PostClaim({
    @JsonKey(unknownEnumValue: ClaimKind.unknown)
    @Default(ClaimKind.unknown)
    ClaimKind kind,

    /// Sent back unchanged with the link.
    @Default('') String occurrence,
    @Default('') String title,

    /// The planner day it goes out, in the USER's timezone (the planner's),
    /// not the contest's — which is why a user outside India can see it a
    /// day early. Null when unknown.
    String? postingDayKey,

    /// The first day a link is accepted: the posting day itself.
    String? opensOnKey,

    /// An unknown status reads as not ready: nothing to share yet.
    @JsonKey(unknownEnumValue: ClaimStatus.notReady)
    @Default(ClaimStatus.notReady)
    ClaimStatus status,

    /// The link sent, normalised by the server. Null until one is.
    String? postUrl,

    /// What an approval pays.
    @Default(0) int points,
    String? rejectReason,
  }) = _PostClaim;

  factory PostClaim.fromJson(Map<String, dynamic> json) =>
      _$PostClaimFromJson(json);
}

/// The daily feed-comments task's numbers, as the path carries them.
@freezed
abstract class FeedCommentsRule with _$FeedCommentsRule {
  const factory FeedCommentsRule({
    /// How many links the day asks for.
    @Default(5) int perDay,

    /// What the five pay IN TOTAL.
    @Default(0) int points,

    /// What a false claim costs on top of taking back what it paid.
    @Default(0) int penalty,
  }) = _FeedCommentsRule;

  factory FeedCommentsRule.fromJson(Map<String, dynamic> json) =>
      _$FeedCommentsRuleFromJson(json);
}

/// The shown week's bonus for finishing every day's lesson in it — the week
/// trophy. Mirrors `WeekReward`; the server decides all of it.
@freezed
abstract class WeekReward with _$WeekReward {
  const factory WeekReward({
    /// What the week pays (the contest's rule).
    @Default(0) int points,

    /// Every lesson the week asks for is finished.
    @Default(false) bool earned,

    /// What the ledger paid; null when not earned, or earned while scoring
    /// was paused.
    int? paid,

    /// A day the week asked for went unfinished: it can no longer be earned.
    @Default(false) bool missedDay,

    /// The week's lesson days finished of required, as the server counts
    /// them (the levels page's trophy card: "4/7"). Null from a server
    /// before it was sent.
    WeekRewardDays? days,
  }) = _WeekReward;

  factory WeekReward.fromJson(Map<String, dynamic> json) =>
      _$WeekRewardFromJson(json);
}

/// The week trophy's count: days whose lesson is finished, of the days the
/// week asks for. Mirrors `WeekReward.days`.
@freezed
abstract class WeekRewardDays with _$WeekRewardDays {
  const factory WeekRewardDays({
    @Default(0) int done,
    @Default(0) int required,
  }) = _WeekRewardDays;

  factory WeekRewardDays.fromJson(Map<String, dynamic> json) =>
      _$WeekRewardDaysFromJson(json);
}

/// Why the path has no week to draw, or that it has one. Mirrors
/// `ContestPathStatus`.
///
/// An unknown status reads as [noContest]: anything but [running] draws no
/// path, and "nothing running" is the reading that promises nothing.
enum ContestPathStatus {
  @JsonValue('no_contest')
  noContest,
  @JsonValue('not_joined')
  notJoined,
  upcoming,
  ended,
  running,
}

/// `GET /contest/path` → `{path}`: this week's days and their levels.
/// Mirrors `ContestPath` in the web's `lib/contest-path-types.ts`.
///
/// Fully server-decided. Which day offers what, the one-level-at-a-time gate,
/// the streak, the week trophy, the claims: none of it is computed here, and
/// none of it may be. The client draws.
@freezed
abstract class ContestPath with _$ContestPath {
  const ContestPath._();

  const factory ContestPath({
    @JsonKey(unknownEnumValue: ContestPathStatus.noContest)
    @Default(ContestPathStatus.noContest)
    ContestPathStatus status,
    String? contestId,

    /// Today's contest day (1 = the start date). Shown as "Day D" — never
    /// beside [finalDay].
    int? dayNumber,

    /// The last day's number. **Never rendered**: no "Day D of N".
    int? finalDay,

    /// The contest week shown — 1 is the Sunday-to-Saturday week the contest
    /// starts in. Shown as "Week W".
    int? weekNumber,

    /// This calendar week, SUNDAY to Saturday in the contest's timezone,
    /// clipped to the contest. Empty unless [status] is running.
    @Default(<PathDay>[]) List<PathDay> days,

    /// This planner week's article (and a video claim already sent before
    /// the video levels were retired), plus last week's still unpaid ones.
    /// The week card lists claims from here, not from nodes.
    @Default(<PostClaim>[]) List<PostClaim> claims,
    FeedCommentsRule? feedComments,
    WeekReward? weekReward,

    /// The day the learner was entered in the round, in its timezone. A day
    /// before it was never theirs to play: no "you missed it" for it.
    String? joinDayKey,
  }) = _ContestPath;

  factory ContestPath.fromJson(Map<String, dynamic> json) =>
      _$ContestPathFromJson(json);

  /// A week to draw. The overview can say running a moment before the path
  /// does (around midnight); the page says "not ready yet" rather than
  /// drawing an empty path.
  bool get hasWeek => status == ContestPathStatus.running && days.isNotEmpty;

  /// Today, when it is in the shown week.
  PathDay? get today {
    for (final PathDay d in days) {
      if (d.isToday) return d;
    }
    return null;
  }

  /// Today's level of [kind] — the first, for a kind a day can hold twice.
  ///
  /// Only levels in today's one-at-a-time order: the open-all-week Sunday
  /// levels (`openAllWeek`, kind plan_week too) are left out, as the web's
  /// `todayNodes()` leaves them out of every lock and skip.
  PathNode? todayNode(PathNodeKind kind) {
    for (final PathNode n in today?.nodes ?? const <PathNode>[]) {
      if (n.kind == kind && !n.openAllWeek) return n;
    }
    return null;
  }

  /// Today's level of [kind] — for a claim, the one for [occurrence] (a day
  /// can hold two pieces); otherwise the first of the kind. What a level's
  /// own page reads its Skip off, so the open-all-week Sunday levels, which
  /// are never skipped, are left out.
  PathNode? todayNodeFor(PathNodeKind kind, {String? occurrence}) {
    for (final PathNode n in today?.nodes ?? const <PathNode>[]) {
      if (n.kind != kind || n.openAllWeek) continue;
      if (occurrence != null &&
          (n.claim?.occurrence ?? n.firstComment?.occurrence) != occurrence) {
        continue;
      }
      return n;
    }
    return null;
  }

  /// Today's "Day complete" chest, when the path carries one.
  PathNode? get dayChest {
    for (final PathNode n in today?.nodes ?? const <PathNode>[]) {
      if (n.kind == PathNodeKind.dayReward) return n;
    }
    return null;
  }

  /// The claim the path lists for a piece, matched the way the claim
  /// endpoint matches it.
  PostClaim? claimFor(ClaimKind kind, String occurrence) {
    for (final PostClaim c in claims) {
      if (c.kind == kind && c.occurrence == occurrence) return c;
    }
    return null;
  }
}
