import 'package:flutter/cupertino.dart' show CupertinoPage;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../network/interceptors/auth_signal.dart';
import '../security/secure_screen.dart';
import '../tenant/tenant_controller.dart';
import '../ui/pages/splash_page.dart';
import '../ui/pages/zave_styleguide_page.dart';
import '../ui/zave/zave_shell_host.dart';
import 'auth_gate.dart';
import 'redirect.dart';
import 'route_paths.dart';
import 'zave_routes.dart';

import '../../features/auth/application/app_lock_controller.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/pages/unlock_page.dart';
import '../../features/aitools/presentation/pages/festive_page.dart';
import '../../features/aitools/presentation/pages/headshots_page.dart';
import '../../features/aitools/presentation/pages/reimagine_page.dart';
import '../../features/business_english/presentation/pages/business_english_page.dart';
import '../../features/calendar/presentation/pages/calendar_page.dart';
import '../../features/guides/presentation/pages/guide_library_page.dart';
import '../../features/guides/presentation/widgets/page_tour_host.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/calendar/presentation/pages/schedules_page.dart';
import '../../features/company/presentation/pages/company_advocacy_page.dart';
import '../../features/company/presentation/pages/company_analytics_page.dart';
import '../../features/company/presentation/pages/company_banner_page.dart';
import '../../features/company/presentation/pages/company_inbox_page.dart';
import '../../features/compose/presentation/pages/compose_page.dart';
import '../../features/compose/presentation/pages/write_chat_page.dart';
import '../../features/contest/presentation/pages/contest_claim_page.dart';
import '../../features/contest/presentation/pages/contest_comment_page.dart';
import '../../features/contest/presentation/pages/contest_feed_comments_page.dart';
import '../../features/contest/presentation/pages/contest_appeals_page.dart';
import '../../features/contest/presentation/pages/contest_first_comment_page.dart';
import '../../features/contest/presentation/pages/contest_follow_page.dart';
import '../../features/contest/presentation/pages/contest_import_page.dart';
import '../../features/contest/presentation/pages/contest_profile_page.dart';
import '../../features/contest/presentation/pages/contest_steal_page.dart';
import '../../features/contest/presentation/pages/contest_stories_page.dart';
import '../../features/contest/presentation/pages/contest_invites_page.dart';
import '../../features/contest/presentation/pages/contest_lesson_page.dart';
import '../../features/contest/presentation/pages/contest_page.dart';
import '../../features/contest/presentation/pages/contest_plan_page.dart';
import '../../features/engagement/presentation/pages/comments_page.dart';
import '../../features/engagement/presentation/pages/connections_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/onboarding/application/onboarding_controller.dart';
import '../../features/missions/presentation/pages/about_odyssey_page.dart';
import '../../features/missions/presentation/pages/banner_blueprint_page.dart';
import '../../features/missions/presentation/pages/headline_hook_page.dart';
import '../../features/missions/presentation/pages/journey_complete_page.dart';
import '../../features/persona/presentation/pages/persona_page.dart';
import '../../features/placement/presentation/pages/placement_page.dart';
import '../../features/planner/application/planner_setup.dart'
    show SetupStepKind;
import '../../features/planner/presentation/pages/planner_page.dart';
import '../../features/planner/presentation/pages/planner_setup_page.dart';
import '../../features/plexa/presentation/pages/plexa_journey_page.dart';
import '../../features/posts/presentation/pages/post_detail_page.dart';
import '../../features/posts/presentation/pages/posts_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/free_guide_page.dart';
import '../../features/profile/presentation/pages/profile_step_chat_page.dart';
import '../../features/profile/presentation/pages/public_article_page.dart';
import '../../features/profile/presentation/pages/public_profile_view_page.dart';
import '../../features/settings/presentation/pages/accounts_page.dart';
import '../../features/pricing/presentation/pages/pricing_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/studio/presentation/pages/studio_page.dart';
import '../../features/studio/presentation/pages/template_creator_page.dart';
import '../../features/studio/presentation/pages/title_creator_page.dart';
import '../../features/topics/presentation/pages/topics_page.dart';
import '../../features/discover/presentation/pages/discover_member_page.dart';
import '../../features/discover/presentation/pages/discover_page.dart';
import '../../features/discover/presentation/pages/discover_settings_page.dart';
import '../../features/preferences/application/preferences_controller.dart';

