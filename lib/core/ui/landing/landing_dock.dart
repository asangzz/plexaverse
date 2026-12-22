import 'package:flutter/material.dart';

import '../../theme/landing/landing_tokens.dart';
import '../../theme/landing/landing_type.dart';
import 'landing_buttons.dart';
import 'landing_icon.dart';
import 'landing_surfaces.dart';
import '../motion/app_haptics.dart';

/// The dock's five sections, in the order the boards draw them.
enum DockSection { levels, planner, write, roadmap, profile }

/// One dock item: its section, its name, its icon.
class DockItem {
  const DockItem(this.section, this.label, this.glyph);
  final DockSection section;
  final String label;
  final LandingGlyph glyph;
}

/// The boards' dock (web: components/automate/AppDock.tsx): Levels, Planner,
/// Write (the conic disc), Roadmap, Profile. Roadmap took Posts' place on
/// 14 Dec 2026 (owner); Posts is in the menu.
const List<DockItem> dockItems = <DockItem>[
  DockItem(DockSection.levels, 'Levels', LandingIcons.levels),
  DockItem(DockSection.planner, 'Planner', LandingIcons.planner),
  DockItem(DockSection.write, 'Write', LandingIcons.plus),
  DockItem(DockSection.roadmap, 'Roadmap', LandingIcons.roadmap),
  DockItem(DockSection.profile, 'Profile', LandingIcons.profile),
];

/// The bottom bar of the app's five sections: a black bar under a hairline,
/// five items up to 75px wide, each a 44px round tile over its 11px name.
/// The page you are on is the white tile; Write is the conic disc with a
/// black plus.
class LandingDock extends StatelessWidget {
  const LandingDock({required this.current, required this.onSelect, super.key});

