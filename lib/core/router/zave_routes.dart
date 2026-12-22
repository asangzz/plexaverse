/// The web-aligned route table.
///
/// **Every path here is byte-identical to the web app's route for the same
/// screen.** That is not cosmetic: it means a deep link, a push-notification
/// payload, a roadmap task's target, or a support instruction ("go to
/// /planner") resolves to the same place on both platforms, and it keeps the
/// two navigation trees provably in sync — a route that exists on one side and
/// not the other is visible as a missing constant rather than as a silent
/// behavioural drift.
///
/// Paths map to `app/(dashboard)/…` on the web. Three routes are mobile-only
/// and marked as such; there are no others.
class ZaveRoutes {
  const ZaveRoutes._();

  // ── Pre-auth ──────────────────────────────────────────────────────────────

  /// Cold-start splash. Mobile-only: the web resolves the session server-side
  /// and has nothing to wait on.
  static const String splash = '/';

  /// Auth entry point — sign-in and create-account share one screen.
  static const String login = '/login';

  /// Biometric / device-credential re-auth gate. Mobile-only.
  static const String unlock = '/unlock';

  /// Onboarding — Plexa's intro, then the chat. Held ahead of the dashboard
  /// until completed.
  static const String onboarding = '/onboarding';

  // ── Overview ──────────────────────────────────────────────────────────────

  /// The web's signed-in landing. The web checks onboarding there and sends
  /// the user on to [contest]; the journey roadmap it used to show is
  /// [roadmap] now. Kept because onboarding finishes here and old links name
  /// it.
  static const String dashboard = '/dashboard';

  /// The learner's levels: the daily path, XP, the top learners and the
  /// week's LinkedIn tasks. The web's signed-in home since 11 Nov 2026, at
  /// `/levels` there since 24 Nov 2026. The app's own address keeps the old
  /// word: a route is code, and no learner reads it.
  static const String contest = '/contest';

  /// The web's address of [contest] since 24 Nov 2026, and the prefix of
  /// every notification link it sends since (`/levels/lesson`,
  /// `/levels/appeals`, …). Only a redirect here — see [levelsAlias].
  static const String levels = '/levels';

  /// The 1000-day journey as a calendar, with the follower and connection
  /// check-ins — the web's "LinkedIn Personal Branding Roadmap", which hands
  /// out no daily missions any more.
  static const String roadmap = '/roadmap';

  /// Company-brand analytics. Nav visibility: company.
  static const String companyAnalytics = '/company-analytics';

  /// Company-brand comment inbox. Nav visibility: company.
  static const String companyAutoComment = '/company-auto-comment';

  // ── Creation ──────────────────────────────────────────────────────────────

  /// The content planner — the week grid built around Thursday's newsletter.
  static const String planner = '/planner';

  /// "Set up your week", one step at a time (the web's `DaySetup`): `week`
  /// is the planner week, `day` the slot index (Mon = 0), `step` `post` or
  /// `image`; `from=levels` makes the way back say "Back to Levels".
  static const String plannerSetup = '/planner/setup';

  static String plannerSetupFor({
    int? week,
    int? day,
    String? step,
    bool fromLevels = false,
  }) => Uri(
    path: plannerSetup,
    queryParameters: <String, String>{
      if (week != null) 'week': '$week',
      if (day != null) 'day': '$day',
      'step': ?step,
      if (fromLevels) 'from': 'levels',
    },
  ).toString();

  /// Compose, personal brand. Nav visibility: personal.
  static const String create = '/create';

  /// The chat Write for one planner day (the web's `writeHref`): `week` is
  /// the planner week number, `day` the slot index (Mon = 0).
  static String createForDay(int week, int day, {int? season}) =>
      '$create?week=$week&day=$day${season == null ? '' : '&season=$season'}';

  /// Compose, company brand. Nav visibility: company.
  static const String companyPost = '/company-post';

  /// Plexa Studio. Nav visibility: admin (hidden from end users in v1).
  static const String studio = '/studio';

  /// The Studio canvas. Nav visibility: admin.
  static const String studioFabric = '/studio/fabric';

  /// Nav visibility: admin.
  static const String reimagine = '/reimagine';

  /// Nav visibility: admin.
  static const String templateCreator = '/template-creator';

  /// Nav visibility: admin.
  static const String festive = '/festive';

  /// Business English voice practice — a live call with Plexa (the web's
  /// /business-english). Nav visibility: both; a menu row.
  static const String businessEnglish = '/business-english';