part 'app_router.g.dart';

/// The app's route tree.
///
/// **Paths are the web app's paths, byte for byte** (see [ZaveRoutes]). A deep
/// link, a push payload or a support instruction resolves to the same screen on
/// both platforms, and a route that exists on one side and not the other shows
/// up as a missing constant rather than as silent drift.
///
/// Shape:
///
///   /            — cold-start splash while session + onboarding resolve
///   /onboarding  — the Plexa Setup chat (pre-dashboard gate)
///   /login       — auth entry point (sign-in / create-account in one screen)
///   /unlock      — biometric re-auth for a locked signed-in session
///   /styleguide  — the Zave reference (public)
///
///   ── the signed-in shell (its branches; the dock reaches them) ──
///   /contest     — the levels: the daily path, XP and the top learners
///                  (home; `/levels` on the web)
///   /planner     — the week
///   /roadmap     — the 1000-day journey
///   /profile     — your page, your plan and your data
///
///   ── pushed over the shell ──
///   /create · /company-post · /posts · /posts/:id · /calendar ·
///   /schedules · /persona ·
///   /settings · /accounts · /placement · the levels:
///   /contest/{lesson,comment,feed-comments,invites,plan,claim,follow}
///
///   ── old addresses, and the web's, kept as redirects ──
///   /dashboard → /contest · /learn → /contest ·
///   /contest/quiz → /contest/lesson · /season-complete → /journey-complete ·
///   /levels/… → /contest/… (the web's addresses since 24 Nov 2026)
///
/// The four shell branches match [tabRoutes], so the shell host and the router
/// cannot disagree about which branch is which.
///
/// `refreshListenable` re-runs the guard whenever the tenant, auth gate, app
/// lock or onboarding state changes, or the network layer forces a sign-out.

