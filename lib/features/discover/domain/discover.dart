/// Discover's wire shapes and seam — the bodies of the web's
/// `/api/mobile/v1/discover/**` (owner, 14–15 Dec 2026;
/// lib/services/discover.service.ts on the web).
///
/// Members are addressed by an opaque `key`, never a user id, and nothing
/// here carries XP, a level or a streak of another member. Plain classes
/// parsed by hand, as the public profile's are: a field the server leaves out
/// reads as its safe default, so a newer server never breaks this build.
library;

String? _str(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
int _int(Object? v) => v is num && v.isFinite ? v.toInt() : 0;
Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};
List<Map<String, dynamic>> _maps(Object? v) => <Map<String, dynamic>>[
  if (v is List)
    for (final Object? e in v)
      if (e is Map) Map<String, dynamic>.from(e),
];

/// One member as a card shows them.
class DiscoverPersonCard {
  const DiscoverPersonCard({
    required this.key,
    required this.name,
    this.image,
    this.headline,
    this.field,
  });

  factory DiscoverPersonCard.fromJson(Map<String, dynamic> j) =>
      DiscoverPersonCard(
        key: _str(j['key']) ?? '',
        name: _str(j['name']) ?? 'Member',
        image: _str(j['image']),
        headline: _str(j['headline']),
        field: _str(j['field']),
      );

  final String key;
  final String name;
  final String? image;
  final String? headline;
  final String? field;

  String get firstName => name.split(RegExp(r'\s+')).first;
}

/// A member on People or their own page.
class DiscoverPerson extends DiscoverPersonCard {
  const DiscoverPerson({
    required super.key,
    required super.name,
    super.image,
    super.headline,
    super.field,
    this.tags = const <String>[],
    this.following = false,
    this.postsThisWeek = 0,
  });

  factory DiscoverPerson.fromJson(Map<String, dynamic> j) {
    final DiscoverPersonCard c = DiscoverPersonCard.fromJson(j);
    return DiscoverPerson(
      key: c.key,
      name: c.name,
      image: c.image,
      headline: c.headline,
      field: c.field,
      tags: <String>[
        if (j['tags'] is List)
          for (final Object? t in j['tags'] as List)
            if (t is String && t.isNotEmpty) t,
      ],
      following: j['following'] == true,
      postsThisWeek: _int(j['postsThisWeek']),
    );
  }

  /// "Your field", "Follows you", "3 posts this week".
  final List<String> tags;
  final bool following;
  final int postsThisWeek;

  DiscoverPerson withFollowing(bool value) => DiscoverPerson(
    key: key,
    name: name,
    image: image,
    headline: headline,
    field: field,
    tags: tags,
    following: value,
    postsThisWeek: postsThisWeek,
  );
}

/// Why a post is in the feed.
enum DiscoverPostTag {
  following,
  field,
  active;

  static DiscoverPostTag of(Object? v) => switch (v) {
    'following' => following,
    'field' => field,
    _ => active,
  };

  /// The chip beside the author; the plain "active" has none.
  String? get label => switch (this) {
    following => 'Following',
    field => 'Your field',
    active => null,
  };
}

/// The viewer's own claim on a post.
class DiscoverMyComment {
  const DiscoverMyComment({
    required this.id,
    required this.outcome,
    this.points = 0,
  });

  factory DiscoverMyComment.fromJson(Map<String, dynamic> j) =>
      DiscoverMyComment(
        id: _str(j['id']) ?? '',
        outcome: _str(j['outcome']) ?? 'not_counted',
        points: _int(j['points']),
      );

  final String id;

  /// `counted` | `paused` | `not_counted`.
  final String outcome;
  final int points;

  bool get counted => outcome == 'counted';
}

class DiscoverPost {
  const DiscoverPost({
    required this.id,
    required this.text,
    required this.publishedAt,
    required this.linkedinUrl,
    required this.author,
    this.imageUrl,
    this.tag = DiscoverPostTag.active,
    this.memberComments = 0,
    this.myComment,
  });

