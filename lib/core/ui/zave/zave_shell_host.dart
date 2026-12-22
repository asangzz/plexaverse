import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../access/feature_access.dart';
import '../../links/plexaverse.dart';
import '../../router/zave_destinations.dart';
import '../../router/zave_routes.dart';
import '../../../features/auth/application/sign_out_controller.dart';
import '../../../features/contest/application/contest_controllers.dart'
    show contestOverviewProvider, refreshContestStanding;
import '../../../features/contest/application/levels_view.dart';
import '../../../features/contest/domain/contest_overview.dart';
import '../../../features/home/application/home_controllers.dart'
    show levelsFinishedProvider;
import '../../../features/home/domain/roadmap_planets.dart'
    show roadmapTotalDays;
import '../../../features/notifications/application/notification_controllers.dart'
    show unreadNotificationCountProvider;
import '../../../features/preferences/application/preferences_controller.dart';
import '../../../features/preferences/domain/user_preferences.dart';
import '../../../features/settings/application/settings_controllers.dart';
import '../../../features/settings/domain/settings_entities.dart';
import '../landing/landing_kit.dart';
import '../widgets/open_link.dart';

/// The signed-in shell, drawn as the web's phone app (the Landing-style
/// boards; web: components/automate/{MobileHeader,AppDock,Sidebar}.tsx): the
/// header on black — the mark and word, the levels chip, the menu button and
/// the notifications bell — the page, and the dock of the five sections.
///
/// This is the one place that reads the role and the brand for navigation,
/// and the one place that turns a route into navigation. Both reads fail
/// SOFT: while preferences or the account load, brand- and admin-only pages
/// are withheld from the menu rather than guessed at.
class ZaveShellHost extends ConsumerWidget {
  const ZaveShellHost({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UserPreferences? prefs = ref
        .watch(preferencesControllerProvider)
        .whenOrNull(data: (UserPreferences p) => p);
    final BrandType? brandType = prefs == null
        ? null
        : prefs.isCompany
        ? BrandType.company
        : BrandType.personal;
    final AsyncValue<AccountSnapshot> account = ref.watch(
      accountSnapshotProvider,
    );
    final AccountIdentity? me = account.whenOrNull(
      data: (AccountSnapshot a) => a.user,
    );
    // While the account loads the menu's card is a skeleton (the web's
    // `sessionPending`); a failed read still offers "Your profile".
    final bool accountLoading = account.isLoading && !account.hasValue;
    final int unread = ref
        .watch(unreadNotificationCountProvider)
        .maybeWhen(data: (int c) => c, orElse: () => 0);

    final String currentRoute = tabRoutes[navigationShell.currentIndex];

    void navigate(String route) {
      final int branch = tabRoutes.indexOf(route);
      if (branch >= 0 && branch != navigationShell.currentIndex) {
        // The branches are preloaded and stay mounted, so one coming back into
        // view shows what it read when it was first built. Two show state
        // another page moves: a set-up level is done in the Planner, and the
        // roadmap's "levels finished" figures move with every level. Re-read
        // those on the way back (the web refetches on mount).
        if (route == ZaveRoutes.contest) {
          refreshContestStanding(ref.invalidate);
        } else if (route == ZaveRoutes.roadmap) {
          ref.invalidate(levelsFinishedProvider);
        }
      }
      if (branch >= 0) {
        // Re-tapping the current section pops it to its root.
        navigationShell.goBranch(
          branch,
          initialLocation: branch == navigationShell.currentIndex,
        );
      } else {
        // Anything else is a full-screen route pushed over the shell.
        context.push(route);
      }
    }

    Future<void> openMenu(BuildContext ctx) => LandingMenuDrawer.show(
      ctx,
      (BuildContext drawer) => LandingMenuDrawer(
        name: accountLoading
            ? null
            : (me == null || me.name.isEmpty ? 'Your profile' : me.name),
        profileLoading: accountLoading,
        photoUrl: me?.avatarUrl,
        dayLine: prefs?.roadmapStartedAt == null
            ? null
            : 'Day ${prefs!.journeyDay} of $roadmapTotalDays',
        onProfile: () {
          Navigator.of(drawer).pop();
          navigate(ZaveRoutes.profile);
        },
        entries: <LandingMenuEntry>[
          for (final ZaveDestination d in menuDestinations(
            role: me?.role,
            brandType: brandType,
          ))
            LandingMenuEntry(
              label: d.label,
              subtitle: menuDetails[d.route] ?? 'Admin tools',
              glyph: menuGlyphs[d.route] ?? LandingIcons.grid,
              route: d.route,
            ),
        ],
        onSelect: (String route) {
          Navigator.of(drawer).pop();
          navigate(route);
        },
        footerLinks: <(String, VoidCallback)>[
          (
            'How levels work · on the web',
            () => openLinkAndReport(drawer, ref, plexaverseLevelsRulesUrl),
          ),
          (
            'How-to videos',
            () {
              Navigator.of(drawer).pop();
              navigate(ZaveRoutes.contestGuides);
            },
          ),
          (
            'Appeals',
            () {
              Navigator.of(drawer).pop();
              navigate(ZaveRoutes.contestAppeals);
            },
          ),
        ],
        onSignOut: () {
          Navigator.of(drawer).pop();
          // The shared path: server teardown (time-boxed), the local session
          // clear, then the auth gate flips and the router redirects.
          ref.read(signOutControllerProvider.notifier).signOut();
        },
      ),
    );

    return Scaffold(
      backgroundColor: LandingColors.black,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: SizedBox(
              height: 64,
              child: Builder(
                builder: (BuildContext ctx) => LandingAppHeader(
                  unread: unread,
                  onBell: () => context.push(ZaveRoutes.notifications),
                  onMenu: () => openMenu(ctx),
                  // The mark and the word go to Levels, on Today (the web's
                  // MobileHeader: `setView('today')`).
                  onHome: () {
                    ref.read(levelsViewProvider.notifier).today();
                    navigate(ZaveRoutes.contest);
                  },
                  extras: <Widget>[
                    _LevelsChip(onTap: () => navigate(ZaveRoutes.contest)),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              removeBottom: true,
              child: navigationShell,
            ),
          ),
          LandingDock(
            current: dockSectionOf(currentRoute),
            onSelect: (DockSection s) {
              // Re-tapping Levels while on Levels goes back to Today (the
              // web's AppDock: `setView('today')` on the current item).
              if (s == DockSection.levels &&
                  dockSectionOf(currentRoute) == DockSection.levels) {
                ref.read(levelsViewProvider.notifier).today();
              }
              navigate(dockRouteOf(s, brandType));
            },
          ),
        ],
      ),
    );
  }
}

/// The header's levels chip (the web's `ContestStanding compact`): while a
/// round runs and the learner is in it, a glass pill with the gold bolt, the
/// XP in Manrope 800 gold, "XP" in ink-62 and — in the round's last days —
/// the rank. Nothing otherwise.
class _LevelsChip extends ConsumerWidget {
  const _LevelsChip({required this.onTap});

