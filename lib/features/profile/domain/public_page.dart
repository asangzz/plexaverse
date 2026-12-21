/// The whole public page, as a visitor (or its owner) reads it — the body of
/// `GET /api/mobile/v1/profile/<handle>/full` (the web's `getPublicProfile`,
/// the page at `www.plexaverse.com/<handle>`), and one newsletter article,
/// `GET /api/mobile/v1/profile/<handle>/articles/<id>`.
///
/// Plain classes parsed by hand, as the rest of the profile's wire shapes
/// are: a field the server leaves out reads as its safe default, never as a
/// guess. Only what the owner chose to publish is ever sent.
library;

String? _str(Object? v) => v is String && v.trim().isNotEmpty ? v : null;

int? _int(Object? v) => v is num && v.isFinite ? v.toInt() : null;

List<Map<String, dynamic>> _maps(Object? v) => <Map<String, dynamic>>[
  if (v is List)
    for (final Object? e in v)
      if (e is Map) e.cast<String, dynamic>(),
];

/// The owner's own logged figures for one post. Null fields were not logged.
class PostReach {
  const PostReach({this.reactions, this.comments});

  static PostReach? fromJson(Object? json) {
    if (json is! Map) return null;
    final PostReach r = PostReach(
      reactions: _int(json['reactions']),
      comments: _int(json['comments']),
    );
    return r.reactions == null && r.comments == null ? null : r;
  }

  final int? reactions;
  final int? comments;
}

/// "128 reactions · 14 comments" — the web's `reachLine`; null when none was
/// logged.
String? reachLine(PostReach? reach) {
  if (reach == null) return null;
  String n(int v, String one, String many) =>
      '${_grouped(v)} ${v == 1 ? one : many}';
  return <String>[
    if (reach.reactions case final int r) n(r, 'reaction', 'reactions'),
    if (reach.comments case final int c) n(c, 'comment', 'comments'),
  ].join(' · ').ifEmptyNull;
}

/// `en-IN` grouping, as the web's `toLocaleString('en-IN')`: 1,23,456.
String _grouped(int v) {
  final String s = v.abs().toString();
  if (s.length <= 3) return '${v < 0 ? '-' : ''}$s';
  final String last = s.substring(s.length - 3);
  String rest = s.substring(0, s.length - 3);
  final List<String> parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${v < 0 ? '-' : ''}${parts.join(',')},$last';
}

extension on String {
  String? get ifEmptyNull => isEmpty ? null : this;
}

/// One post LinkedIn confirmed on the person's own profile.
class PagePost {
  const PagePost({
    required this.id,
    required this.text,
    this.imageUrl,
    this.publishedAt,
    this.linkedinUrl,
    this.reach,
  });

  factory PagePost.fromJson(Map<String, dynamic> j) => PagePost(
    id: _str(j['id']) ?? '',
    text: (j['text'] as String?) ?? '',
    imageUrl: _str(j['imageUrl']),
    publishedAt: DateTime.tryParse(_str(j['publishedAt']) ?? ''),
    linkedinUrl: _str(j['linkedinUrl']),
    reach: PostReach.fromJson(j['reach']),
  );

  final String id;
  final String text;
  final String? imageUrl;
  final DateTime? publishedAt;
  final String? linkedinUrl;
  final PostReach? reach;
}

/// One newsletter article the owner marked published.
class PageArticle {
  const PageArticle({
    required this.id,
    required this.title,
    this.subtitle,
    this.publishedAt,
  });

  factory PageArticle.fromJson(Map<String, dynamic> j) => PageArticle(
    id: _str(j['id']) ?? '',
    title: _str(j['title']) ?? '',
    subtitle: _str(j['subtitle']),
    publishedAt: DateTime.tryParse(_str(j['publishedAt']) ?? ''),
  );

  final String id;
  final String title;
  final String? subtitle;
  final DateTime? publishedAt;
}

/// One page of a list, and whether there is an older one.
class PageOf<T> {
  const PageOf({required this.items, this.page = 1, this.hasMore = false});

  static PageOf<T> fromJson<T>(
    Object? json,
    T Function(Map<String, dynamic>) item,
  ) {
    if (json is! Map) return PageOf<T>(items: <T>[]);
    return PageOf<T>(
      items: <T>[
        for (final Map<String, dynamic> m in _maps(json['items'])) item(m),
      ],
      page: _int(json['page']) ?? 1,
      hasMore: json['hasMore'] == true,
    );
  }