  factory DiscoverPost.fromJson(Map<String, dynamic> j) => DiscoverPost(
    id: _str(j['id']) ?? '',
    text: j['text'] is String ? j['text'] as String : '',
    imageUrl: _str(j['imageUrl']),
    publishedAt:
        DateTime.tryParse(_str(j['publishedAt']) ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    linkedinUrl: _str(j['linkedinUrl']) ?? '',
    author: DiscoverPersonCard.fromJson(_map(j['author'])),
    tag: DiscoverPostTag.of(j['tag']),
    memberComments: _int(j['memberComments']),
    myComment: j['myComment'] is Map
        ? DiscoverMyComment.fromJson(_map(j['myComment']))
        : null,
  );

  final String id;
  final String text;

  /// Our own Storage image only (the server never sends another host).
  final String? imageUrl;
  final DateTime publishedAt;

  /// `https://www.linkedin.com/feed/update/<urn>/` — opened, never fetched.
  final String linkedinUrl;
  final DiscoverPersonCard author;
  final DiscoverPostTag tag;
  final int memberComments;
  final DiscoverMyComment? myComment;

  DiscoverPost withMyComment(DiscoverMyComment c) => DiscoverPost(
    id: id,
    text: text,
    imageUrl: imageUrl,
    publishedAt: publishedAt,
    linkedinUrl: linkedinUrl,
    author: author,
    tag: tag,
    memberComments: myComment == null ? memberComments + 1 : memberComments,
    myComment: c,
  );
}

/// Today's valuable comments, as Discover counts them.
class DiscoverToday {
  const DiscoverToday({
    this.counted = 0,
    this.levelSent = 0,
    this.perDay = 5,
    this.levelOpen = false,
    this.perComment = 0,
    this.discoverHalf,
  });

  factory DiscoverToday.fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> half = _map(j['discoverHalf']);
    return DiscoverToday(
      counted: _int(j['counted']),
      levelSent: _int(j['levelSent']),
      perDay: j['perDay'] is num ? _int(j['perDay']) : 5,
      levelOpen: j['levelOpen'] == true,
      perComment: _int(j['perComment']),
      discoverHalf: half.isEmpty
          ? null
          : (sent: _int(half['sent']), cap: _int(half['cap'])),
    );
  }

  final int counted;
  final int levelSent;
  final int perDay;
  final bool levelOpen;
  final int perComment;

  /// A ten-comment day's Discover half; null on a five-comment day.
  final ({int sent, int cap})? discoverHalf;

  /// What the Today card counts: Discover's half when there is one.
  int get sent => discoverHalf?.sent ?? levelSent;
  int get of => discoverHalf?.cap ?? perDay;
}

class DiscoverFeedPage {
  const DiscoverFeedPage({
    required this.posts,
    required this.today,
    this.nextBefore,
  });

  factory DiscoverFeedPage.fromJson(Map<String, dynamic> j) => DiscoverFeedPage(
    posts: <DiscoverPost>[
      for (final Map<String, dynamic> p in _maps(j['posts']))
        DiscoverPost.fromJson(p),
    ],
    nextBefore: _str(j['nextBefore']),
    today: DiscoverToday.fromJson(_map(j['today'])),
  );

  final List<DiscoverPost> posts;

  /// Pass as `before` for the next page; null at the end.
  final String? nextBefore;
  final DiscoverToday today;
}

class DiscoverHiddenMember {
  const DiscoverHiddenMember({required this.key, required this.name});
  final String key;
  final String name;
}

class DiscoverMembership {
  const DiscoverMembership({
    this.member = false,
    this.staleConsent = false,
    this.adultDeclared = false,
    this.hasLinkedin = false,
    this.linkedinUrl,
    this.notifyComments = true,
    this.followers = 0,
    this.following = 0,
    this.hidden = const <DiscoverHiddenMember>[],
    this.consentText = '',
    this.canComment = false,
  });

  factory DiscoverMembership.fromJson(Map<String, dynamic> j) =>
      DiscoverMembership(
        member: j['member'] == true,
        staleConsent: j['staleConsent'] == true,
        adultDeclared: j['adultDeclared'] == true,
        hasLinkedin: j['hasLinkedin'] == true,
        linkedinUrl: _str(j['linkedinUrl']),
        notifyComments: j['notifyComments'] != false,
        followers: _int(j['followers']),
        following: _int(j['following']),
        hidden: <DiscoverHiddenMember>[
          for (final Map<String, dynamic> h in _maps(j['hidden']))
            if (_str(h['key']) != null)
              DiscoverHiddenMember(
                key: h['key'] as String,
                name: _str(h['name']) ?? 'Member',
              ),
        ],
        consentText: j['consentText'] is String
            ? j['consentText'] as String
            : '',
        canComment: j['canComment'] == true,
      );

  /// Shown to other members (a row, a current consent and 18+).
  final bool member;

  /// A yes given under earlier words — off, asked again on the join card.
  final bool staleConsent;
  final bool adultDeclared;
  final bool hasLinkedin;
  final String? linkedinUrl;
  final bool notifyComments;
  final int followers;
  final int following;
  final List<DiscoverHiddenMember> hidden;

