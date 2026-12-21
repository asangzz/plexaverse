/// The lesson player's own pieces, in the Landing style — a port of the
/// web's `components/contest/player/lessonUi.tsx` (the LandingLesson
/// boards).
///
/// One place for the frame every lesson screen shares, the 44px glass ✕, the
/// one white 54px pill a screen has, the quiet underlined link, the chips,
/// the clock line and the paused card — so the question, the part's start,
/// the checkpoint, the score and the states read as one player.
///
/// Private to the lesson: the path's own widgets keep theirs.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/router/zave_routes.dart';
import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../application/contest_controllers.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';

// ── Words ──────────────────────────────────────────────────────────────────

/// "1", "1 and 2", "1, 2 and 3".
String andList(List<Object> items) {
  final List<String> s = items.map((Object o) => '$o').toList();
  if (s.length <= 1) return s.isEmpty ? '' : s.first;
  return '${s.sublist(0, s.length - 1).join(', ')} and ${s.last}';
}

/// "both", "all 3" — "Finish all 3 parts".
String allOf(int n) => n == 2 ? 'both' : 'all ${formatCount(n)}';

const List<String> _small = <String>[
  'Zero',
  'One',
  'Two',
  'Three',
  'Four',
  'Five',
  'Six',
  'Seven',
  'Eight',
  'Nine',
  'Ten',
];

/// "Two", "Three" … at the start of a sentence; digits from 11 up.
String capitalNumber(int n) =>
    n >= 0 && n < _small.length ? _small[n] : formatCount(n);

/// The round's day end. The app's lesson read carries no time zone, so the
/// screens say it as the web does without one.
const String kByDayEnd = 'before the day ends';
const String kUntilDayEnd = 'until the day ends';

// ── Glyphs the boards draw ───────────────────────────────────────────────────

/// The board's ✕: 18px, stroke 2.
const LandingGlyph kLessonClose = LandingGlyph(
  '<path d="M6 6l12 12M18 6 6 18"/>',
);

/// The red cross on a wrong pick: stroke 2.2.
const LandingGlyph kLessonCross = LandingGlyph(
  '<path d="M7 7l10 10M17 7 7 17"/>',
  stroke: 2.2,
);

const LandingGlyph _pause = LandingGlyph(
  '<circle cx="12" cy="12" r="9"/><path d="M10 9v6M14 9v6"/>',
);

// ── The frame ────────────────────────────────────────────────────────────────

/// One lesson screen: the black ground, the boards' 640px column, a header
/// that scrolls with the page, the screen's content, its [end] held to the
/// bottom of a short screen, and an optional [foot] pinned outside the
/// scroll (the web's sticky foot).
class LessonFrame extends StatelessWidget {
  const LessonFrame({
    required this.header,
    required this.content,
    this.end = const <Widget>[],
    this.foot,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 20),
    this.gap = 14,
    this.controller,
    super.key,
  });

  final Widget header;
  final List<Widget> content;

  /// Under the content, pushed to the foot of a short screen.
  final List<Widget> end;
  final Widget? foot;
  final EdgeInsets padding;
  final double gap;
  final ScrollController? controller;

  static List<Widget> _spaced(List<Widget> list, double gap) => <Widget>[
    for (int i = 0; i < list.length; i++) ...<Widget>[
      if (i > 0) SizedBox(height: gap),
      list[i],
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: LandingColors.black,
      child: SafeArea(
        bottom: foot == null,
        child: Column(
          children: <Widget>[
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) =>
                    SingleChildScrollView(
                      controller: controller,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 640,
                            minHeight: box.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  header,
                                  Padding(
                                    padding: padding.copyWith(
                                      bottom: end.isEmpty ? padding.bottom : 0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: _spaced(content, gap),
                                    ),
                                  ),
                                ],
                              ),
                              if (end.isNotEmpty)
                                Padding(
                                  padding: padding.copyWith(top: gap),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: _spaced(end, gap),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ),
            ),
            if (foot != null)
              SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: foot,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The 44px glass ✕ every lesson screen opens with.
class LessonCloseButton extends StatelessWidget {
  const LessonCloseButton({
    required this.onPressed,
    this.label = 'Close the lesson and go back to today’s levels',
    super.key,
  });

  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onPressed,
      semanticLabel: label,
      builder: (BuildContext context, bool pressed) => Container(
        width: LandingSize.hit,
        height: LandingSize.hit,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: const LandingIcon(kLessonClose, size: 18),
      ),
    );
  }
}