  // ── Growth & tools ────────────────────────────────────────────────────────

  /// Nav visibility: admin.
  static const String companyAdvocacy = '/company-advocacy';

  // ── Management ────────────────────────────────────────────────────────────

  /// The persona / teach-voice surface.
  static const String persona = '/persona';

  /// The post library.
  static const String posts = '/posts';

  /// A single post. Mirrors the web's `/posts/[id]`.
  static String post(String id) => '/posts/$id';

  /// The content calendar.
  static const String calendar = '/calendar';

  /// Connected LinkedIn accounts. Nav visibility: admin.
  static const String accounts = '/accounts';

  static const String settings = '/settings';

  /// Settings' screens, at the web's own addresses
  /// (components/settings/shell/nav.ts), so a notice or an email link opens
  /// the screen it names.
  static const String settingsProfile = '/settings/profile';
  static const String settingsPublicProfile = '/settings/public-profile';
  static const String settingsPosting = '/settings/posting';
  static const String settingsApp = '/settings/app';
  static const String settingsAccount = '/settings/account';
  static const String settingsPrivacy = '/settings/privacy';
  static const String settingsStudioToken = '/settings/studio-token';
  static const String settingsBilling = '/settings/billing';

  /// Plan & billing opened at one of its cards — the web's `#debit`,
  /// `#invoices`, `#gst` and `#allowances` — carried as `?section=` because
  /// a route has no fragment.
  static String settingsBillingAt(String section) =>
      '$settingsBilling?section=$section';

  /// Your data & consent opened at one of its parts — the web's `#consent`,
  /// `#export` and `#delete-account` — carried as `?section=`.
  static String settingsPrivacyAt(String section) =>
      '$settingsPrivacy?section=$section';

  /// Profile & voice, Posting or App opened at one of their sections — the
  /// web's `/settings/profile#voice`, `/settings/posting#auto-post`,
  /// `/settings/app#timezone` … — carried as `?section=`.
  static String settingsAt(String screen, String section) =>
      '$screen?section=$section';

  /// The signed-in Profile page — the dock's fifth section (the web's
  /// `/profile`, the LandingProfile board). Not the public page, which is
  /// `www.plexaverse.com/<handle>` on the web.
  static const String profile = '/profile';

  /// The LinkedIn profile steps' Plexa chats, opened from the Profile page
  /// (the web's `/profile/linkedin?step=`). Reads `step` from the query.
  static const String profileLinkedIn = '/profile/linkedin';

  /// The free guide builder (the web's `/profile/guide`).
  static const String profileGuide = '/profile/guide';

  /// Someone's public page in the app — the web's `www.plexaverse.com/<handle>`
  /// (`/u/<handle>`; the web's root segment is not free in the app's router).
  static String publicProfile(String handle) => '/u/$handle';

  /// One newsletter article on a public page — the web's
  /// `/<handle>/newsletter/<id>`.
  static String publicArticle(String handle, String id) =>
      '/u/$handle/newsletter/$id';

  /// The inbox page (LandingNotifications) the header's bell opens.
  static const String notifications = '/notifications';

  // ── Reached contextually, not from the nav ────────────────────────────────
  // These have no sidebar entry on the web either; they are opened from inside
  // another screen (a daily habit, a roadmap task, an upsell).

  // [plexa] below is Plexa's journey again, not the old "Open Plexa" day
  // chat, which left the app with the roadmap's daily missions (web, 12 Nov
  // 2026).

  /// Plexa's journey again, for an account that has already onboarded —
  /// Settings' "Meet Plexa". The web keeps `/plexa` only as a redirect to
  /// `/onboarding`; the app's onboarding gate sends a finished account away
  /// from `/onboarding`, so the same page is mounted here instead.
  static const String plexa = '/plexa';

  /// Opened from the "comment on posts" daily habit.
  static const String comments = '/comments';

  /// Opened from the "send connection requests" daily habit.
  static const String connections = '/connections';

  static const String topics = '/topics';
  static const String schedules = '/schedules';
  static const String companyBanner = '/company-banner';
  static const String headshots = '/headshots';
  static const String titleCreator = '/title-creator';
  static const String pricing = '/pricing';

  /// Day 1000 — the finish line, and the choice to start a new journey.
  static const String journeyComplete = '/journey-complete';

  /// The old name of [journeyComplete]. Only a redirect now: shipped
  /// notifications and deep links still name it.
  static const String seasonComplete = '/season-complete';