/// Root navigator — routes parented here cover the floating buttons.
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RoutePaths.splash,
    debugLogDiagnostics: false,
    refreshListenable: refresh,
    redirect: (context, state) => appRedirect(ref, state),
    routes: <RouteBase>[
      // Cold-start splash. No page-level navigation — the redirect owns it.
      GoRoute(path: ZaveRoutes.splash, builder: (_, _) => const SplashPage()),

      // Onboarding: Plexa's intro, then the chat with her in the top row — the
      // web's /onboarding. Held ahead of the dashboard until completed.
      GoRoute(
        path: ZaveRoutes.onboarding,
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: const PlexaJourneyPage(),
          transitionsBuilder: _fadeTransition,
        ),
      ),

      // Auth. Wrapped in SecureScreen so screenshots / screen recording are
      // blocked on the sign-in screen; the page itself stays plain + testable.
      GoRoute(
        path: ZaveRoutes.login,
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: const SecureScreen(child: AuthPage()),
          transitionsBuilder: _fadeTransition,
        ),
      ),

      // Biometric / device-credential unlock gate. Sensitive → SecureScreen.
      GoRoute(
        path: ZaveRoutes.unlock,
        builder: (_, _) => const SecureScreen(child: UnlockPage()),
      ),

      // ── The signed-in shell ───────────────────────────────────────────────
      // Branch order is canonical and MUST match `tabRoutes`; ZaveShellHost
      // indexes into that list to name the current route. Tab switches use
      // NoTransitionPage — the shell owns any tab-switch animation.
      //
      // EVERY BRANCH PRELOADS, and that is what stops the tab flash.
      //
      // `preload` defaults to false, which means a branch is not BUILT until
      // the first time it is navigated to. Each tab page opens with
      // `provider.when(loading: → skeleton)`, so building it on tap is the
      // moment its fetch starts: the user tapped Plan and got a bare grey
      // skeleton with no header for as long as the request took — measured at
      // 400-500ms against the mock's own latency, and worse against the real
      // backend, which is in Tokyo.
      //
      // Preloading builds all four at shell construction, so their fetches run
      // in parallel while the user is still on the contest, and the data is
      // there before the branch is ever opened. The IndexedStack then keeps
      // them alive, so this cost is paid once per launch rather than once per
      // visit.
      //
      // It is not free: four branches fetch at sign-in instead of on demand,
      // and a user who never leaves the contest did not need three of them.
      // That is the right trade here — these are the surfaces the product
      // expects someone to touch daily, and go_router's own note calls branch
      // preloading's primary purpose exactly this. The roadmap was already a
      // preloaded branch (it was the home); the contest is the one new fetch.
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) =>
            ZaveShellHost(navigationShell: navigationShell),
        branches: <StatefulShellBranch>[
          // The signed-in home since the web's 11 Nov 2026: the contest.
          StatefulShellBranch(
            preload: true,
            routes: <RouteBase>[
              GoRoute(
                path: ZaveRoutes.contest,
                pageBuilder: (context, state) => NoTransitionPage<void>(
                  key: state.pageKey,
                  child: const ContestPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: <RouteBase>[
              GoRoute(
                path: ZaveRoutes.planner,
                pageBuilder: (context, state) => NoTransitionPage<void>(
                  key: state.pageKey,
                  // `?day=<0..6>` (0 = Monday) opens that day of THIS week —
                  // the Sunday set-up levels link here.
                  child: PageTourHost(
                    tourKey: 'planner-v3',
                    child: PlannerPage(
                      focusDay: int.tryParse(
                        state.uri.queryParameters['day'] ?? '',
                      ),
                      // The planner week the link is for (a Sunday level's
                      // week, counted on the round's day); null = this week.
                      focusWeek: int.tryParse(
                        state.uri.queryParameters['week'] ?? '',
                      ),
                      // A fresh `at` per tap, so the same level tapped again
                      // opens its day again.
                      focusToken: state.uri.queryParameters['at'],
                    ),
                  ),
                ),
              ),
            ],
          ),
          // The 1000-day journey — what /dashboard showed until the contest
          // took the home slot.
          StatefulShellBranch(
            preload: true,
            routes: <RouteBase>[
              GoRoute(
                path: ZaveRoutes.roadmap,
                pageBuilder: (context, state) => NoTransitionPage<void>(
                  key: state.pageKey,
                  child: const PageTourHost(
                    tourKey: 'dashboard-v1',
                    child: HomePage(),
                  ),
                ),
              ),
            ],
          ),
          // The Profile page — the dock's fifth section (the web's /profile).
          StatefulShellBranch(
            preload: true,
            routes: <RouteBase>[
              GoRoute(
                path: ZaveRoutes.profile,
                pageBuilder: (context, state) => NoTransitionPage<void>(
                  key: state.pageKey,
                  // `?edit=pdf` (the web's) opens the LinkedIn PDF sheet once.
                  child: ProfilePage(
                    editPdf: state.uri.queryParameters['edit'] == 'pdf',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),

      // The web's signed-in landing, and where onboarding finishes. On the web
      // it checks onboarding and sends the user on to the contest; the
      // onboarding half is the guard's here, so this only forwards. Old links
      // and delivered notifications still name it.
      GoRoute(
        path: ZaveRoutes.dashboard,
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (_, _) => ZaveRoutes.contest,
      ),

      // The English lesson moved into the contest's daily path (web, 10 Nov
      // 2026), and the web's middleware forwards /learn to the contest. Stored
      // notifications and old links still name it. The path is a literal: the
      // route constant went with the screen, and no_learn_route_test allows
      // this redirect and nothing else.
      GoRoute(
        path: '/learn',
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (_, _) => ZaveRoutes.contest,
      ),

      // The web moved the levels page from /contest to /levels (24 Nov 2026),
      // and every notification it sends since names /levels/… — a delivered
      // lesson reminder hands `/levels/lesson` straight to `router.push`. Each
      // address is forwarded to the app's own screen ([ZaveRoutes.
      // levelsAlias]); the parent's redirect sees the full address, so it
      // answers for its child too.
      GoRoute(
        path: ZaveRoutes.levels,
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (_, state) => ZaveRoutes.levelsAlias(state.uri),
        routes: <RouteBase>[
          GoRoute(
            path: ':section',
            parentNavigatorKey: _rootNavigatorKey,
            redirect: (_, state) => ZaveRoutes.levelsAlias(state.uri),
          ),
        ],
      ),

      // ── Full-screen routes, parented to the root navigator so they cover
      // the floating buttons. Horizontal-slide entrance.
      // Compose. Two paths, one widget: it derives company mode from
      // preferences, mirroring the web's two nav items both labelled "Write".
      // `onOpenSettings` is what turns the composer's "no LinkedIn account
      // connected" state from a statement into a way out. ComposePage has
      // always accepted the callback; the router simply never passed it, so
      // the one screen that tells you to go and connect an account was also
      // the one screen with no route to the place you do it.
      // A personal account writes in the chat (`?week=&day=` opens a planner
      // day's plan); a company page keeps the composer, and so does a post
      // opened from Posts (`?postId=`) or the festive hand-off
      // (`?source=festive`), as on the web. First visit plays the Write tour.
      GoRoute(
        path: ZaveRoutes.create,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: PageTourHost(
            tourKey: 'create-v2',
            child: CreatePostEntry(
              query: state.uri.queryParameters,
              composer: Builder(
                builder: (BuildContext context) => ComposePage(
                  onOpenSettings: () => context.push(ZaveRoutes.settings),
                  postId: state.uri.queryParameters['postId'],
                  fromFestive: state.uri.queryParameters['source'] == 'festive',
                ),
              ),
            ),
          ),
        ),
      ),
      _fullScreen(
        ZaveRoutes.companyPost,
        Builder(
          builder: (BuildContext context) => ComposePage(
            onOpenSettings: () => context.push(ZaveRoutes.settings),
          ),
        ),
      ),
      // "Set up your week" — the levels' "Write <day>'s post" / "Add <day>'s
      // image" open it on their week, day and step.
      GoRoute(
        path: ZaveRoutes.plannerSetup,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: PlannerSetupPage(
            week: int.tryParse(state.uri.queryParameters['week'] ?? ''),
            day: int.tryParse(state.uri.queryParameters['day'] ?? ''),
            step: SetupStepKind.parse(state.uri.queryParameters['step']),
            fromLevels: state.uri.queryParameters['from'] == 'levels',
          ),
        ),
      ),
      _fullScreen(ZaveRoutes.schedules, const SchedulesPage()),
      // Menu pages since the dock (the web's phone menu): pushed over the
      // shell, as every page the dock does not carry — with the dock under
      // them (`_menuPage`; the web's AppDock `dockShownOn`, 16 Dec 2026).
      _menuPage(ZaveRoutes.posts, const PostsPage()),
      _menuPage(ZaveRoutes.calendar, const CalendarPage()),
      _fullScreen(ZaveRoutes.notifications, const NotificationsPage()),
      _menuPage(ZaveRoutes.persona, const PersonaPage()),
      _menuPage(ZaveRoutes.settings, const SettingsPage()),
      // Settings' screens at the web's addresses (nav.ts), so a notice's
      // /settings/billing#debit opens Plan & billing at the debit.
      GoRoute(
        path: ZaveRoutes.settingsProfile,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: MenuPageDock(
            child: SettingsProfilePage(
              section: state.uri.queryParameters['section'],
            ),
          ),
        ),
      ),
      _menuPage(
        ZaveRoutes.settingsPublicProfile,
        const SettingsPublicProfilePage(),
      ),
      GoRoute(
        path: ZaveRoutes.settingsPosting,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: MenuPageDock(
            child: SettingsPostingPage(
              section: state.uri.queryParameters['section'],
            ),
          ),
        ),
      ),
      GoRoute(
        path: ZaveRoutes.settingsApp,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: MenuPageDock(
            child: SettingsAppPage(
              section: state.uri.queryParameters['section'],
            ),
          ),
        ),
      ),
      _menuPage(ZaveRoutes.settingsAccount, const SettingsAccountPage()),
      GoRoute(
        path: ZaveRoutes.settingsPrivacy,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: MenuPageDock(
            child: SettingsPrivacyPage(
              section: state.uri.queryParameters['section'],
            ),
          ),
        ),
      ),
      _menuPage(
        ZaveRoutes.settingsStudioToken,
        const SettingsStudioTokenPage(),
      ),
      GoRoute(
        path: ZaveRoutes.settingsBilling,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: MenuPageDock(
            child: SettingsBillingPage(
              section: state.uri.queryParameters['section'],
            ),
          ),
        ),
      ),
      _fullScreen(
        ZaveRoutes.plexa,
        const PlexaJourneyPage(exitToDashboard: true),
      ),
      _fullScreen(ZaveRoutes.accounts, const AccountsPage()),
      // Discover (owner, 14–15 Dec 2026) — the web's own paths, so a
      // notification's /discover/* link opens here.
      _menuPage(ZaveRoutes.discover, const DiscoverPage()),
      _menuPage(
        ZaveRoutes.discoverPeople,
        const DiscoverPage(initialTab: DiscoverTab.people),
      ),
      _menuPage(
        ZaveRoutes.discoverActivity,
        const DiscoverPage(initialTab: DiscoverTab.activity),
      ),
      _menuPage(ZaveRoutes.discoverSettings, const DiscoverSettingsPage()),
      GoRoute(
        path: ZaveRoutes.discoverMember,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: MenuPageDock(
            child: DiscoverMemberScreen(
              memberKey: state.pathParameters['key'] ?? '',
            ),
          ),
        ),
      ),

      // ── Reached from the roadmap's step rows, not from the nav ──────────
      // /comments carries query params: the golden-hour deep link passes the
      // topic straight to the generator, so it cannot use the plain helper.
      // It is still a CupertinoPage: `_fullScreen` is a convenience, not the
      // thing that makes a pushed route escapable, and this route was left on
      // CustomTransitionPage when the others moved — with no edge-swipe.
      GoRoute(
        path: ZaveRoutes.comments,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: PageTourHost(
            tourKey: 'comments-v1',
            child: CommentsPage(
              goldenHour: state.uri.queryParameters['context'] == 'golden_hour',
              topic: state.uri.queryParameters['topic'],
            ),
          ),
        ),
      ),
      // /connections?from=contest is the contest's Connect level: the same
      // sprint, finished into the contest instead of the roadmap.
      GoRoute(
        path: ZaveRoutes.connections,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: PageTourHost(
            tourKey: 'connections-v1',
            child: ConnectionsPage(
              fromContest: state.uri.queryParameters['from'] == 'contest',
            ),
          ),
        ),
      ),
      _fullScreen(ZaveRoutes.topics, const TopicsPage()),
      _fullScreen(ZaveRoutes.pricing, const PricingPage()),
      _fullScreen(ZaveRoutes.journeyComplete, const JourneyCompletePage()),
      // The pre-journey name. Redirected rather than removed: notifications
      // already delivered, and older links, still open it.
      GoRoute(
        path: ZaveRoutes.seasonComplete,
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (_, _) => ZaveRoutes.journeyComplete,
      ),
      // ── The contest's levels, opened from the path by a node's KIND. Each
      // draws its own way back to the path.
      // `?part=k` (1–3) opens that lesson part — a skipped part's own link.
      GoRoute(
        path: ZaveRoutes.contestLesson,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: ContestLessonPage(
            part: contestLessonPartOf(state.uri.queryParameters['part']),
          ),
        ),
      ),
      // The daily quiz's old address. It grew into today's lesson; sent
      // emails and notifications still point here.
      GoRoute(
        path: ZaveRoutes.contestQuiz,
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (_, _) => ZaveRoutes.contestLesson,
      ),
      _fullScreen(ZaveRoutes.contestComment, const ContestCommentPage()),
      _fullScreen(
        ZaveRoutes.contestFeedComments,
        const ContestFeedCommentsPage(),
      ),
      _fullScreen(ZaveRoutes.contestInvites, const ContestInvitesPage()),
      _fullScreen(ZaveRoutes.contestPlan, const ContestPlanPage()),
      _fullScreen(ZaveRoutes.contestFollow, const ContestFollowPage()),
      // The habit levels (3 Dec 2026) and the removed claims.
      _fullScreen(ZaveRoutes.contestStories, const ContestStoriesPage()),
      _fullScreen(ZaveRoutes.contestSteal, const ContestStealPage()),
      _fullScreen(ZaveRoutes.contestImport, const ContestImportPage()),
      _fullScreen(ZaveRoutes.contestAppeals, const ContestAppealsPage()),
      GoRoute(
        path: ZaveRoutes.contestFirstComment,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: ContestFirstCommentPage(
            postId: state.uri.queryParameters['postId'],
            article: state.uri.queryParameters['article'],
          ),
        ),
      ),
      GoRoute(
        path: ZaveRoutes.contestProfile,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: ContestProfilePage(step: state.uri.queryParameters['step']),
        ),
      ),
      _fullScreen(ZaveRoutes.contestGuides, const GuideLibraryPage()),
      GoRoute(
        path: ZaveRoutes.profileLinkedIn,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: ProfileStepChatPage(
            step: state.uri.queryParameters['step'],
            origin: ProfileStepOrigin.profile,
          ),
        ),
      ),
      _fullScreen(ZaveRoutes.profileGuide, const FreeGuidePage()),
      // Which piece is claimed is the query, as the path's node built it. The
      // occurrence is opaque and goes back to the server as it came.
      GoRoute(
        path: ZaveRoutes.contestClaim,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: ContestClaimPage(
            kind: state.uri.queryParameters['kind'] ?? '',
            occurrence: state.uri.queryParameters['occurrence'] ?? '',
          ),
        ),
      ),
      // The placement test that sets the lesson level — from the join card,
      // and from the lesson when no level is set.
      _fullScreen(ZaveRoutes.placement, const PlacementPage()),

      _fullScreen(ZaveRoutes.roadmapAboutOdyssey, const AboutOdysseyPage()),
      _fullScreen(ZaveRoutes.roadmapHeadlineHook, const HeadlineHookPage()),
      _fullScreen(
        ZaveRoutes.roadmapBannerBlueprint,
        const BannerBlueprintPage(),
      ),

      // ── Company mode. Analytics and Inbox are nav-visible to company
      // brands; Advocacy and Banner are admin-only in v1. The nav gates them
      // (core/access/feature_access.dart) — the routes themselves are open, so
      // a deep link from a roadmap task still lands.
      _menuPage(ZaveRoutes.companyAnalytics, const CompanyAnalyticsPage()),
      _menuPage(ZaveRoutes.companyAutoComment, const CompanyInboxPage()),
      _fullScreen(ZaveRoutes.companyAdvocacy, const CompanyAdvocacyPage()),
      _fullScreen(ZaveRoutes.companyBanner, const CompanyBannerPage()),

      // Business English voice practice (a menu row, everyone).
      _menuPage(ZaveRoutes.businessEnglish, const BusinessEnglishPage()),

      // ── Admin-only creation tools (v1). Same story as above.
      _fullScreen(ZaveRoutes.reimagine, const ReimaginePage()),
      _fullScreen(ZaveRoutes.festive, const FestivePage()),
      _fullScreen(ZaveRoutes.headshots, const HeadshotsPage()),
      _fullScreen(ZaveRoutes.templateCreator, const TemplateCreatorPage()),
      _fullScreen(ZaveRoutes.titleCreator, const TitleCreatorPage()),

      // Studio opens a specific design via ?project=, so it reads the query.
      //
      // /studio/fabric is deliberately NOT routed: on the web it is a dead
      // standalone Fabric.js prototype that nothing links to and that persists
      // nothing. Porting it would mean shipping a canvas editor the product
      // decision explicitly excluded.
      GoRoute(
        path: ZaveRoutes.studio,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: PageTourHost(
            tourKey: 'studio-v1',
            child: StudioPage(designId: state.uri.queryParameters['project']),
          ),
        ),
      ),

      // A single post. Mirrors the web's /posts/[id].
      GoRoute(
        path: '${ZaveRoutes.posts}/:id',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: PostDetailPage(postId: state.pathParameters['id']!),
        ),
      ),

      // Someone's public page (the web's /<handle>) and its newsletter
      // articles (/<handle>/newsletter/<id>).
      GoRoute(
        path: '/u/:handle',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: PublicProfileViewPage(handle: state.pathParameters['handle']!),
        ),
        routes: <RouteBase>[
          GoRoute(
            path: 'newsletter/:id',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) => CupertinoPage<void>(
              key: state.pageKey,
              child: PublicArticlePage(
                handle: state.pathParameters['handle']!,
                id: state.pathParameters['id']!,
              ),
            ),
          ),
        ],
      ),

      // The Zave design-system reference. Public (exempted in redirect.dart).
      _fullScreen(ZaveRoutes.styleguide, const ZaveStyleguidePage()),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text('Page not found: ${state.error}'))),
  );
}