  /// The `discover` consent's words, shown verbatim beside the box.
  final String consentText;

  /// May read, draft and claim (18+ on record), shown or not.
  final bool canComment;

  /// Reads the feed without being shown: comments reach authors as "a
  /// learner".
  bool get viewerOnly => !member && canComment;
}

class DiscoverMemberPage {
  const DiscoverMemberPage({
    required this.person,
    this.followers = 0,
    this.linkedinUrl,
    this.posts = const <DiscoverPost>[],
    this.hidden = false,
  });

  factory DiscoverMemberPage.fromJson(Map<String, dynamic> j) =>
      DiscoverMemberPage(
        person: DiscoverPerson.fromJson(_map(j['person'])),
        followers: _int(j['followers']),
        linkedinUrl: _str(j['linkedinUrl']),
        posts: <DiscoverPost>[
          for (final Map<String, dynamic> p in _maps(j['posts']))
            DiscoverPost.fromJson(p),
        ],
        hidden: j['hidden'] == true,
      );

  final DiscoverPerson person;
  final int followers;

  /// `https://www.linkedin.com/in/<slug>` — for "Connect on LinkedIn".
  final String? linkedinUrl;
  final List<DiscoverPost> posts;
  final bool hidden;
}

/// "I've posted it" → what it did.
class DiscoverClaimResult {
  const DiscoverClaimResult({
    required this.id,
    required this.outcome,
    required this.today,
    this.reason,
    this.reasonText,
    this.points = 0,
    this.n,
  });

  factory DiscoverClaimResult.fromJson(Map<String, dynamic> j) =>
      DiscoverClaimResult(
        id: _str(j['id']) ?? '',
        outcome: _str(j['outcome']) ?? 'not_counted',
        reason: _str(j['reason']),
        reasonText: _str(j['reasonText']),
        points: _int(j['points']),
        n: j['n'] is num ? _int(j['n']) : null,
        today: DiscoverToday.fromJson(_map(j['today'])),
      );

  final String id;
  final String outcome;
  final String? reason;

  /// The member's words for why it did not count.
  final String? reasonText;
  final int points;

  /// Which of today's comments it was, when counted.
  final int? n;
  final DiscoverToday today;

  bool get counted => outcome == 'counted';
}

/// A comment a member said they left on one of the viewer's posts.
class DiscoverCommentOnMine {
  const DiscoverCommentOnMine({
    required this.id,
    required this.postTitle,
    required this.createdAt,
    this.commenter,
    this.missingReported = false,
    this.linkedinUrl,
  });

  factory DiscoverCommentOnMine.fromJson(Map<String, dynamic> j) =>
      DiscoverCommentOnMine(
        id: _str(j['id']) ?? '',
        postTitle: _str(j['postTitle']) ?? 'your post',
        createdAt: DateTime.tryParse(_str(j['createdAt']) ?? '') ?? DateTime(0),
        commenter: j['commenter'] is Map
            ? DiscoverPersonCard.fromJson(_map(j['commenter']))
            : null,
        missingReported: j['missingReported'] == true,
        linkedinUrl: _str(j['linkedinUrl']),
      );

  final String id;
  final String postTitle;
  final DateTime createdAt;

  /// Null: a learner not shown in Discover ("A learner").
  final DiscoverPersonCard? commenter;
  final bool missingReported;
  final String? linkedinUrl;
}

/// One of the viewer's own comments from Discover.
class DiscoverMyActivity {
  const DiscoverMyActivity({
    required this.id,
    required this.postTitle,
    required this.createdAt,
    required this.outcome,
    this.author,
    this.reasonText,
    this.points = 0,
    this.linkedinUrl,
  });

  factory DiscoverMyActivity.fromJson(Map<String, dynamic> j) =>
      DiscoverMyActivity(
        id: _str(j['id']) ?? '',
        postTitle: _str(j['postTitle']) ?? 'a post',
        createdAt: DateTime.tryParse(_str(j['createdAt']) ?? '') ?? DateTime(0),
        outcome: _str(j['outcome']) ?? 'not_counted',
        author: j['author'] is Map
            ? DiscoverPersonCard.fromJson(_map(j['author']))
            : null,
        reasonText: _str(j['reasonText']),
        points: _int(j['points']),
        linkedinUrl: _str(j['linkedinUrl']),
      );