  // The contest's levels. Each is opened from its node on the [contest] path,
  // chosen by the node's KIND. A node's `href` is the web's path for it, which
  // the web can change without the app knowing: routed blindly, a new one is
  // a "Page not found", where an unknown kind simply opens nothing.

  /// Today's lesson.
  static const String contestLesson = '/contest/lesson';

  /// The daily quiz's old address. Only a redirect to [contestLesson]: sent
  /// emails and notifications still name it.
  static const String contestQuiz = '/contest/quiz';

  /// Discover (owner, 14–15 Dec 2026): members' posts with a comment
  /// drafted. The web's own paths, so a notification link opens in the app.
  static const String discover = '/discover';
  static const String discoverPeople = '/discover/people';
  static const String discoverActivity = '/discover/activity';
  static const String discoverSettings = '/discover/settings';

  /// `/discover/member/<key>` — one member, by their opaque key.
  static const String discoverMember = '/discover/member/:key';
  static String discoverMemberOf(String key) =>
      '/discover/member/${Uri.encodeComponent(key)}';

  /// Today's comment level — a comment completed from a word bank.
  static const String contestComment = '/contest/comment';

  /// "Post 5 valuable comments": the links to the user's own comments.
  static const String contestFeedComments = '/contest/feed-comments';

  /// Saturday's sent-invitations screenshot.
  static const String contestInvites = '/contest/invites';

  /// Sunday's level: this week, generated in the Planner.
  static const String contestPlan = '/contest/plan';

  /// Claims the article or a video by the link of its post. Reads `kind` and
  /// `occurrence` from the query.
  static const String contestClaim = '/contest/claim';

  /// "Follow last round's top learners" (24 Nov 2026): follow each of them
  /// on LinkedIn and on Plexaverse.
  static const String contestFollow = '/contest/follow';

  // The habit levels (3 Dec 2026) and the appeals, as the web's
  // `/levels/<section>` pages.

  /// Sunday's "Add this week's stories": Plexa's check-in.
  static const String contestStories = '/contest/stories';

  /// Tuesday's "Steal a post's structure".
  static const String contestSteal = '/contest/steal';

  /// Saturday's "Import your LinkedIn numbers".
  static const String contestImport = '/contest/import';

  /// "Add your first comment". Reads `postId` or `article` from the query.
  static const String contestFirstComment = '/contest/first-comment';

  /// The first-week profile steps. Reads `step` from the query.
  static const String contestProfile = '/contest/profile';

  /// The learner's removed claims and their one appeal each.
  static const String contestAppeals = '/contest/appeals';

  /// The "Watch how" guides, every one in a list (the web's `/levels/guides`,
  /// menu → How-to videos).
  static const String contestGuides = '/contest/guides';

  /// Where a web `/levels…` address opens in the app: the level's own screen
  /// for the ones the app has (query kept — `?part=2` on the lesson), the
  /// levels page for the rest (the rules and the appeals are web pages the
  /// levels page links to).
  static String levelsAlias(Uri uri) {
    final List<String> segments = uri.pathSegments;
    final String section = segments.length > 1 ? segments[1] : '';
    const Set<String> mirrored = <String>{
      'lesson',
      'quiz',
      'comment',
      'feed-comments',
      'invites',
      'plan',
      'claim',
      'follow',
      'stories',
      'steal',
      'import',
      'first-comment',
      'profile',
      'appeals',
      'guides',
    };
    if (segments.length != 2 || !mirrored.contains(section)) return contest;
    return Uri(
      path: '$contest/$section',
      queryParameters: uri.queryParameters.isEmpty ? null : uri.queryParameters,
    ).toString();
  }

  /// The placement test that sets the lesson level.
  static const String placement = '/placement';

  /// Roadmap mission pages.
  static const String roadmapAboutOdyssey = '/roadmap/about-odyssey';
  static const String roadmapHeadlineHook = '/roadmap/headline-hook';
  static const String roadmapBannerBlueprint = '/roadmap/banner-blueprint';

  /// The design-system reference. Public on both platforms.
  static const String styleguide = '/styleguide';

  /// Routes reachable while signed out. A signed-in user who navigates to one
  /// is sent to the signed-in home instead.
  static const Set<String> preAuth = <String>{login};

  /// Routes that bypass the auth guard entirely.
  static const Set<String> public = <String>{styleguide};
}
