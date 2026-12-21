import '../../../core/plan/plan_refusal.dart';
import '../domain/discover.dart';

/// In-memory [DiscoverRepository] for the `mock` flavor and the tests. It
/// plays the server's rules: 18+ before reading, members-only settings, one
/// claim per post, one counted per author a day, the Discover half's cap,
/// hide unfollows, report hides. Obviously sample people and posts.
class FakeDiscoverRepository implements DiscoverRepository {
  FakeDiscoverRepository({
    this.latency = const Duration(milliseconds: 250),
    this.adultDeclared = true,
    this.member = false,
    this.halfCap = 5,
    this.empty = false,
    this.draftRefusal,
  });

  final Duration latency;
  bool adultDeclared;
  bool member;

  /// Today's Discover half: how many it takes (0 — a five-comment day).
  int halfCap;

  /// No member posts this week.
  final bool empty;

  /// When set, every draft is refused with it (the plan sheet's state).
  PlanRefusal? draftRefusal;

  bool notifyComments = true;
  String? linkedinUrl;
  int _draftN = 0;
  int halfSent = 0;
  final Set<String> _following = <String>{'m-anil'};
  final Set<String> _hidden = <String>{};
  final Map<String, DiscoverMyComment> _mine = <String, DiscoverMyComment>{};
  final Set<String> _authorsToday = <String>{};
  final Set<String> _missing = <String>{};

  /// Every write, in order — what a test reads to see what was sent.
  final List<String> writes = <String>[];

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  static final DateTime _now = DateTime.now().toUtc();

  static const List<DiscoverPerson> _people = <DiscoverPerson>[
    DiscoverPerson(
      key: 'm-anil',
      name: 'Sample Anil',
      headline: 'Product Analyst (sample member)',
      field: 'Analytics',
      tags: <String>['Your field', '3 posts this week'],
      postsThisWeek: 3,
    ),
    DiscoverPerson(
      key: 'm-neha',
      name: 'Sample Neha',
      headline: 'BI Developer (sample member)',
      field: 'Analytics',
      tags: <String>['Your field', 'Follows you'],
      postsThisWeek: 2,
    ),
    DiscoverPerson(
      key: 'm-kabir',
      name: 'Sample Kabir',
      headline: 'Analytics Engineer (sample member)',
      field: 'Data',
      tags: <String>['1 post this week'],
      postsThisWeek: 1,
    ),
  ];

  static const Map<String, String> _texts = <String, String>{
    'p1':
        'Sample post. We had 14 charts on our weekly dashboard. I asked the '
        'team which ones they open. The answer was three. So I removed the '
        'other eleven, and nobody asked where they went.',
    'p2':
        'Sample post. My first dashboard took six weeks to build. The manager '
        'it was for left in week five. Here is what I ask now, before I write '
        'a single query.',
    'p3':
        'Sample post. Most data teams do not need a new tool. They need one '
        'person who writes down what each number means, and keeps it up to '
        'date.',
  };

  static const Map<String, String> _authorOf = <String, String>{
    'p1': 'm-anil',
    'p2': 'm-neha',
    'p3': 'm-kabir',
  };

  DiscoverPerson _person(String key) {
    final DiscoverPerson p = _people.firstWhere(
      (DiscoverPerson p) => p.key == key,
    );
    return p.withFollowing(_following.contains(key));
  }

  DiscoverPost _post(String id, int hoursAgo) {
    final DiscoverPerson a = _person(_authorOf[id]!);
    return DiscoverPost(
      id: id,
      text: _texts[id]!,
      publishedAt: _now.subtract(Duration(hours: hoursAgo)),
      linkedinUrl: 'https://www.linkedin.com/feed/update/urn:li:share:$id/',
      author: a,
      tag: _following.contains(a.key)
          ? DiscoverPostTag.following
          : (a.field == 'Analytics'
                ? DiscoverPostTag.field
                : DiscoverPostTag.active),
      memberComments:
          switch (id) {
            'p1' => 2,
            'p3' => 4,
            _ => 0,
          } +
          (_mine.containsKey(id) ? 1 : 0),
      myComment: _mine[id],
    );
  }

  DiscoverToday get _today => DiscoverToday(
    counted: halfSent,
    levelSent: halfSent + 2,
    perDay: halfCap == 0 ? 5 : 10,
    levelOpen: true,
    perComment: 10,
    discoverHalf: halfCap == 0 ? null : (sent: halfSent, cap: halfCap),
  );

  void _needAdult() {
    if (!adultDeclared) throw const DiscoverAdultRequired();
  }

