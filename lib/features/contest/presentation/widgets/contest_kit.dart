/// The levels' shared vocabulary, in the Landing style the boards draw —
/// the pieces every level screen is built from (the web's
/// `components/contest/ui.tsx`, which now reads the Landing kit).
///
/// The rules it keeps:
///   • Ground — true black (`LandingColors.black`).
///   • Depth — the glass fill step, never a shadow.
///   • Accent — ONE solid white pill per screen. Everything else is a ghost.
///   • Colour — only names a status. Gold is XP and "waiting on you".
///
/// The class names predate the port and are kept: the level pages import
/// them.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/contest_controllers.dart';
import '../../domain/contest_repository.dart';
import '../../domain/contest_words.dart';

/// The levels' colours: the Landing kit's tokens under the names the level
/// screens already use.
abstract final class ContestColors {
  /// "Live", "On": the kit's green.
  static const Color green = LandingColors.live;

  /// A done line's text.
  static const Color mint = Color(0xFF6EE7B7);

  /// XP and "waiting on you": the kit's gold.
  static const Color amber = LandingColors.xp;

  /// The accent: the kit's lavender.
  static const Color peri = LandingColors.lavender;

  /// Text on a white or lavender fill.
  static const Color ink = LandingColors.lavenderInk;

  /// A wrong answer's dot, and its words.
  static const Color wrongDot = LandingColors.red;
  static const Color wrongText = Color(0xFFFF9592);

  /// The streak's flame.
  static const Color flame = Color(0xFFFF9F5C);

  /// The ground: true black, top to foot (the boards have no wash).
  static const Color groundTop = LandingColors.black;
  static const Color groundFoot = LandingColors.black;
  static const Color groundGlow = LandingColors.black;

  /// A level's fills, by kind: the lesson's lavender, LinkedIn's blue, the
  /// Planner's green, and the dark slab of a level with nothing to do.
  static const Color lesson = LandingColors.lavender;
  static const Color linkedIn = Color(0xFF0A66C2);
  static const Color plan = Color(0xFF0F8A63);
  static const Color slab = Color(0xFF141414);
}

/// The contest's type, where it differs from the app's.
abstract final class ContestType {
  /// A mono label above a title. [ContestKicker] sets it in capitals.
  static TextStyle get kicker =>
      LandingType.mono(13, weight: FontWeight.w500, color: LandingColors.ink62);

  /// A page's one title.
  static TextStyle get pageTitle => LandingType.pageTitle;

  /// A section's heading: the kit's mono card title.
  static TextStyle get sectionTitle =>
      LandingType.mono(22, weight: FontWeight.w500, height: 1.15, em: -0.01);

  /// A card's own heading, one step under a section title.
  static TextStyle get cardTitle =>
      LandingType.mono(18, weight: FontWeight.w500, height: 1.2, em: -0.01);

  /// The line under a page title.
  static TextStyle get lead =>
      LandingType.body(17, height: 1.7, color: LandingColors.ink62);

  /// Small print: dates, counts, notes.
  static TextStyle get meta => LandingType.body(14, color: LandingColors.ink55);

  /// Running text on a card: 16 / 1.5, white at 88%.
  static TextStyle get body =>
      LandingType.body(16, height: 1.5, color: LandingColors.ink88);

  /// A short label: 15, semibold, white.
  static TextStyle get label => LandingType.body(15, weight: FontWeight.w600);

  /// Small supporting text: 13, white at 55%.
  static TextStyle get caption =>
      LandingType.body(13, weight: FontWeight.w500, color: LandingColors.ink55);
}

/// The levels' ground: true black, the boards' (`LandingColors.black`).
class ContestGround extends StatelessWidget {
  const ContestGround({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: LandingColors.black, child: child);
}

/// A panel at rest: the kit's glass card.
class ContestPanel extends StatelessWidget {
  const ContestPanel({required this.child, this.padding, super.key});

  final Widget child;

  /// 20 on every side unless a screen says otherwise.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 24,
    padding: padding ?? const EdgeInsets.all(20),
    child: child,
  );
}

/// A tile inside a panel: the nested radius.
class ContestTile extends StatelessWidget {
  const ContestTile({required this.child, this.padding, super.key});

  final Widget child;

  /// 16 on every side unless a screen says otherwise.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: LandingSize.fieldRadius,
    padding: padding ?? const EdgeInsets.all(16),
    child: child,
  );
}