/// Bridges Riverpod state changes into go_router's `refreshListenable`, so any
/// auth / lock / tenant / onboarding transition re-runs the declarative guard
/// (never an imperative `go()`/`push()` from that code). Subscriptions are
/// collected as cancel callbacks and disposed via `ref.onDispose`.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    _subs.add(
      ref.listen(tenantControllerProvider, (_, _) => notifyListeners()).close,
    );
    _subs.add(
      ref.listen(authGateProvider, (_, AsyncValue<AuthGate> next) {
        // Before notifying, not after: the guard reads preferences, and an
        // unsubscribed autoDispose provider is torn down the instant that
        // read returns. Subscribing first is what keeps the fetch alive.
        _syncPreferences(
          ref,
          signedIn: switch (next) {
            AsyncData<AuthGate>(:final AuthGate value) => value.signedIn,
            _ => false,
          },
        );
        notifyListeners();
      }).close,
    );
    // Re-run the guard when the app locks/unlocks so the /unlock gate appears
    // on background-resume and clears on a successful unlock.
    _subs.add(ref.listen(appLockProvider, (_, _) => notifyListeners()).close);
    // Re-run when first-run onboarding is completed so the carousel gate
    // releases to the auth flow.
    _subs.add(
      ref
          .listen(onboardingControllerProvider, (_, _) => notifyListeners())
          .close,
    );
    // Preferences are subscribed in [_syncPreferences], and ONLY while signed
    // in — see there for why this cannot be a plain listen.
    // Forced sign-out from the network layer (401 refresh failure emits on
    // this broadcast stream) — turn it into a /login redirect.
    //
    // The gate MUST be invalidated before the guard re-runs. `AuthInterceptor`
    // clears the session store and emits here, but `authGateProvider` keeps
    // whatever it last resolved — so notifying alone re-runs the guard against
    // a cached `signedIn: true`, it decides "stay", and the user is stranded
    // on a signed-in screen whose every request 401s. Explicit sign-out never
    // hit this because SignOutController invalidates the gate itself; only the
    // forced path did, which is the path a user reaches when their refresh
    // token expires or their account is disabled.
    final sink = ref.read<AuthSignalSink>(authSignalSinkProvider);
    final signals = sink.stream.listen((_) {
      ref.invalidate(authGateProvider);
      notifyListeners();
    });
    _subs.add(signals.cancel);
  }

  final List<FutureOr<void> Function()> _subs = <FutureOr<void> Function()>[];

  /// Closes the preferences subscription. Null means "not subscribed" — which
  /// is the state the whole of [_syncPreferences] exists to keep us in while
  /// there is no session.
  FutureOr<void> Function()? _closePreferences;

  /// Subscribes to preferences while signed in, and drops the subscription on
  /// sign-out.
  ///
  /// The guard reads the SERVER's `onboardingCompleted`, so it has to re-run
  /// when preferences land — otherwise a web-onboarded user sits on the setup
  /// chat until something unrelated triggers a redirect. That is why there is
  /// a subscription at all.
  ///
  /// It has to be conditional because **`ref.listen` creates the provider**.
  /// This was a plain listen with `fireImmediately: false`, on the belief that
  /// not firing the callback meant not making the call. It does not: the
  /// subscription builds `PreferencesController`, which fetches, which 401s
  /// with no session — and the 401 makes `AuthInterceptor` clear the session
  /// and emit a forced sign-out, which this same class turns into
  /// `invalidate(authGateProvider)`, which rebuilds the controller that
  /// watches it, which fetches again. A sign-in screen sitting idle drove 52
  /// calls to `/user/preferences` and talked itself into a 429.
  ///
  /// The storm also cost the sign-in itself. It kept a fresh `AsyncError` in
  /// the cache at every instant, so the redirect that ran the moment the gate
  /// flipped read that error instead of a loading state, fell back to the
  /// device flag — false on a fresh install — and sent a returning user to
  /// the setup chat for the two-to-three seconds the first real preferences
  /// fetch took.
  void _syncPreferences(Ref ref, {required bool signedIn}) {
    if (signedIn) {
      _closePreferences ??= ref
          .listen(preferencesControllerProvider, (_, _) => notifyListeners())
          .close;
      return;
    }
    _closePreferences?.call();
    _closePreferences = null;
  }

  @override
  void dispose() {
    _closePreferences?.call();
    _closePreferences = null;
    for (final cancel in _subs) {
      cancel();
    }
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// Page transitions — preserved from the legacy Plexaverse router.
// (ProHealth uses platform-default `builder:` transitions and animates only
// tab switches inside the shell; Plexaverse keeps its bespoke fade / slide
// entrances for onboarding, auth and the full-screen routes.)
// ---------------------------------------------------------------------------

Widget _fadeTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) => FadeTransition(opacity: animation, child: child);