  final List<T> items;
  final int page;
  final bool hasMore;
}

class PageExperience {
  const PageExperience({
    required this.title,
    required this.company,
    this.duration,
  });

  final String title;
  final String company;
  final String? duration;
}

class PageEducation {
  const PageEducation({required this.school, this.degree, this.field});

  final String school;
  final String? degree;
  final String? field;
}

/// The free guide the owner chose to show. `url` is the public guide page.
class PageGuide {
  const PageGuide({required this.title, this.promise, this.contents, this.url});

  final String title;
  final String? promise;
  final String? contents;
  final String? url;
}

/// One item of the results strip ("6h → 40m", the line, "Data analyst · 2023").
class PageResult {
  const PageResult({required this.figure, required this.line, this.label = ''});

  factory PageResult.fromJson(Map<String, dynamic> j) => PageResult(
    figure: (j['figure'] as String?)?.trim() ?? '',
    line: (j['line'] as String?)?.trim() ?? '',
    label: (j['label'] as String?)?.trim() ?? '',
  );

  final String figure;
  final String line;
  final String label;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'figure': figure,
    'line': line,
    'label': label,
  };
}

/// What the owner added to the page beyond the profile (`public_profile_extras`).
class PageExtras {
  const PageExtras({
    this.results = const <PageResult>[],
    this.linkedinUrl,
    this.bestPosts = const <PagePost>[],
  });

  static PageExtras? fromJson(Object? json) {
    if (json is! Map) return null;
    return PageExtras(
      results: <PageResult>[
        for (final Map<String, dynamic> m in _maps(json['results']))
          PageResult.fromJson(m),
      ],
      linkedinUrl: _str(json['linkedinUrl']),
      bestPosts: <PagePost>[
        for (final Map<String, dynamic> m in _maps(json['bestPosts']))
          PagePost.fromJson(m),
      ],
    );
  }

  final List<PageResult> results;
  final String? linkedinUrl;
  final List<PagePost> bestPosts;
}

/// The whole page.
class PublicPage {
  const PublicPage({
    required this.handle,
    required this.name,
    this.image,
    this.headline,
    this.about,
    this.skills = const <String>[],
    this.experience = const <PageExperience>[],
    this.education = const <PageEducation>[],
    this.followers = 0,
    this.viewerFollows = false,
    this.isOwner = false,
    this.url,
    this.posts = const PageOf<PagePost>(items: <PagePost>[]),
    this.articles = const PageOf<PageArticle>(items: <PageArticle>[]),
    this.guide,
    this.extras,
  });

  factory PublicPage.fromJson(Map<String, dynamic> j) {
    final Object? guide = j['guide'];
    return PublicPage(
      handle: _str(j['handle']) ?? '',
      name: _str(j['name']) ?? '',
      image: _str(j['image']),
      headline: _str(j['headline']),
      about: _str(j['about']),
      skills: <String>[
        if (j['skills'] is List)
          for (final Object? s in j['skills'] as List)
            if (_str(s) case final String v) v,
      ],
      experience: <PageExperience>[
        for (final Map<String, dynamic> m in _maps(j['experience']))
          PageExperience(
            title: (m['title'] as String?) ?? '',
            company: (m['company'] as String?) ?? '',
            duration: _str(m['duration']),
          ),
      ],
      education: <PageEducation>[
        for (final Map<String, dynamic> m in _maps(j['education']))
          PageEducation(
            school: (m['school'] as String?) ?? '',
            degree: _str(m['degree']),
            field: _str(m['field']),
          ),
      ],
      followers: _int(j['followers']) ?? 0,
      viewerFollows: j['viewerFollows'] == true,
      isOwner: j['isOwner'] == true,
      url: _str(j['url']),
      posts: PageOf.fromJson<PagePost>(j['posts'], PagePost.fromJson),
      articles: PageOf.fromJson<PageArticle>(
        j['articles'],
        PageArticle.fromJson,
      ),
      guide: guide is Map && _str(guide['title']) != null
          ? PageGuide(
              title: _str(guide['title'])!,
              promise: _str(guide['promise']),
              contents: _str(guide['contents']),
              url: _str(guide['url']),
            )
          : null,
      extras: PageExtras.fromJson(j['extras']),
    );
  }