/// What a status dot says. Colour is never the only signal: every dot
/// carries its word.
enum ContestTone {
  /// Open, running, done.
  live,

  /// Waiting on the learner or on a review.
  waiting,

  /// Nothing to do, or not yet.
  idle,

  /// A wrong answer, a refusal.
  wrong,
}

/// A coloured dot with its word.
class ContestDot extends StatelessWidget {
  const ContestDot({required this.tone, required this.label, super.key});

  final ContestTone tone;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (Color dot, Color text) = switch (tone) {
      ContestTone.live => (ContestColors.green, ContestColors.mint),
      ContestTone.waiting => (ContestColors.amber, ContestColors.amber),
      ContestTone.idle => (LandingColors.ink45, LandingColors.ink62),
      ContestTone.wrong => (ContestColors.wrongDot, ContestColors.wrongText),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(label, style: LandingType.body(14, color: text)),
        ),
      ],
    );
  }
}

/// A label above a title, in capitals (the level screens' kicker).
class ContestKicker extends StatelessWidget {
  const ContestKicker(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: ContestType.kicker);
}

/// "+52 XP" in the XP gold, said whole to a screen reader.
class XpTag extends StatelessWidget {
  const XpTag({required this.points, this.size = 15, super.key});

  final int points;

  /// The figure's size; the icon follows it.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: contestXp(points),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(AppIcons.bolt, size: size + 1, color: ContestColors.amber),
          const SizedBox(width: 6),
          Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(text: '${signed(points)} '),
                const TextSpan(
                  text: 'XP',
                  style: TextStyle(color: LandingColors.ink50),
                ),
              ],
            ),
            style: LandingType.display(size, color: ContestColors.amber)
                .copyWith(
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
          ),
        ],
      ),
    );
  }
}

/// The screen's one primary action: the kit's white pill.
class ContestPrimaryPill extends StatelessWidget {
  const ContestPrimaryPill({
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.busy = false,
    this.expand = false,
    super.key,
  });

  final String label;

  /// Null disables it.
  final VoidCallback? onPressed;
  final IconData? leading;
  final IconData? trailing;

  /// Sending: a spinner in place of the label, and no second press.
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) => _Pill(
    label: label,
    onPressed: onPressed,
    leading: leading,
    trailing: trailing,
    busy: busy,
    expand: expand,
    primary: true,
  );
}

