import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';

/// The level chain's geometry, as the Landing-style boards measure it (the
/// web's `components/contest/path/chain.ts`). Pure: positions only.
///
/// At the boards' 390px lane: a 52px disc every 63px down the lane,
/// swinging 66px either side of x 173.5 by the WIND table; a day's first
/// disc 70px under its divider; the week trophy 81px under the last disc;
/// the current disc 46px lower, for the white "Start" bubble over it. A
/// narrower lane scales the sideways step only.
abstract final class ChainLane {
  static const double width = 390;
  static const double centre = 173.5;
  static const double swing = 66;
  static const double pitch = 63;
  static const double disc = 52;
  static const double startRoom = 46;
  static const double todayFirst = 82;
  static const double firstHeader = 44;
  static const double headerHeight = 20;
  static const double headerToFirst = 70;
  static const double lastToHeader = 47;
  static const double trophyGap = 81;
  static const double bottom = 64;
  static const double labelOffset = 64;

  static const double plexaWidth = 92.8;
  static const double plexaHeight = 77.1;
  static const double plexaGap = 18;
  static const double plexaRise = 8.55;
  static const double plexaMinWidth = 56;

  /// How far a label's near edge sits from its disc's centre.
  static const double labelEdge = labelOffset - disc / 2;

  /// The widest a label may be: 168 for a level, 180 for a tile.
  static const double labelCapLevel = 168;
  static const double labelCapTile = 180;
}

/// Which side of its disc a label sits on.
enum LabelSide { left, right }

/// A label goes on the side the chain is NOT swinging towards.
LabelSide labelSide(double wind) => wind > 0 ? LabelSide.left : LabelSide.right;

/// One thing on the chain.
sealed class ChainEntry {
  const ChainEntry(this.key);
  final String key;
}

/// A level: its node, its day and its number in that day.
class ChainLevel extends ChainEntry {
  const ChainLevel({
    required this.node,
    required this.day,
    required this.level,
    required this.current,
  }) : super('');

  final PathNode node;
  final PathDay day;
  final int level;
  final bool current;

  @override
  String get key => node.id;
}

/// The lesson chest after the LAST part of today's lesson.
class ChainChest extends ChainEntry {
  ChainChest({required this.day, required this.open})
    : super('${day.dayKey}:chest');

  final PathDay day;
  final bool open;
}

/// The "Day complete" chest (a `day_reward` node, 1 Dec 2026): a tile like
/// the lesson chest, where the server put it — after the day's levels. Not a
/// level: it takes no number.
class ChainDayChest extends ChainEntry {
  const ChainDayChest({required this.node, required this.day}) : super('');

  final PathNode node;
  final PathDay day;

  @override
  String get key => node.id;
}

/// The week trophy at the lane's end (This week only).
class ChainTrophy extends ChainEntry {
  const ChainTrophy(this.reward) : super('week-trophy');

  final WeekReward? reward;
}

/// One day's entries.
class ChainGroup {
  const ChainGroup({
    required this.day,
    required this.header,
    required this.entries,
  });

  final PathDay day;
  final bool header;
  final List<ChainEntry> entries;
}

/// An entry where it stands.
class PlacedEntry {
  const PlacedEntry({
    required this.entry,
    required this.step,
    required this.wind,
    required this.side,
    required this.cx,
    required this.cy,
    required this.group,
  });

  final ChainEntry entry;
  final int step;
  final double wind;
  final LabelSide side;
  final double cx;
  final double cy;

  /// The day it belongs to (-1 for the trophy).
  final int group;
}

/// A day's divider, where it stands (This week only).
class PlacedHeader {
  const PlacedHeader({required this.day, required this.top});

  final PathDay day;
  final double top;
}

/// One curve between two discs of a day.
class ChainCurve {
  const ChainCurve(this.from, this.to);

  final Offset from;
  final Offset to;
}