  DiscoverMembership get _membership => DiscoverMembership(
    member: member && adultDeclared,
    adultDeclared: adultDeclared,
    hasLinkedin: true,
    linkedinUrl: linkedinUrl,
    notifyComments: notifyComments,
    followers: 7,
    following: _following.length,
    hidden: <DiscoverHiddenMember>[
      for (final String k in _hidden)
        DiscoverHiddenMember(key: k, name: _person(k).name),
    ],
    consentText:
        'Show me in Discover to other Plexaverse members: my name, photo, '
        'headline, field, and the posts I publish to my own LinkedIn profile '
        'through Plexaverse. Plexa may read those posts to draft a comment '
        'for a member who asks. When I say I commented on a member’s post, '
        'that member is told my name.',
    canComment: adultDeclared,
  );

  @override
  Future<DiscoverMembership> fetchMembership() async {
    await _wait();
    return _membership;
  }

  @override
  Future<DiscoverMembership> join({
    bool adult = false,
    String? linkedinUrl,
  }) async {
    await _wait();
    writes.add('join${adult ? ':adult' : ''}');
    if (!adultDeclared && !adult) throw const DiscoverAdultRequired();
    if (linkedinUrl != null &&
        linkedinUrl.isNotEmpty &&
        !linkedinUrl.contains('linkedin.com/in/')) {
      throw const DiscoverRefused(
        'Use your LinkedIn profile link: linkedin.com/in/your-name.',
      );
    }
    adultDeclared = true;
    member = true;
    if (linkedinUrl != null && linkedinUrl.isNotEmpty) {
      this.linkedinUrl = linkedinUrl;
    }
    return _membership;
  }

  @override
  Future<DiscoverMembership> leave() async {
    await _wait();
    writes.add('leave');
    member = false;
    _following.clear();
    _hidden.clear();
    _mine.clear();
    return _membership;
  }

  @override
  Future<DiscoverMembership> updateSettings({
    bool? notifyComments,
    String? linkedinUrl,
    bool clearLinkedinUrl = false,
  }) async {
    await _wait();
    writes.add('settings');
    if (!member) throw const DiscoverNotMember();
    if (notifyComments != null) this.notifyComments = notifyComments;
    if (clearLinkedinUrl) this.linkedinUrl = null;
    if (linkedinUrl != null) {
      if (!linkedinUrl.contains('linkedin.com/in/')) {
        throw const DiscoverRefused(
          'Use your LinkedIn profile link: linkedin.com/in/your-name.',
        );
      }
      this.linkedinUrl = linkedinUrl;
    }
    return _membership;
  }

  @override
  Future<void> declareAdult() async {
    await _wait();
    writes.add('adult');
    adultDeclared = true;
  }

  @override
  Future<DiscoverFeedPage> fetchFeed({String? before}) async {
    await _wait();
    _needAdult();
    if (empty) {
      return DiscoverFeedPage(posts: const <DiscoverPost>[], today: _today);
    }
    final List<DiscoverPost> all = <DiscoverPost>[
      for (final (String id, int h) in <(String, int)>[
        ('p1', 2),
        ('p2', 20),
        ('p3', 30),
      ])
        if (!_hidden.contains(_authorOf[id])) _post(id, h),
    ];
    // Two to a page in the fake, so "Show older posts" has something to do.
    final int start = before == null ? 0 : 2;
    final List<DiscoverPost> page = all.skip(start).take(2).toList();
    return DiscoverFeedPage(
      posts: page,
      nextBefore: start == 0 && all.length > 2
          ? page.last.publishedAt.toIso8601String()
          : null,
      today: _today,
    );
  }

  @override
  Future<List<DiscoverPerson>> fetchPeople() async {
    await _wait();
    _needAdult();
    return <DiscoverPerson>[
      for (final DiscoverPerson p in _people)
        if (!_hidden.contains(p.key)) _person(p.key),
    ];
  }

  @override
  Future<DiscoverMemberPage> fetchMember(String key) async {
    await _wait();
    _needAdult();
    if (!_people.any((DiscoverPerson p) => p.key == key)) {
      throw const DiscoverNotFound('This member is not in Discover any more.');
    }
    return DiscoverMemberPage(
      person: _person(key),
      followers: 12,
      linkedinUrl: 'https://www.linkedin.com/in/sample-${key.substring(2)}',
      posts: <DiscoverPost>[
        for (final MapEntry<String, String> e in _authorOf.entries)
          if (e.value == key) _post(e.key, 5),
      ],
      hidden: _hidden.contains(key),
    );
  }

  @override
  Future<bool> setFollowing(String key, {required bool follow}) async {
    await _wait();
    writes.add('${follow ? 'follow' : 'unfollow'}:$key');
    follow ? _following.add(key) : _following.remove(key);
    return follow;
  }