  final String handle;
  final String name;
  final String? image;
  final String? headline;
  final String? about;
  final List<String> skills;
  final List<PageExperience> experience;
  final List<PageEducation> education;
  final int followers;
  final bool viewerFollows;
  final bool isOwner;
  final String? url;
  final PageOf<PagePost> posts;
  final PageOf<PageArticle> articles;
  final PageGuide? guide;
  final PageExtras? extras;

  PublicPage copyWith({
    int? followers,
    bool? viewerFollows,
    PageOf<PagePost>? posts,
    PageOf<PageArticle>? articles,
  }) => PublicPage(
    handle: handle,
    name: name,
    image: image,
    headline: headline,
    about: about,
    skills: skills,
    experience: experience,
    education: education,
    followers: followers ?? this.followers,
    viewerFollows: viewerFollows ?? this.viewerFollows,
    isOwner: isOwner,
    url: url,
    posts: posts ?? this.posts,
    articles: articles ?? this.articles,
    guide: guide,
    extras: extras,
  );
}

/// The page's last line: what it shows, and that its owner chose it — the
/// web's `transparencyNote`, word for word.
String transparencyNote(
  String name, {
  bool guide = false,
  bool extras = false,
}) {
  final String trimmed = name.trim();
  final String first = trimmed.isEmpty
      ? 'This person'
      : trimmed.split(RegExp(r'\s+')).first;
  final String base =
      '$first chose to publish this page. It shows only their name, photo, '
      'headline, about, skills, experience, education, follower count, '
      'published articles and the posts LinkedIn confirmed on their own profile';
  final List<String> more = <String>[
    if (guide) 'their free guide',
    if (extras)
      'the results they added, the reactions and comments they logged for '
          'their posts and their LinkedIn link',
  ];
  return more.isEmpty
      ? '$base.'
      : '$base — and, because they chose it too, ${more.join(' and ')}.';
}

/// One newsletter article, with the card of the page it belongs to.
class PublicArticle {
  const PublicArticle({
    required this.handle,
    required this.name,
    this.image,
    this.headline,
    required this.id,
    required this.title,
    this.subtitle,
    required this.body,
    this.publishedAt,
    this.linkedinUrl,
  });

  factory PublicArticle.fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> p = j['profile'] is Map
        ? (j['profile'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final Map<String, dynamic> a = j['article'] is Map
        ? (j['article'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    return PublicArticle(
      handle: _str(p['handle']) ?? '',
      name: _str(p['name']) ?? '',
      image: _str(p['image']),
      headline: _str(p['headline']),
      id: _str(a['id']) ?? '',
      title: _str(a['title']) ?? '',
      subtitle: _str(a['subtitle']),
      body: (a['body'] as String?) ?? '',
      publishedAt: DateTime.tryParse(_str(a['publishedAt']) ?? ''),
      linkedinUrl: _str(a['linkedinUrl']),
    );
  }

  final String handle;
  final String name;
  final String? image;
  final String? headline;
  final String id;
  final String title;
  final String? subtitle;
  final String body;
  final DateTime? publishedAt;
  final String? linkedinUrl;
}

/// `GET/PUT /user/page-extras` — what the owner added to their page.
class PageExtrasSettings {
  const PageExtrasSettings({
    this.on = false,
    this.stale = false,
    this.results = const <PageResult>[],
    this.linkedinUrl,
    this.profilePublished = false,
  });

  factory PageExtrasSettings.fromJson(Map<String, dynamic> j) =>
      PageExtrasSettings(
        on: j['on'] == true,
        stale: j['stale'] == true,
        results: <PageResult>[
          for (final Map<String, dynamic> m in _maps(j['results']))
            PageResult.fromJson(m),
        ],
        linkedinUrl: _str(j['linkedinUrl']),
        profilePublished: j['profilePublished'] == true,
      );

  /// Shown on the page now (a current consent).
  final bool on;

  /// A yes given under words that have since changed: off, but the data is
  /// still held until withdrawn.
  final bool stale;
  final List<PageResult> results;
  final String? linkedinUrl;
  final bool profilePublished;
}

/// The web's limits on a result (`PAGE_RESULT_LIMITS`).
const int pageResultFigureMax = 16;
const int pageResultLineMax = 140;
const int pageResultLabelMax = 60;
const int pageResultItemsMax = 3;