/// The header of a screen that is not a question: ✕ and a mono label.
class LessonPlainHeader extends StatelessWidget {
  const LessonPlainHeader({
    required this.label,
    required this.onClose,
    super.key,
  });

  final String label;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: <Widget>[
          LessonCloseButton(
            onPressed: onClose,
            label: 'Close and go back to today’s levels',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
          ),
        ],
      ),
    );
  }
}

/// The screen's one white pill: 54px, the width of the column.
class LessonWhitePill extends StatelessWidget {
  const LessonWhitePill({
    required this.label,
    required this.onPressed,
    this.busy = false,
    super.key,
  });

  final String label;

  /// Null: drawn disabled — white at 9%, its word at 50%.
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    final Color ink = enabled ? LandingColors.lavenderInk : LandingColors.ink50;
    return LandingPressable(
      onTap: enabled ? onPressed : null,
      enabled: enabled,
      builder: (BuildContext context, bool pressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? LandingColors.white : LandingColors.dockTile,
          borderRadius: BorderRadius.circular(999),
          boxShadow: enabled && pressed ? LandingSurfaces.primaryGlow : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (busy) ...<Widget>[
              SizedBox.square(
                dimension: 15,
                child: CircularProgressIndicator(strokeWidth: 2, color: ink),
              ),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: LandingType.body(
                  16,
                  weight: FontWeight.w700,
                  height: 1.3,
                  color: ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A quiet underlined link at the 44px floor: "Skip this part", "Back to
/// today".
class LessonQuietLink extends StatelessWidget {
  const LessonQuietLink({
    required this.label,
    required this.onTap,
    this.size = 15,
    this.center = false,
    this.color = LandingColors.ink62,
    this.weight = FontWeight.w400,
    super.key,
  });

  final String label;

  /// Null: drawn at 60%, and does nothing.
  final VoidCallback? onTap;
  final double size;
  final bool center;
  final Color color;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final Widget link = LandingPressable(
      onTap: onTap,
      enabled: onTap != null,
      builder: (BuildContext context, bool pressed) => Opacity(
        opacity: onTap == null ? 0.6 : 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Align(
              alignment: Alignment.center,
              widthFactor: 1,
              child: Text(
                label,
                textAlign: center ? TextAlign.center : TextAlign.start,
                style:
                    LandingType.body(
                      size,
                      weight: weight,
                      height: 1.3,
                      color: pressed ? LandingColors.white : color,
                    ).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: pressed ? LandingColors.white : color,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
    return center ? Center(child: link) : link;
  }
}

/// "Back to today", under a screen's white pill.
class LessonBackToToday extends StatelessWidget {
  const LessonBackToToday({super.key});

  @override
  Widget build(BuildContext context) => LessonQuietLink(
    label: 'Back to today',
    center: true,
    onTap: () => context.go(ZaveRoutes.contest),
  );
}

/// A mono chip: "For your work", "Missed", "Your answer".
class LessonChip extends StatelessWidget {
  const LessonChip(this.label, {this.onLavender = false, super.key});

  final String label;

  /// On a lavender row: ink on a 10% ink wash, no edge.
  final bool onLavender;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: onLavender ? const Color(0x1A0B0830) : LandingColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: onLavender ? null : Border.all(color: LandingColors.glassLine),
      ),
      child: Text(
        label,
        style: LandingType.mono(
          12,
          height: 1.4,
          color: onLavender ? LandingColors.lavenderInk : LandingColors.ink88,
        ),
      ),
    );
  }
}

/// The clock and a line beside it: when the part closes.
class LessonClockLine extends StatelessWidget {
  const LessonClockLine(this.text, {this.size = 13, super.key});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: LandingIcon(
            LandingIcons.clock,
            size: 18,
            color: LandingColors.ink62,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: LandingType.body(
              size,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
        ),
      ],
    );
  }
}

/// The board's red alert, beside a failure's title.
class LessonAlertGlyph extends StatelessWidget {
  const LessonAlertGlyph({super.key});

  @override
  Widget build(BuildContext context) =>
      const LandingIcon(LandingIcons.alert, size: 22, color: LandingColors.red);
}

/// What paused scoring means, while answering and after.
const (String, String) kPausedDuring = (
  'Scoring is paused',
  'These answers are not counted for XP or days in a row. Lessons stay open, and a plan restarts both from the day it starts.',
);
const (String, String) kPausedAfter = (
  'Not counted: scoring is paused',
  'No XP and no day in a row for today’s answers.',
);

/// The glass card that says scoring is paused, with the way to the plans.
class LessonPausedCard extends StatelessWidget {
  const LessonPausedCard(this.words, {this.plans = true, super.key});

  final (String, String) words;

  /// Offer "See plans" — only while scoring is still paused.
  final bool plans;

  @override
  Widget build(BuildContext context) {
    final (String title, String line) = words;
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: LandingIcon(_pause, size: 20, color: LandingColors.xp),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: LandingType.body(
                      16,
                      weight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  line,
                  style: LandingType.body(
                    14,
                    height: 1.6,
                    color: LandingColors.ink88,
                  ),
                ),
                if (!plans) const SizedBox(height: 10),
                if (plans)
                  LessonQuietLink(
                    label: 'See plans',
                    color: LandingColors.lavender,
                    weight: FontWeight.w700,
                    onTap: () => context.push(ZaveRoutes.pricing),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Today's path, as the lesson reads it ─────────────────────────────────────

/// Today's levels as the path numbers them — the day chest is not a level.
List<PathNode> todayLevels(ContestPath? path) => <PathNode>[
  for (final PathNode n in path?.today?.nodes ?? const <PathNode>[])
    if (!n.isDayChest) n,
];

/// "Level n of `of`" for today's lesson part [part] (1-based), or null
/// without the path. The web's `lessonPartLevel`.
({int n, int of})? lessonPartLevel(ContestPath? path, int part) {
  final List<PathNode> levels = todayLevels(path);
  for (int i = 0; i < levels.length; i++) {
    final PathNode node = levels[i];
    if (node.kind != PathNodeKind.lesson) continue;
    final NodePart? p = node.part;
    if (p != null ? p.index == part : part == 1) {
      return (n: i + 1, of: levels.length);
    }
  }
  return null;
}

/// The next open level, labelled as the boards label it: "Next: Level 6 ·
/// Comment on a top voice" — or "Back to today" when nothing else is open.
/// The web's `useNextLevelLabel`.
NextLevel lessonNextLevel(ContestPath? path) {
  final NextLevel next = nextOpenLevel(path, PathNodeKind.lesson);
  if (next.isBackToPath) {
    return NextLevel(route: next.route, label: 'Back to today');
  }
  final List<PathNode> levels = todayLevels(path);
  for (int i = 0; i < levels.length; i++) {
    final PathNode node = levels[i];
    if (contestLevelRoute(node) != next.route) continue;
    return NextLevel(
      route: next.route,
      label: 'Next: Level ${i + 1} · ${levelName(node)}',
    );
  }
  return next;
}

/// The white pill to the next open level, or "Back to today" when nothing
/// else is open — with "Back to today" under it when it leads on.
class LessonNextFoot extends ConsumerWidget {
  const LessonNextFoot({this.action, super.key});

  /// Said instead of the next level (the not-joined screen's "Open your
  /// levels").
  final NextLevel? action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NextLevel next =
        action ?? lessonNextLevel(ref.watch(contestPathProvider).value);
    final bool leadsOn = action != null || !next.isBackToPath;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        LessonWhitePill(
          label: next.label,
          onPressed: () => context.go(next.route),
        ),
        if (leadsOn) ...<Widget>[
          const SizedBox(height: 6),
          const LessonBackToToday(),
        ],
      ],
    );
  }
}