/// Where Plexa's still goes beside the current level.
class PlexaPlace {
  const PlexaPlace({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final double left;
  final double top;
  final double width;
  final double height;
}

/// Everything the lane draws, placed.
class ChainLayout {
  const ChainLayout({
    required this.entries,
    required this.headers,
    required this.solid,
    required this.dotted,
    required this.height,
    required this.current,
    required this.plexa,
    required this.todayHeaderTop,
  });

  final List<PlacedEntry> entries;
  final List<PlacedHeader> headers;

  /// The curves behind the frontier (solid) and ahead of it (dotted).
  final List<ChainCurve> solid;
  final List<ChainCurve> dotted;
  final double height;
  final PlacedEntry? current;
  final PlexaPlace? plexa;
  final double? todayHeaderTop;
}

/// The chain's entries for a run of days: each day's nodes, numbered by
/// their place in the day, and the lesson chest after the LAST part of
/// today's lesson.
List<ChainGroup> chainGroups(
  List<PathDay> days, {
  required String? current,
  required bool header,
  required bool Function(PathDay day) chestOpen,
}) => <ChainGroup>[
  for (final PathDay day in days) _groupOf(day, current, header, chestOpen),
];

ChainGroup _groupOf(
  PathDay day,
  String? current,
  bool header,
  bool Function(PathDay day) chestOpen,
) {
  final List<PathNode> parts = lessonPartsOf(day);
  final String? lastPart = parts.isEmpty ? null : parts.last.id;
  final List<ChainEntry> entries = <ChainEntry>[];
  int level = 0;
  for (final PathNode node in day.nodes) {
    if (node.isDayChest) {
      entries.add(ChainDayChest(node: node, day: day));
      continue;
    }
    level++;
    entries.add(
      ChainLevel(
        node: node,
        day: day,
        level: level,
        current: node.id == current,
      ),
    );
    if (day.isToday && node.id == lastPart) {
      entries.add(ChainChest(day: day, open: chestOpen(day)));
    }
  }
  return ChainGroup(day: day, header: header, entries: entries);
}

/// Where everything goes. [width] is the lane's width (390 on the boards);
/// [week] false draws no dividers and starts at the Today view's first disc.
ChainLayout layoutChain(
  List<ChainGroup> groups, {
  required bool week,
  double width = ChainLane.width,
  ChainTrophy? trophy,
}) {
  final double w = width > 0 ? width : ChainLane.width;
  final double scale = w / ChainLane.width;
  double xAt(double wind) =>
      (ChainLane.centre + ChainLane.swing * wind) * scale;

  // Today's first entry sits at WIND 0: offset the winding by 0–3 steps.
  int before = 0;
  int todayFirst = -1;
  for (final ChainGroup g in groups) {
    if (g.day.isToday && g.entries.isNotEmpty) {
      todayFirst = before;
      break;
    }
    before += g.entries.length;
  }
  final int offset = week && todayFirst >= 0
      ? (((-todayFirst % 4) + 4) % 4)
      : 0;

  final List<PlacedEntry> entries = <PlacedEntry>[];
  final List<PlacedHeader> headers = <PlacedHeader>[];
  int step = offset;
  double? prevCy;
  double? todayHeaderTop;

  for (int gi = 0; gi < groups.length; gi++) {
    final ChainGroup g = groups[gi];
    double nextCy;
    if (g.header && week) {
      final double top = prevCy == null
          ? ChainLane.firstHeader
          : prevCy + ChainLane.lastToHeader;
      headers.add(PlacedHeader(day: g.day, top: top));
      if (g.day.isToday) todayHeaderTop = top;
      nextCy = top + ChainLane.headerToFirst;
      if (g.entries.isEmpty) {
        prevCy = top + ChainLane.headerToFirst - ChainLane.pitch;
      }
    } else {
      nextCy = prevCy == null ? ChainLane.todayFirst : prevCy + ChainLane.pitch;
    }
    for (int i = 0; i < g.entries.length; i++) {
      final ChainEntry entry = g.entries[i];
      final bool current = entry is ChainLevel && entry.current;
      final double cy;
      if (i == 0) {
        // The Today view's first disc already has the bubble's room above it.
        cy =
            nextCy +
            (current && !(!week && prevCy == null) ? ChainLane.startRoom : 0);
      } else {
        cy = prevCy! + ChainLane.pitch + (current ? ChainLane.startRoom : 0);
      }
      final double wind = windAt(step);
      entries.add(
        PlacedEntry(
          entry: entry,
          step: step,
          wind: wind,
          side: labelSide(wind),
          cx: xAt(wind),
          cy: cy,
          group: gi,
        ),
      );
      step++;
      prevCy = cy;
    }
  }

  if (trophy != null && prevCy != null) {
    final double wind = windAt(step);
    entries.add(
      PlacedEntry(
        entry: trophy,
        step: step,
        wind: wind,
        side: labelSide(wind),
        cx: xAt(wind),
        cy: prevCy + ChainLane.trophyGap,
        group: -1,
      ),
    );
  }

  // The frontier: the current level, else the end of today.
  final int currentIdx = entries.indexWhere(
    (PlacedEntry p) => p.entry is ChainLevel && (p.entry as ChainLevel).current,
  );
  int frontier = currentIdx;
  if (frontier < 0) {
    for (int i = 0; i < entries.length; i++) {
      final ChainEntry e = entries[i].entry;
      final PathDay? day = switch (e) {
        ChainLevel(:final PathDay day) => day,
        ChainChest(:final PathDay day) => day,
        ChainDayChest(:final PathDay day) => day,
        ChainTrophy() => null,
      };
      if (day != null && day.isToday) frontier = i;
    }
  }

  final List<ChainCurve> solid = <ChainCurve>[];
  final List<ChainCurve> dotted = <ChainCurve>[];
  for (int i = 1; i < entries.length; i++) {
    final PlacedEntry a = entries[i - 1];
    final PlacedEntry b = entries[i];
    // Curves join the discs of one day only: never across a divider, never
    // to the trophy.
    if (a.group != b.group || a.group < 0) continue;
    final ChainCurve c = ChainCurve(Offset(a.cx, a.cy), Offset(b.cx, b.cy));
    (i <= frontier ? solid : dotted).add(c);
  }

  final PlacedEntry? last = entries.isEmpty ? null : entries.last;
  final double height = last == null
      ? 120
      : last.cy + ChainLane.disc / 2 + ChainLane.bottom;
  final PlacedEntry? current = currentIdx >= 0 ? entries[currentIdx] : null;
  return ChainLayout(
    entries: entries,
    headers: headers,
    solid: solid,
    dotted: dotted,
    height: height,
    current: current,
    plexa: current == null ? null : plexaBeside(current, w),
    todayHeaderTop: todayHeaderTop,
  );
}

/// A label's max width where it stands: the boards' cap, or less when the
/// lane's edge is nearer, 4px short of the edge so nothing is clipped — the
/// label wraps instead. Never under 96.
double labelMaxWidth(
  PlacedEntry p,
  double laneWidth, {
  double cap = ChainLane.labelCapLevel,
}) {
  final double room =
      (p.side == LabelSide.right
              ? laneWidth - (p.cx + ChainLane.labelEdge)
              : p.cx - ChainLane.labelEdge)
          .floorToDouble() -
      4;
  return math.max(96, math.min(cap, room));
}

/// Plexa beside the current level, on the side its label is NOT on: 18px
/// from the disc, her middle 8.55px above the disc's. Squeezed when the
/// lane's edge is closer, never under 56px wide.
PlexaPlace? plexaBeside(PlacedEntry p, double laneWidth) {
  const double half = ChainLane.disc / 2;
  double left;
  double w;
  if (p.side == LabelSide.right) {
    final double right = p.cx - half - ChainLane.plexaGap;
    w = math.min(ChainLane.plexaWidth, right);
    left = right - w;
  } else {
    left = p.cx + half + ChainLane.plexaGap;
    w = math.min(ChainLane.plexaWidth, laneWidth - left);
  }
  if (w < ChainLane.plexaMinWidth) return null;
  final double h = w * ChainLane.plexaHeight / ChainLane.plexaWidth;
  return PlexaPlace(
    left: left,
    top: p.cy - ChainLane.plexaRise - h / 2,
    width: w,
    height: h,
  );
}