  final String id;
  final String postTitle;
  final DateTime createdAt;
  final String outcome;
  final DiscoverPersonCard? author;
  final String? reasonText;
  final int points;
  final String? linkedinUrl;
}

class DiscoverActivity {
  const DiscoverActivity({
    this.onMyPosts = const <DiscoverCommentOnMine>[],
    this.mine = const <DiscoverMyActivity>[],
    this.followers = 0,
    this.unread = 0,
    this.unreadNoticeIds = const <String>[],
  });

  factory DiscoverActivity.fromJson(Map<String, dynamic> j) => DiscoverActivity(
    onMyPosts: <DiscoverCommentOnMine>[
      for (final Map<String, dynamic> c in _maps(j['onMyPosts']))
        DiscoverCommentOnMine.fromJson(c),
    ],
    mine: <DiscoverMyActivity>[
      for (final Map<String, dynamic> c in _maps(j['mine']))
        DiscoverMyActivity.fromJson(c),
    ],
    followers: _int(j['followers']),
    unread: _int(j['unread']),
    unreadNoticeIds: <String>[
      if (j['unreadNoticeIds'] case final List<Object?> ids)
        for (final Object? id in ids)
          if (_str(id) case final String s) s,
    ],
  );

  final List<DiscoverCommentOnMine> onMyPosts;
  final List<DiscoverMyActivity> mine;
  final int followers;

  /// Unread notices that point at Activity (a new comment on your post, a
  /// new follower) — the tab's count. Additive on the server (21 Dec 2026);
  /// an older server sends none and the tab shows no count.
  final int unread;

  /// Those notices, so opening Activity can mark them read.
  final List<String> unreadNoticeIds;
}

/// Plexa's angle for a draft.
enum DiscoverAngle {
  experience('experience', 'My experience'),
  question('question', 'A question'),
  takeaway('takeaway', 'A takeaway'),
  counterpoint('counterpoint', 'A counterpoint');

  const DiscoverAngle(this.wire, this.label);
  final String wire;
  final String label;
}

// ── Failures ────────────────────────────────────────────────────────────────

/// A refusal, by the server's CODE (never its HTTP class).
sealed class DiscoverFailure implements Exception {
  const DiscoverFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// 403 ADULT_REQUIRED — no 18+ declaration on record.
final class DiscoverAdultRequired extends DiscoverFailure {
  const DiscoverAdultRequired([
    super.message = 'Confirm that you are 18 or older to use Discover.',
  ]);
}

/// 403 NOT_MEMBER — a members-only action (Settings).
final class DiscoverNotMember extends DiscoverFailure {
  const DiscoverNotMember([super.message = 'Join Discover first.']);
}

/// 404 NOT_FOUND — the member or post is not in Discover any more.
final class DiscoverNotFound extends DiscoverFailure {
  const DiscoverNotFound([super.message = 'This is not in Discover any more.']);
}

/// 400 SELF / VALIDATION_FAILED, 409 CONFLICT — the server's sentence.
final class DiscoverRefused extends DiscoverFailure {
  const DiscoverRefused(super.message);
}

/// No connection, a 5xx, anything else.
final class DiscoverUnavailable extends DiscoverFailure {
  const DiscoverUnavailable([
    super.message = 'That did not come through. Try again.',
  ]);
}

/// The seam: every `/discover/**` call and `/user/adult`.
abstract interface class DiscoverRepository {
  Future<DiscoverMembership> fetchMembership();

  /// Join: the `discover` consent (and the 18+ tick when [adult]).
  Future<DiscoverMembership> join({bool adult = false, String? linkedinUrl});
  Future<DiscoverMembership> leave();
  Future<DiscoverMembership> updateSettings({
    bool? notifyComments,
    String? linkedinUrl,
    bool clearLinkedinUrl = false,
  });

  /// The 18+ declaration alone — read and comment without being shown.
  Future<void> declareAdult();

  Future<DiscoverFeedPage> fetchFeed({String? before});
  Future<List<DiscoverPerson>> fetchPeople();
  Future<DiscoverMemberPage> fetchMember(String key);
  Future<bool> setFollowing(String key, {required bool follow});
  Future<bool> setHidden(String key, {required bool hide});
  Future<void> reportPost(String postId, String reason);

  /// Throws a [PlanRefusal] (core/plan) when the plan said no.
  Future<String> draftComment(
    String postId, {
    required DiscoverAngle angle,
    String? avoid,
  });
  Future<DiscoverClaimResult> claimComment(String postId);
  Future<void> reportMissing(String commentId);
  Future<DiscoverActivity> fetchActivity();
}