  @override
  Future<bool> setHidden(String key, {required bool hide}) async {
    await _wait();
    writes.add('${hide ? 'hide' : 'unhide'}:$key');
    if (hide) {
      _hidden.add(key);
      _following.remove(key);
    } else {
      _hidden.remove(key);
    }
    return hide;
  }

  @override
  Future<void> reportPost(String postId, String reason) async {
    await _wait();
    writes.add('report:$postId:$reason');
    final String? a = _authorOf[postId];
    if (a != null) _hidden.add(a);
  }

  @override
  Future<String> draftComment(
    String postId, {
    required DiscoverAngle angle,
    String? avoid,
  }) async {
    await _wait();
    writes.add('draft:$postId:${angle.wire}');
    final PlanRefusal? no = draftRefusal;
    if (no != null) throw no;
    _draftN++;
    return switch (angle) {
      DiscoverAngle.question =>
        'Sample draft $_draftN. Which chart did people miss first, if any?',
      DiscoverAngle.takeaway =>
        'Sample draft $_draftN. Fewer charts made the three that matter easier to read.',
      DiscoverAngle.counterpoint =>
        'Sample draft $_draftN. Some charts are opened rarely but matter on the one day they are needed.',
      DiscoverAngle.experience =>
        'Sample draft $_draftN. We cut our weekly report to one page and the questions got better.',
    };
  }

  @override
  Future<DiscoverClaimResult> claimComment(String postId) async {
    await _wait();
    writes.add('claim:$postId');
    final DiscoverMyComment? had = _mine[postId];
    if (had != null) {
      return DiscoverClaimResult(
        id: had.id,
        outcome: had.outcome,
        points: had.points,
        today: _today,
      );
    }
    final String author = _authorOf[postId] ?? '';
    final String? why = _authorsToday.contains(author)
        ? 'same_author_today'
        : (halfCap > 0 && halfSent >= halfCap ? 'discover_half_full' : null);
    final bool counted = why == null;
    if (counted) {
      _authorsToday.add(author);
      halfSent++;
    }
    final DiscoverMyComment c = DiscoverMyComment(
      id: 'c-$postId',
      outcome: counted ? 'counted' : 'not_counted',
      points: counted ? 10 : 0,
    );
    _mine[postId] = c;
    return DiscoverClaimResult(
      id: c.id,
      outcome: c.outcome,
      reason: why,
      reasonText: switch (why) {
        'same_author_today' =>
          'You already have a comment on this member counted today — one per member a day.',
        'discover_half_full' =>
          'Today’s 5 from Discover are counted. This one is saved, not counted — the rest are your own comments.',
        _ => null,
      },
      points: c.points,
      n: counted ? halfSent : null,
      today: _today,
    );
  }

  @override
  Future<void> reportMissing(String commentId) async {
    await _wait();
    writes.add('missing:$commentId');
    _missing.add(commentId);
  }

  @override
  Future<DiscoverActivity> fetchActivity() async {
    await _wait();
    _needAdult();
    // The mock's notices do not mark read (its notifications repository is a
    // no-op), so its two unread notices last only the first read — enough to
    // show the tab's count once.
    final bool firstRead = _activityReads++ == 0;
    return DiscoverActivity(
      onMyPosts: <DiscoverCommentOnMine>[
        DiscoverCommentOnMine(
          id: 'a1',
          postTitle: 'Sample post: three questions before a dashboard',
          createdAt: _now.subtract(const Duration(hours: 3)),
          commenter: _people[1],
          missingReported: _missing.contains('a1'),
          linkedinUrl:
              'https://www.linkedin.com/feed/update/urn:li:share:mine1/',
        ),
        DiscoverCommentOnMine(
          id: 'a2',
          postTitle: 'Sample post: three questions before a dashboard',
          createdAt: _now.subtract(const Duration(hours: 26)),
          missingReported: _missing.contains('a2'),
          linkedinUrl:
              'https://www.linkedin.com/feed/update/urn:li:share:mine1/',
        ),
      ],
      mine: <DiscoverMyActivity>[
        for (final MapEntry<String, DiscoverMyComment> e in _mine.entries)
          DiscoverMyActivity(
            id: e.value.id,
            postTitle: _texts[e.key]!.split('. ').skip(1).first,
            createdAt: _now,
            outcome: e.value.outcome,
            author: _person(_authorOf[e.key]!),
            points: e.value.points,
          ),
      ],
      followers: 7,
      unread: firstRead ? 2 : 0,
      unreadNoticeIds: firstRead
          ? const <String>['n-discover-1', 'n-discover-2']
          : const <String>[],
    );
  }

  int _activityReads = 0;
}