  /// The section whose page is showing (null: none lit).
  final DockSection? current;
  final ValueChanged<DockSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final double inset = MediaQuery.of(context).padding.bottom;
    // Its own Material: the dock under a menu page (MenuPageDock) sits
    // outside that page's Scaffold, and a Text with no Material above it
    // takes Flutter's fallback style — the labels showed yellow underlines
    // (found on a phone, 22 Dec 2026).
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: 'App',
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: LandingColors.black,
            border: Border(top: BorderSide(color: LandingColors.hairline)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              2.5,
              10,
              12.5,
              inset > 12.5 ? inset : 12.5,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 375),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final DockItem item in dockItems)
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 75),
                            child: _DockButton(
                              item: item,
                              on: item.section == current,
                              onTap: () {
                                AppHaptics.tap();
                                onSelect(item.section);
                              },
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.item,
    required this.on,
    required this.onTap,
  });

  final DockItem item;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool write = item.section == DockSection.write;
    return LandingPressable(
      onTap: onTap,
      selected: on,
      semanticLabel: item.label,
      builder: (BuildContext context, bool pressed) {
        final BoxDecoration tile = on
            ? const BoxDecoration(
                color: LandingColors.white,
                shape: BoxShape.circle,
              )
            : write
            ? const BoxDecoration(
                gradient: LandingSurfaces.conic,
                shape: BoxShape.circle,
              )
            : BoxDecoration(
                color: pressed
                    ? LandingColors.ghostHover
                    : LandingColors.dockTile,
                shape: BoxShape.circle,
              );
        final Color iconColor = on || write
            ? LandingColors.black
            : LandingColors.white;
        return ExcludeSemantics(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: LandingSize.dockTile,
                  height: LandingSize.dockTile,
                  decoration: tile,
                  alignment: Alignment.center,
                  child: LandingIcon(item.glyph, size: 20, color: iconColor),
                ),
                const SizedBox(height: 5.5),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                  style: LandingType.body(
                    11,
                    weight: FontWeight.w500,
                    lineHeight: 14,
                    color: on ? LandingColors.white : LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One row of the menu drawer.
class LandingMenuEntry {
  const LandingMenuEntry({
    required this.label,
    required this.subtitle,
    required this.glyph,
    required this.route,
  });

  final String label;
  final String subtitle;
  final LandingGlyph glyph;
  final String route;
}

/// The menu drawer (LandingLevelsMenu): a 322px black panel from the left
/// edge, rounded 28px on its right, over black/60. "Menu" and a close
/// circle; the person's card (their face, name, "Day N of 1000"); one row
/// per page the dock does not carry — a 40px tile, a bold name, a quiet line,
/// a chevron; the web-only links; a hairline; Sign out.
class LandingMenuDrawer extends StatelessWidget {
  const LandingMenuDrawer({
    required this.entries,
    required this.onSelect,
    required this.onSignOut,
    this.name,
    this.photoUrl,
    this.dayLine,
    this.onProfile,
    this.footerLinks = const <(String, VoidCallback)>[],
    this.version,
    this.profileLoading = false,
    super.key,
  });

  /// The account is still loading: the person's card is drawn as the web
  /// draws it then — a glass disc and a short bar — still a way to Profile.
  final bool profileLoading;

  final List<LandingMenuEntry> entries;
  final ValueChanged<String> onSelect;
  final VoidCallback onSignOut;
  final String? name;
  final String? photoUrl;

  /// "Day 17 of 1000" — only when the journey has started.
  final String? dayLine;
  final VoidCallback? onProfile;

  /// "How levels work · on the web", "Appeals".
  final List<(String, VoidCallback)> footerLinks;

  /// The app's version, quiet, under Sign out.
  final String? version;

  /// Slides the drawer in from the left.
  static Future<void> show(BuildContext context, WidgetBuilder builder) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close the menu',
      barrierColor: const Color(0x99000000),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (BuildContext ctx, _, _) =>
          Align(alignment: Alignment.centerLeft, child: builder(ctx)),
      transitionBuilder:
          (BuildContext ctx, Animation<double> a, _, Widget child) {
            final bool still = MediaQuery.of(ctx).disableAnimations;
            if (still) return child;
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(-1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
              child: child,
            );
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: 'Menu',
        child: Container(
          width: width < 360 ? width - 24 : 322,
          height: double.infinity,
          decoration: const BoxDecoration(
            color: LandingColors.black,
            borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
            border: Border(right: BorderSide(color: LandingColors.glassLine)),
          ),
          child: SafeArea(
            right: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(left: 12, right: 4),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Menu',
                              style: LandingType.display(
                                24,
                                weight: FontWeight.w800,
                                em: -0.035,
                              ),
                            ),
                          ),
                        ),
                        LandingIconButton(
                          glyph: LandingIcons.close,
                          label: 'Close the menu',
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (name != null || profileLoading) ...<Widget>[
                    LandingPressable(
                      onTap: onProfile,
                      semanticLabel: name == null ? 'Your profile' : null,
                      builder: (BuildContext context, bool pressed) =>
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: pressed
                                  ? LandingColors.ghostHover
                                  : LandingColors.glass,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: LandingColors.glassLine,
                              ),
                            ),
                            child: name == null
                                ? const ExcludeSemantics(
                                    child: Row(
                                      children: <Widget>[
                                        LandingSkeleton(
                                          width: 40,
                                          height: 40,
                                          radius: 999,
                                        ),
                                        SizedBox(width: 12),
                                        LandingSkeleton(
                                          width: 96,
                                          height: 18,
                                          radius: 999,
                                        ),
                                      ],
                                    ),
                                  )
                                : Row(
                                    children: <Widget>[
                                      AvatarFace(
                                        size: 40,
                                        url: photoUrl,
                                        name: name,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              name!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: LandingType.body(
                                                15,
                                                weight: FontWeight.w700,
                                              ),
                                            ),
                                            if (dayLine != null)
                                              Text(
                                                dayLine!,
                                                style: LandingType.mono(
                                                  12,
                                                  color: LandingColors.ink62,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: <Widget>[
                        for (final LandingMenuEntry e in entries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: _MenuRow(
                              entry: e,
                              onTap: () => onSelect(e.route),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // The board's column keeps 6px between the list, the links,
                  // the hairline and Sign out.
                  const SizedBox(height: 6),
                  if (footerLinks.isNotEmpty) ...<Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 4,
                        children: <Widget>[
                          for (final (String label, VoidCallback onTap)
                              in footerLinks)
                            LandingPressable(
                              onTap: onTap,
                              builder: (BuildContext context, bool pressed) =>
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: LandingSize.hit,
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: 1,
                                      child: Text(
                                        label,
                                        style: LandingType.body(
                                          15,
                                          weight: FontWeight.w600,
                                          color: pressed
                                              ? LandingColors.white
                                              : LandingColors.ink62,
                                        ),
                                      ),
                                    ),
                                  ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  const Divider(height: 1, color: LandingColors.hairline),
                  const SizedBox(height: 6),
                  LandingPressable(
                    onTap: onSignOut,
                    builder: (BuildContext context, bool pressed) => Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: pressed ? LandingColors.glass : null,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: <Widget>[
                          const LandingIcon(
                            LandingIcons.menuSignOut,
                            color: LandingColors.ink88,
                          ),
                          const SizedBox(width: 14),
                          Text(
                            'Sign out',
                            style: LandingType.body(
                              16,
                              weight: FontWeight.w600,
                              color: LandingColors.ink88,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (version != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 12, top: 4),
                      child: Text(
                        version!,
                        style: LandingType.body(12, color: LandingColors.ink50),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.entry, required this.onTap});

  final LandingMenuEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      semanticLabel: '${entry.label}. ${entry.subtitle}',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.glass : null,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: LandingColors.dockTile,
                  shape: BoxShape.circle,
                ),
                child: LandingIcon(entry.glyph),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry.label,
                      style: LandingType.body(16, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.subtitle,
                      style: LandingType.body(
                        13,
                        height: 1.4,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const LandingIcon(
                LandingIcons.chevronRight,
                size: 16,
                color: LandingColors.ink50,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
