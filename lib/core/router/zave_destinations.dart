import 'package:flutter/material.dart';

import '../access/feature_access.dart';
import '../ui/app_icons.dart';
import '../ui/landing/landing_dock.dart' show DockSection;
import '../ui/landing/landing_icon.dart';
import '../../features/discover/presentation/widgets/discover_parts.dart'
    show kDiscoverGlyph;
import 'zave_routes.dart';

/// One navigable destination, mirroring a `NavItem` in the web sidebar.
class ZaveDestination {
  const ZaveDestination({
    required this.label,
    required this.route,
    required this.icon,
    required this.visibility,
    this.group = '',
  });

  /// The label the web uses, verbatim. Do not rename on mobile — a user who
  /// learns "Plan" on the web must find "Plan" here.
  final String label;

  final String route;
  final IconData icon;
  final NavVisibility visibility;

  /// The web sidebar's group header this belongs to.
  final String group;
}

/// The navigation tree, ported 1:1 from `navGroups` in the web's
/// `components/automate/Sidebar.tsx` — same order, same labels, same routes,
/// same `visibility` flags.
///
/// Read [zaveDestinations] as the source of truth and derive the bottom bar
/// from it (see [tabRoutes]) rather than hand-listing tabs, so the two cannot
/// drift.
const List<ZaveDestination> zaveDestinations = <ZaveDestination>[
  // ── Overview ──
  ZaveDestination(
    // The signed-in home since 11 Nov 2026, and where the English lesson
    // lives — the daily level path. Named "Levels" since 24 Nov 2026, never
    // "Contest" (owner). The web's `IconTarget`.
    label: 'Levels',
    route: ZaveRoutes.contest,
    icon: AppIcons.bullseye,
    visibility: NavVisibility.both,
    group: 'Overview',
  ),
  ZaveDestination(
    // The 1000-day roadmap — what "Home" showed until the contest took the
    // home slot. The web's tooltip names it in full: "LinkedIn Personal
    // Branding Roadmap".
    label: 'Roadmap',
    route: ZaveRoutes.roadmap,
    icon: AppIcons.roadmap,
    visibility: NavVisibility.both,
    group: 'Overview',
  ),
  // The dock's fifth section (owner, 30 Nov 2026 — the web's /profile).
  ZaveDestination(
    label: 'Profile',
    route: ZaveRoutes.profile,
    icon: AppIcons.person,
    visibility: NavVisibility.both,
    group: 'Overview',
  ),
  ZaveDestination(
    label: 'Analytics',
    route: ZaveRoutes.companyAnalytics,
    icon: AppIcons.insights,
    visibility: NavVisibility.company,
    group: 'Overview',
  ),
  ZaveDestination(
    label: 'Inbox',
    route: ZaveRoutes.companyAutoComment,
    icon: AppIcons.forum,
    visibility: NavVisibility.company,
    group: 'Overview',
  ),

  // ── Creation ──
  ZaveDestination(
    label: 'Planner',
    route: ZaveRoutes.planner,
    icon: AppIcons.grid,
    visibility: NavVisibility.both,
    group: 'Creation',
  ),
  ZaveDestination(
    label: 'Write',
    route: ZaveRoutes.create,
    icon: AppIcons.edit,
    visibility: NavVisibility.personal,
    group: 'Creation',
  ),
  ZaveDestination(
    label: 'Write',
    route: ZaveRoutes.companyPost,
    icon: AppIcons.edit,
    visibility: NavVisibility.company,
    group: 'Creation',
  ),
  ZaveDestination(
    label: 'Studio',
    route: ZaveRoutes.studio,
    icon: AppIcons.brush,
    visibility: NavVisibility.admin,
    group: 'Creation',
  ),
  ZaveDestination(
    label: 'Reimagine',
    route: ZaveRoutes.reimagine,
    icon: AppIcons.sparkle,
    visibility: NavVisibility.admin,
    group: 'Creation',
  ),
  ZaveDestination(
    label: 'Templates',
    route: ZaveRoutes.templateCreator,
    icon: AppIcons.grid,
    visibility: NavVisibility.admin,
    group: 'Creation',
  ),
  ZaveDestination(
    label: 'Festive',
    route: ZaveRoutes.festive,
    icon: AppIcons.celebrate,
    visibility: NavVisibility.admin,
    group: 'Creation',
  ),

  // ── Growth & Tools ──
  ZaveDestination(
    label: 'Advocacy',
    route: ZaveRoutes.companyAdvocacy,
    icon: AppIcons.campaign,
    visibility: NavVisibility.admin,
    group: 'Growth & Tools',
  ),

  // ── Management ──
  ZaveDestination(
    // The web sidebar's 'Business English' (visibility both).
    label: 'Business English',
    route: ZaveRoutes.businessEnglish,
    icon: AppIcons.mic,
    visibility: NavVisibility.both,
    group: 'Management',
  ),
  ZaveDestination(
    label: 'Persona',
    route: ZaveRoutes.persona,
    icon: AppIcons.face,
    visibility: NavVisibility.both,
    group: 'Management',
  ),
  ZaveDestination(
    // Members' posts with a comment drafted (owner, 14–15 Dec 2026). In the
    // phone Menu only — never the dock — as on the web (`menuOnly`).
    label: 'Discover',
    route: ZaveRoutes.discover,
    icon: AppIcons.userGroup,
    visibility: NavVisibility.both,
    group: 'Management',
  ),
  ZaveDestination(
    label: 'Posts',
    route: ZaveRoutes.posts,
    icon: AppIcons.article,
    visibility: NavVisibility.both,
    group: 'Management',
  ),
  ZaveDestination(
    label: 'Calendar',
    route: ZaveRoutes.calendar,
    icon: AppIcons.calendar,
    visibility: NavVisibility.both,
    group: 'Management',
  ),
  ZaveDestination(
    label: 'Accounts',
    route: ZaveRoutes.accounts,
    icon: AppIcons.link,
    visibility: NavVisibility.admin,
    group: 'Management',
  ),
  ZaveDestination(
    label: 'Settings',
    route: ZaveRoutes.settings,
    icon: AppIcons.settings,
    visibility: NavVisibility.both,
    group: 'Management',
  ),
];

