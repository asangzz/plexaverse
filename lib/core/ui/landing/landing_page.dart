import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/landing/landing_tokens.dart';
import '../../theme/landing/landing_type.dart';
import '../tour_anchor.dart';
import 'landing_buttons.dart';
import 'landing_icon.dart';
import '../motion/app_haptics.dart';

/// The boards' page: true black, white text, the system's safe areas.
///
/// The shell (the dock) pads its own foot, so a page inside it only pads the
/// top. A full-screen page (a level's player, a post) passes
/// `bottomSafe: true`.
class LandingScaffold extends StatelessWidget {
  const LandingScaffold({
    required this.body,
    this.header,
    this.bottom,
    this.bottomSafe = false,
    this.resizeToAvoidBottomInset = true,
    super.key,
  });

  /// Pinned above the body (a [LandingAppHeader] or [LandingBackHeader]).
  final Widget? header;
  final Widget body;

  /// Pinned under the body (a commit bar).
  final Widget? bottom;
  final bool bottomSafe;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LandingColors.black,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: SafeArea(
        bottom: bottomSafe && bottom == null,
        child: DefaultTextStyle(
          style: LandingType.body(15, color: LandingColors.white),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ?header,
              Expanded(child: body),
              if (bottom != null)
                SafeArea(top: false, bottom: bottomSafe, child: bottom!),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Plexaverse mark (`assets/branding/plexaverse.svg`, the web's
/// `/plexaverse.svg`).
class PlexaverseMark extends StatelessWidget {
  const PlexaverseMark({this.size = 28, super.key});

  final double size;

  static const String asset = 'assets/branding/plexaverse.svg';

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SvgPicture.asset(asset, width: size, height: size),
  );
}

/// The signed-in header on a dock section (LandingMain; web
/// `components/automate/MobileHeader.tsx`): on the black ground, the 28px
/// mark 12.5px in, 4px to the word (Urbanist 600, 17.5px, -0.01em), and the
/// notifications bell — a 44px glass circle with the gold dot while anything
/// is unread — 23.5px from the right, both 16px from the top.
///
/// The live extras the board does not draw sit before the bell, never between
/// the mark and its word: [extras] (the levels chip) and the menu button,
/// which opens the drawer to every page the dock does not carry.
class LandingAppHeader extends StatelessWidget {
  const LandingAppHeader({
    required this.onBell,
    this.unread = 0,
    this.onMenu,
    this.onHome,
    this.extras = const <Widget>[],
    super.key,
  });

  final VoidCallback onBell;
  final int unread;

  /// The way home (the web's MobileHeader, owner 16 Dec 2026): the mark and
  /// the word go to Levels. Null leaves them a plain heading.
  final VoidCallback? onHome;

  /// Opens the menu drawer. Null hides the button.
  final VoidCallback? onMenu;
  final List<Widget> extras;

  @override
  Widget build(BuildContext context) {
    final String bellLabel = unread > 0
        ? 'Notifications, $unread new'
        : 'Notifications';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12.5, 16, 23.5, 0),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: MergeSemantics(
                child: Semantics(
                  header: onHome == null,
                  link: onHome != null,
                  child: LandingPressable(
                    onTap: onHome == null
                        ? null
                        : () {
                            AppHaptics.tap();
                            onHome!();
                          },
                    isButton: false,
                    semanticLabel: onHome == null
                        ? 'Plexaverse'
                        : 'Plexaverse — go to Levels',
                    builder: (BuildContext context, bool pressed) =>
                        ExcludeSemantics(
                          child: SizedBox(
                            height: LandingSize.hit,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const PlexaverseMark(),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Plexaverse',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LandingType.wordmark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                  ),
                ),
              ),
            ),
          ),
          for (final Widget e in extras) ...<Widget>[
            e,
            const SizedBox(width: 8),
          ],
          if (onMenu != null) ...<Widget>[
            // What the roadmap's tour points at for "the menu".
            TourAnchor(
              id: 'sidebar-toggle',
              child: LandingIconButton(
                glyph: LandingIcons.menu,
                label: 'Open the menu',
                onPressed: onMenu,
              ),
            ),
            const SizedBox(width: 8),
          ],
          LandingIconButton(
            glyph: LandingIcons.bell,
            label: bellLabel,
            badge: unread > 0,
            onPressed: onBell,
          ),
        ],
      ),
    );
  }
}

/// A sub-page's header (LandingNotifications, LandingSettingsApp): a 44px
/// glass back circle at 16px, and an optional action at the right.
///
/// Back pops; when there is nothing to pop (a deep link opened the page),
/// [onBack] decides — pass one that goes somewhere sensible.
class LandingBackHeader extends StatelessWidget {
  const LandingBackHeader({
    this.onBack,
    this.backLabel = 'Back',
    this.trailing,
    this.close = false,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 0),
    super.key,
  });

  final VoidCallback? onBack;
  final String backLabel;
  final Widget? trailing;

  /// Draw a close cross instead of the back chevron (a full-screen layer).
  final bool close;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          LandingIconButton(
            glyph: close ? LandingIcons.close : LandingIcons.back,
            label: backLabel,
            onPressed:
                onBack ??
                () {
                  final NavigatorState nav = Navigator.of(context);
                  if (nav.canPop()) nav.pop();
                },
          ),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