/// Everything that is not the one primary action: the kit's glass pill.
class ContestGhostPill extends StatelessWidget {
  const ContestGhostPill({
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.busy = false,
    this.expand = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leading;
  final IconData? trailing;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) => _Pill(
    label: label,
    onPressed: onPressed,
    leading: leading,
    trailing: trailing,
    busy: busy,
    expand: expand,
    primary: false,
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.onPressed,
    required this.busy,
    required this.expand,
    required this.primary,
    this.leading,
    this.trailing,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leading;
  final IconData? trailing;
  final bool busy;
  final bool expand;
  final bool primary;

  bool get _enabled => onPressed != null && !busy;

  @override
  Widget build(BuildContext context) {
    final Color foreground = primary
        ? LandingColors.lavenderInk
        : LandingColors.white;
    final TextStyle style = LandingType.display(
      primary ? 16 : 15,
      weight: FontWeight.w700,
      color: foreground,
    );
    final double iconSize = (style.fontSize ?? 16) + 2;
    Widget content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (leading != null) ...<Widget>[
          Icon(leading, size: iconSize, color: foreground),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            style: style,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 8),
          Icon(trailing, size: iconSize, color: foreground),
        ],
      ],
    );
    if (busy) {
      // The label stays, invisible, so the pill does not collapse to its
      // spinner under the finger that pressed it.
      content = Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Opacity(opacity: 0, child: content),
          SizedBox.square(
            dimension: iconSize,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          ),
        ],
      );
    }
    return Semantics(
      button: true,
      enabled: _enabled,
      label: label,
      excludeSemantics: true,
      child: LandingPressable(
        onTap: _enabled ? onPressed : null,
        isButton: false,
        builder: (BuildContext context, bool pressed) => Opacity(
          opacity: onPressed == null ? 0.5 : 1,
          child: Container(
            width: expand ? double.infinity : null,
            constraints: const BoxConstraints(minHeight: LandingSize.hit),
            padding: primary
                ? const EdgeInsets.symmetric(horizontal: 28, vertical: 12)
                : const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: primary
                  ? LandingColors.white
                  : (pressed ? LandingColors.ghostHover : LandingColors.glass),
              borderRadius: BorderRadius.circular(999),
              border: primary
                  ? null
                  : Border.all(color: LandingColors.ghostLine),
              boxShadow: primary && pressed
                  ? LandingSurfaces.primaryGlow
                  : null,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// An inline link: white, underlined, 44px tall.
class _TextLink extends StatelessWidget {
  const _TextLink({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 15, color: LandingColors.white),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  style: LandingType.body(15, weight: FontWeight.w600).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: const Color(0x66FFFFFF),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A quiet text action inside a card ("Skip this part"): no pill, but a
/// full 44px target.
class ContestTextLink extends StatelessWidget {
  const ContestTextLink({
    required this.label,
    required this.onTap,
    this.fontSize = 14,
    this.colour = ContestColors.peri,
    this.textAlign = TextAlign.start,
    super.key,
  });

  final String label;

  /// Null disables it (while its action is being sent).
  final VoidCallback? onTap;
  final double fontSize;
  final Color colour;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(
              widthFactor: 1,
              child: Opacity(
                opacity: enabled ? 1 : 0.6,
                child: Text(
                  label,
                  textAlign: textAlign,
                  style: LandingType.body(
                    fontSize,
                    weight: FontWeight.w600,
                    color: colour,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Back to your levels" — every level's way home. The web's `BackToPath`.
class BackToPath extends StatelessWidget {
  const BackToPath({super.key});

  @override
  Widget build(BuildContext context) => _TextLink(
    label: 'Back to your levels',
    icon: AppIcons.back,
    onTap: () => context.go(ZaveRoutes.contest),
  );
}

/// What a locked level shows in place of its form: which level comes first,
/// and the way back. The web's `LockedNotice`.
///
/// [detail] is the path node's own line, "Unlocks after Lesson part 3 of 3"
/// — read from `todayLockProvider`, never composed here.
class LockedNotice extends StatelessWidget {
  const LockedNotice({required this.detail, super.key});

  final String detail;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: ContestPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const ContestDot(tone: ContestTone.idle, label: 'Not open yet'),
            const SizedBox(height: 8),
            Text(
              '$detail. Levels open one after another — finish or skip it first.',
              style: LandingType.body(
                15,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            ),
            const SizedBox(height: 4),
            _TextLink(
              label: 'Back to the path',
              onTap: () => context.go(ZaveRoutes.contest),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where a finished level sends the learner: "Next: Comment on a top voice
/// →", the next open level on today's path, or "Back to the path" when nothing else is
/// open today. The web's `NextLevelButton` — the screen's one white pill.
class NextLevelPill extends ConsumerWidget {
  const NextLevelPill({required this.from, this.expand = false, super.key});

  /// The kind of the level just finished. While the path still shows it as
  /// the current one, the pill leads back to the path.
  final PathNodeKind from;
  final bool expand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NextLevel next = nextOpenLevel(
      ref.watch(contestPathProvider).value,
      from,
    );
    return ContestPrimaryPill(
      label: next.label,
      trailing: AppIcons.forward,
      expand: expand,
      onPressed: () => context.go(next.route),
    );
  }
}

/// The glyph a level kind is drawn with, the same on its node, its card and
/// its task's header: the lesson a star, LinkedIn's levels by what they ask
/// for, the week's plan a sparkle.
IconData contestKindIcon(PathNodeKind kind) => switch (kind) {
  PathNodeKind.lesson => AppIcons.star,
  PathNodeKind.connectLeaders => AppIcons.linkedInIn,
  PathNodeKind.comment => AppIcons.comment,
  PathNodeKind.feedComments => AppIcons.forum,
  PathNodeKind.weeklyInvites => AppIcons.camera,
  PathNodeKind.planWeek => AppIcons.sparkle,
  PathNodeKind.article => AppIcons.article,
  PathNodeKind.video => AppIcons.play,
  PathNodeKind.followWinners => AppIcons.personAdd,
  PathNodeKind.dayReward => AppIcons.star,
  PathNodeKind.stories => AppIcons.article,
  PathNodeKind.steal => AppIcons.sparkle,
  PathNodeKind.numbersImport => AppIcons.star,
  PathNodeKind.firstComment => AppIcons.comment,
  PathNodeKind.profile => AppIcons.personAdd,
  PathNodeKind.unknown => AppIcons.lock,
};