/// The routes that get their own shell BRANCH, in branch order — the dock's
/// four pages (Write is pushed over the shell).
///
/// A branch is an entry in the shell's IndexedStack, so its page stays built
/// and keeps its scroll position and in-progress edits while you are
/// elsewhere, and every branch preloads, so none of them opens on a skeleton —
/// see `app_router.dart`. Posts and Calendar were branches while the app had
/// no dock; on the web they are menu pages (Roadmap took Posts' place in the
/// dock on 14 Dec 2026), so here they are pushed over the shell like every
/// other menu page.
///
/// The first entry is where a signed-in user lands: the levels, the web's
/// home since 11 Nov 2026.
///
/// **The name is kept deliberately.** `ZaveShellHost` indexes this list to
/// name the current route, the order must match the branch order in
/// `app_router.dart`, and a test pins the two together.
const List<String> tabRoutes = <String>[
  ZaveRoutes.contest,
  ZaveRoutes.planner,
  ZaveRoutes.roadmap,
  ZaveRoutes.profile,
];

/// The dock's section for a route, or null.
DockSection? dockSectionOf(String route) => switch (route) {
  ZaveRoutes.contest => DockSection.levels,
  ZaveRoutes.planner => DockSection.planner,
  ZaveRoutes.create || ZaveRoutes.companyPost => DockSection.write,
  ZaveRoutes.roadmap => DockSection.roadmap,
  ZaveRoutes.profile => DockSection.profile,
  _ => null,
};

/// Where a dock item goes. Write follows the brand (the web's AppDock).
String dockRouteOf(DockSection section, BrandType? brandType) =>
    switch (section) {
      DockSection.levels => ZaveRoutes.contest,
      DockSection.planner => ZaveRoutes.planner,
      DockSection.write => composeRouteFor(brandType),
      DockSection.roadmap => ZaveRoutes.roadmap,
      DockSection.profile => ZaveRoutes.profile,
    };