/// A full-screen route: parented to the root navigator so it covers the two
/// floating actions, with the horizontal-slide entrance the app uses for
/// pushed screens.
///
/// ## CupertinoPage, not CustomTransitionPage
///
/// These 22 screens used `CustomTransitionPage` with a hand-rolled
/// right-to-left `_slideTransition`. It looks the same as the Cupertino one
/// and is missing the thing that matters: `CustomTransitionPage` carries no
/// back gesture, so on iOS — which has no system back button — swiping from
/// the left edge did nothing. The only way out of a pushed screen was an
/// in-app control, and nine of these screens did not have one.
///
/// `CupertinoPage` gives the same horizontal slide AND the interactive
/// edge-swipe, which is the gesture an iOS user will try first. It is used on
/// both platforms rather than branching: the transition is already what this
/// app drew by hand, and Android keeps its own system back regardless.
///
/// The visible back button is in [ZaveScaffold], not here — a gesture nobody
/// is told about is not an affordance, and it is the belt to this brace.
/// `?part=k` on the lesson: 1–3 as digits, else null — the web's `parsePart`.
int? contestLessonPartOf(String? raw) {
  if (raw == null || !RegExp(r'^\d+$').hasMatch(raw)) return null;
  final int? n = int.tryParse(raw);
  return n != null && n >= 1 && n <= 3 ? n : null;
}

/// A page the phone menu opens (and its sub-screens): full screen over the
/// shell, with the dock under it (the web's `dockShownOn`).
GoRoute _menuPage(String path, Widget child) =>
    _fullScreen(path, MenuPageDock(child: child));

GoRoute _fullScreen(String path, Widget child) => GoRoute(
  path: path,
  parentNavigatorKey: _rootNavigatorKey,
  pageBuilder: (context, state) =>
      CupertinoPage<void>(key: state.pageKey, child: child),
);