  final VoidCallback onTap;

  static const String _bolt =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">'
      '<defs><linearGradient id="g" x1="6" y1="2" x2="16" y2="22" '
      'gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#fff3b0"/>'
      '<stop offset=".3" stop-color="#ffd166"/>'
      '<stop offset=".65" stop-color="#f5a623"/>'
      '<stop offset="1" stop-color="#b9770e"/></linearGradient>'
      '<linearGradient id="s" x1="8" y1="3" x2="11" y2="13" '
      'gradientUnits="userSpaceOnUse"><stop offset="0" '
      'stop-color="#ffffff" stop-opacity=".55"/><stop offset="1" '
      'stop-color="#ffffff" stop-opacity="0"/></linearGradient></defs>'
      '<path d="M13 2L4 14h7.5L9 22l12-13h-7.5z" fill="url(#g)"/>'
      '<path d="M13 2L9.5 9.5H13.5L13 2Z" fill="url(#s)"/></svg>';

  static String _n(int v) => v.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ContestOverview? o = ref
        .watch(contestOverviewProvider)
        .whenOrNull(data: (ContestOverview? v) => v);
    final ContestEntryView? entry = o?.entry;
    if (o == null || !o.isRunning || entry == null) {
      return const SizedBox.shrink();
    }
    final int? rank = entry.rank;
    return LandingPressable(
      onTap: onTap,
      semanticLabel: rank != null
          ? 'Your levels: ${_n(entry.total)} XP, rank ${_n(rank)}'
          : 'Your levels: ${_n(entry.total)} XP',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: LandingColors.glassLine),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SvgPicture.string(_bolt, width: 16, height: 16),
              const SizedBox(width: 8),
              Text(
                _n(entry.total),
                style: LandingType.display(
                  13,
                  weight: FontWeight.w800,
                  color: LandingColors.xp,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'XP',
                style: LandingType.body(
                  13,
                  weight: FontWeight.w600,
                  color: LandingColors.ink62,
                ),
              ),
              if (rank != null) ...<Widget>[
                const SizedBox(width: 8),
                Text(
                  '·',
                  style: LandingType.body(13, color: LandingColors.ink50),
                ),
                const SizedBox(width: 8),
                Text(
                  '#${_n(rank)}',
                  style: LandingType.display(
                    13,
                    weight: FontWeight.w800,
                    color: LandingColors.ink88,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The dock under a menu page (the web's AppDock `dockShownOn`, owner
/// 16 Dec 2026: "navigation bar on inner menu pages to navigate easily
/// back"). Discover, Posts, Business English, Persona, Calendar, Settings
/// and the company pages are pushed over the shell, so they carry the dock
/// themselves — with no tile white, since none of the five sections is the
/// page you are on. A dock item leaves the page for that section (Write is
/// pushed, as from the shell). The dock steps aside while the keyboard is
/// up, so a field is never squeezed between the two.
class MenuPageDock extends ConsumerWidget {
  const MenuPageDock({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UserPreferences? prefs = ref
        .watch(preferencesControllerProvider)
        .whenOrNull(data: (UserPreferences p) => p);
    final BrandType? brandType = prefs == null
        ? null
        : prefs.isCompany
        ? BrandType.company
        : BrandType.personal;
    // The page keeps its place in the tree either way (a field's focus
    // survives the keyboard opening); only the dock comes and goes.
    final bool keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return ColoredBox(
      color: LandingColors.black,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: child,
            ),
          ),
          if (!keyboard)
            LandingDock(
              current: null,
              onSelect: (DockSection s) {
                final String route = dockRouteOf(s, brandType);
                if (tabRoutes.contains(route)) {
                  if (route == ZaveRoutes.contest) {
                    refreshContestStanding(ref.invalidate);
                  } else if (route == ZaveRoutes.roadmap) {
                    ref.invalidate(levelsFinishedProvider);
                  }
                  context.go(route);
                } else {
                  context.push(route);
                }
              },
            ),
        ],
      ),
    );
  }
}