/// The phone menu's line under each item (the web's `MENU_DETAILS`,
/// components/automate/Sidebar.tsx); an admin tool reads "Admin tools".
const Map<String, String> menuDetails = <String, String>{
  ZaveRoutes.discover: 'Members’ posts — comment, follow, grow',
  ZaveRoutes.posts: 'Every post, from draft to published',
  ZaveRoutes.companyAnalytics: 'How your company page is doing',
  ZaveRoutes.companyAutoComment: 'Comments on your company’s posts',
  ZaveRoutes.persona: 'Who you are, and the stories your posts come from',
  ZaveRoutes.calendar: 'Every post day, month by month',
  // The web's `Speak with Plexa · ${DAILY_SESSION_LIMIT} calls a day`.
  ZaveRoutes.businessEnglish: 'Speak with Plexa · 3 calls a day',
  ZaveRoutes.settings: 'Consent, your data, reminders, LinkedIn',
};

/// The menu's tile for each route (the web menu's icons).
const Map<String, LandingGlyph> menuGlyphs = <String, LandingGlyph>{
  ZaveRoutes.discover: kDiscoverGlyph,
  ZaveRoutes.posts: LandingIcons.grid,
  ZaveRoutes.companyAnalytics: LandingIcons.analytics,
  ZaveRoutes.companyAutoComment: LandingIcons.inbox,
  ZaveRoutes.persona: LandingIcons.menuPersona,
  ZaveRoutes.calendar: LandingIcons.menuCalendar,
  ZaveRoutes.businessEnglish: LandingIcons.mic,
  ZaveRoutes.settings: LandingIcons.menuSettings,
  ZaveRoutes.studio: LandingIcons.studio,
  ZaveRoutes.reimagine: LandingIcons.reimagine,
  ZaveRoutes.templateCreator: LandingIcons.templates,
  ZaveRoutes.festive: LandingIcons.festive,
  ZaveRoutes.companyAdvocacy: LandingIcons.advocacy,
  ZaveRoutes.accounts: LandingIcons.accounts,
};

/// The web menu's order: Posts, the company pages, Persona, Calendar,
/// Settings; the admin tools after them.
const List<String> _menuOrder = <String>[
  ZaveRoutes.discover,
  ZaveRoutes.posts,
  ZaveRoutes.businessEnglish,
  ZaveRoutes.companyAnalytics,
  ZaveRoutes.companyAutoComment,
  ZaveRoutes.persona,
  ZaveRoutes.calendar,
  ZaveRoutes.settings,
];

/// Every page this user can open that the dock does not carry, as the menu
/// drawer lists them. Dock ∪ menu covers [visibleDestinations] — a test pins
/// it, so nothing the web offers is unreachable here.
List<ZaveDestination> menuDestinations({
  required String? role,
  required BrandType? brandType,
}) {
  final List<ZaveDestination> rest = visibleDestinations(
    role: role,
    brandType: brandType,
  ).where((ZaveDestination d) => dockSectionOf(d.route) == null).toList();
  int rank(ZaveDestination d) {
    final int i = _menuOrder.indexOf(d.route);
    return i < 0 ? _menuOrder.length + zaveDestinations.indexOf(d) : i;
  }

  rest.sort((ZaveDestination a, ZaveDestination b) => rank(a) - rank(b));
  return rest;
}

/// Which compose screen the centre button opens.
///
/// The web has two nav items both labelled "Write", split by brand
/// (`/create` for personal, `/company-post` for company). One button, two
/// destinations — same rule.
String composeRouteFor(BrandType? brandType) =>
    brandType == BrandType.company ? ZaveRoutes.companyPost : ZaveRoutes.create;

/// The destinations visible to this user, in web sidebar order.
List<ZaveDestination> visibleDestinations({
  required String? role,
  required BrandType? brandType,
}) => zaveDestinations
    .where(
      (ZaveDestination d) => isNavVisible(
        visibility: d.visibility,
        role: role,
        brandType: brandType,
      ),
    )
    .toList(growable: false);

// `moreDestinations` lived here — visibleDestinations minus the bar's four.
// It went with the bar. The sheet is now handed `visibleDestinations` whole,
// because it is the only way to anywhere: subtracting the four branch routes
// would have made every branch route unreachable.