/// A page title as the sub-page boards set it: Manrope 800 (every board's
/// `<h1>` is `pxa-font-manrope`), -0.045em (Notifications 36px / 1.02;
/// Settings 32px / 1.04; the smaller titles -0.04em — pass [em]), with an
/// optional quiet eyebrow above it ("Settings").
class LandingPageTitle extends StatelessWidget {
  const LandingPageTitle(
    this.title, {
    this.eyebrow,
    this.size = 36,
    this.height = 1.02,
    this.em = -0.045,
    super.key,
  });

  final String title;
  final String? eyebrow;
  final double size;
  final double height;

  /// Letter-spacing in em: -0.045 at 30px and up, -0.04 below.
  final double em;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      if (eyebrow != null) ...<Widget>[
        Text(
          eyebrow!,
          style: LandingType.body(
            13,
            lineHeight: 19,
            color: LandingColors.ink55,
          ),
        ),
        const SizedBox(height: 6),
      ],
      Semantics(
        header: true,
        child: Text(
          title,
          style: LandingType.display(
            size,
            weight: FontWeight.w800,
            em: em,
            height: height,
          ),
        ),
      ),
    ],
  );
}

/// One tab of [LandingPillTabs].
class LandingTab<T> {
  const LandingTab(this.value, this.label);
  final T value;
  final String label;
}

/// A row of pill tabs (LandingNotifications, LandingPosts): the selected one
/// frosted lavender, bold, lavender ink; the rest glass, white/88.
class LandingPillTabs<T> extends StatelessWidget {
  const LandingPillTabs({
    required this.tabs,
    required this.selected,
    required this.onSelect,
    this.label,
    this.scrollable = true,
    super.key,
  });

  final List<LandingTab<T>> tabs;
  final T selected;
  final ValueChanged<T> onSelect;
  final String? label;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final Widget row = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < tabs.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 8),
          _PillTab(
            label: tabs[i].label,
            on: tabs[i].value == selected,
            onTap: () => onSelect(tabs[i].value),
          ),
        ],
      ],
    );
    return Semantics(
      label: label,
      container: true,
      child: scrollable
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: row,
            )
          : row,
    );
  }
}

class _PillTab extends StatelessWidget {
  const _PillTab({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      selected: on,
      builder: (BuildContext context, bool pressed) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              gradient: on ? LandingSurfaces.lavender : null,
              color: on
                  ? null
                  : pressed
                  ? LandingColors.ghostHover
                  : LandingColors.glass,
              borderRadius: BorderRadius.circular(999),
              border: on ? null : Border.all(color: LandingColors.glassLine),
            ),
            child: Text(
              label,
              style: LandingType.body(
                14,
                weight: on ? FontWeight.w700 : FontWeight.w600,
                color: on ? LandingColors.lavenderInk : LandingColors.ink88,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The two-way switch under the levels title (LandingMain "Today / This
/// week"): a 1px #1c1c1c ring with 3px of padding, the selected half a
/// 34.5px lavender pill with 12px semibold lavender ink, the other #e0e0e0.
class LandingSegmented<T> extends StatelessWidget {
  const LandingSegmented({
    required this.tabs,
    required this.selected,
    required this.onSelect,
    this.width = 185,
    this.firstWidth = 88,
    this.label,
    super.key,
  });

  final List<LandingTab<T>> tabs;
  final T selected;
  final ValueChanged<T> onSelect;

  /// The ring's width and the first half's width, as the board sets them.
  final double width;
  final double firstWidth;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      container: true,
      child: Container(
        width: width,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFF1C1C1C)),
        ),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < tabs.length; i++)
              _segment(tabs[i], i == 0 ? SizedBox(width: firstWidth) : null),
          ],
        ),
      ),
    );
  }

  Widget _segment(LandingTab<T> tab, SizedBox? fixed) {
    final bool on = tab.value == selected;
    final Widget pill = LandingPressable(
      onTap: () => onSelect(tab.value),
      selected: on,
      builder: (BuildContext context, bool pressed) => Container(
        height: 34.5,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: on ? LandingSurfaces.lavender : null,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          tab.label,
          style: LandingType.body(
            12,
            weight: on ? FontWeight.w600 : FontWeight.w400,
            height: 1,
            color: on ? LandingColors.lavenderInk : const Color(0xFFE0E0E0),
          ),
        ),
      ),
    );
    return fixed != null
        ? SizedBox(width: fixed.width, child: pill)
        : Expanded(child: pill);
  }
}

/// A plain row the settings boards repeat (LandingProfile "Public profile ·
/// On"): glass, glass line, 20px corners, a 16px semibold label, a quiet
/// value at the right, an optional chevron. The whole row is the button.
class LandingRow extends StatelessWidget {
  const LandingRow({
    required this.label,
    this.value,
    this.valueColor,
    this.onTap,
    this.leading,
    this.subtitle,
    this.chevron = false,
    this.radius = 20,
    super.key,
  });

  final String label;
  final String? value;
  final Color? valueColor;
  final VoidCallback? onTap;
  final Widget? leading;
  final String? subtitle;
  final bool chevron;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      isButton: onTap != null,
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Row(
          children: <Widget>[
            if (leading != null) ...<Widget>[
              leading!,
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: LandingType.body(16, weight: FontWeight.w500),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: LandingType.body(
                        13,
                        height: 1.4,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null) ...<Widget>[
              const SizedBox(width: 12),
              Text(
                value!,
                style: LandingType.body(
                  14,
                  weight: FontWeight.w500,
                  color: valueColor ?? LandingColors.ink62,
                ),
              ),
            ],
            if (chevron) ...<Widget>[
              const SizedBox(width: 8),
              const LandingIcon(
                LandingIcons.chevronRight,
                size: 16,
                color: LandingColors.ink62,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
