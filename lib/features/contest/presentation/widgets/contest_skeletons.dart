import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/contest_words.dart' show windAt;
import 'path/chain.dart';

/// The levels page's loading shapes, in the Landing-style boards' outline
/// (LandingLevelsNav; the web's `contest/skeletons.tsx`): the same discs,
/// labels and cards the page will draw, as kit skeletons — never a spinner,
/// never a made-up figure.
///
/// Each group is one status for a screen reader ([LandingSkeletonGroup]);
/// the pulse stops when motion is not welcome.

/// A disc and its two label lines, where the chain would put them.
class _DiscShape extends StatelessWidget {
  const _DiscShape({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final double wind = windAt(step);
    final bool right = labelSide(wind) == LabelSide.right;
    final Widget label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: right
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: const <Widget>[
        LandingSkeleton(width: 56, height: 12, radius: 999),
        SizedBox(height: 6),
        LandingSkeleton(width: 104, height: 14, radius: 999),
      ],
    );
    return SizedBox(
      width: ChainLane.disc,
      height: ChainLane.disc,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          const LandingSkeleton(
            width: ChainLane.disc,
            height: ChainLane.disc,
            radius: 999,
          ),
          if (right)
            Positioned(
              left: ChainLane.labelOffset,
              top: 0,
              bottom: 0,
              child: Center(child: label),
            )
          else
            Positioned(
              right: ChainLane.labelOffset,
              top: 0,
              bottom: 0,
              child: Center(child: label),
            ),
        ],
      ),
    );
  }
}

/// How many discs Today's outline draws.
const int kSkeletonPathNodes = 7;

/// The days and discs This week's outline draws.
const List<int> _weekGroups = <int>[5, 4];

class _ChainShape extends StatelessWidget {
  const _ChainShape({required this.week});

  final bool week;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double width = c.hasBoundedWidth
            ? (c.maxWidth < ChainLane.width ? c.maxWidth : ChainLane.width)
            : ChainLane.width;
        final double scale = width / ChainLane.width;
        double xAt(int step) =>
            (ChainLane.centre + ChainLane.swing * windAt(step)) * scale;
        final List<Widget> parts = <Widget>[];
        double height;
        if (!week) {
          for (int i = 0; i < kSkeletonPathNodes; i++) {
            parts.add(
              Positioned(
                left: xAt(i) - ChainLane.disc / 2,
                top: ChainLane.todayFirst + i * ChainLane.pitch - 26,
                child: _DiscShape(step: i),
              ),
            );
          }
          height =
              ChainLane.todayFirst +
              (kSkeletonPathNodes - 1) * ChainLane.pitch +
              ChainLane.disc / 2 +
              ChainLane.bottom;
        } else {
          int step = 0;
          double headerTop = ChainLane.firstHeader;
          for (final int count in _weekGroups) {
            parts.add(
              Positioned(
                left: 16,
                right: 16,
                top: headerTop,
                height: ChainLane.headerHeight,
                child: const Row(
                  children: <Widget>[
                    Expanded(
                      child: SizedBox(
                        height: 1,
                        child: ColoredBox(color: LandingColors.hairline),
                      ),
                    ),
                    SizedBox(width: 12),
                    LandingSkeleton(width: 104, height: 12, radius: 999),
                    SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 1,
                        child: ColoredBox(color: LandingColors.hairline),
                      ),
                    ),
                  ],
                ),
              ),
            );
            double cy = headerTop + ChainLane.headerToFirst;
            for (int i = 0; i < count; i++) {
              parts.add(
                Positioned(
                  left: xAt(step) - ChainLane.disc / 2,
                  top: cy - ChainLane.disc / 2,
                  child: _DiscShape(step: step),
                ),
              );
              step++;
              if (i < count - 1) cy += ChainLane.pitch;
            }
            headerTop = cy + ChainLane.lastToHeader;
          }
          height = headerTop + 40;
        }
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(clipBehavior: Clip.none, children: parts),
          ),
        );
      },
    );
  }
}

/// This week's chain, in outline.
class PathSkeleton extends StatelessWidget {
  const PathSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const LandingSkeletonGroup(
    label: 'Loading this week',
    child: ClipRect(
      child: OverflowBox(
        alignment: Alignment.topCenter,
        maxHeight: double.infinity,
        child: _ChainShape(week: true),
      ),
    ),
  );
}

/// Today's chain, in outline, with the board's caption under it.
class TodaySkeleton extends StatelessWidget {
  const TodaySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final Widget caption = Text(
      'Loading today’s levels',
      textAlign: TextAlign.center,
      style: LandingType.mono(13, color: LandingColors.ink62),
    );
    return LandingSkeletonGroup(
      label: 'Loading today’s levels',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          // Given a height (the page's centre), the chain is cut at it,
          // as the live chain scrolls inside it; unbounded, it is drawn whole.
          if (!c.hasBoundedHeight) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const _ChainShape(week: false),
                const SizedBox(height: 8),
                caption,
              ],
            );
          }
          return Column(
            children: <Widget>[
              const Expanded(
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: double.infinity,
                    child: _ChainShape(week: false),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              caption,
            ],
          );
        },
      ),
    );
  }
}

/// The running page in outline: the headline, the two tabs and today's
/// chain; then the figures, the consistency card, the week trophy and the
/// rail's cards.
class ContestDashboardSkeleton extends StatelessWidget {
  const ContestDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget panel(Widget child, {EdgeInsets? padding}) => Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: LandingColors.hairline),
      ),
      child: child,
    );
    return LandingSkeletonGroup(
      label: 'Loading your levels',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const FractionallySizedBox(
            widthFactor: 0.78,
            child: LandingSkeleton(height: 37, radius: 14),
          ),
          const SizedBox(height: 33.5),
          const LandingSkeleton(width: 270, height: 42.5, radius: 999),
          const SizedBox(height: 1.5),
          const SizedBox(
            height: 520,
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: double.infinity,
                child: _ChainShape(week: false),
              ),
            ),
          ),
          const SizedBox(height: 32),
          panel(
            Row(
              children: <Widget>[
                for (int i = 0; i < 3; i++)
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        LandingSkeleton(width: 56, height: 26, radius: 999),
                        SizedBox(height: 8),
                        FractionallySizedBox(
                          widthFactor: 0.8,
                          child: LandingSkeleton(height: 12, radius: 999),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          ),
          const SizedBox(height: 12),
          panel(
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                LandingSkeleton(width: 180, height: 14, radius: 999),
                SizedBox(height: 12),
                LandingSkeleton(width: 110, height: 44, radius: 12),
                SizedBox(height: 12),
                LandingSkeleton(height: 34, radius: 8),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const LandingSkeleton(height: 88, radius: 32),
          const SizedBox(height: 12),
          panel(const RailRowsShape(rows: 3)),
          const SizedBox(height: 12),
          panel(const RailRowsShape(rows: 3)),
        ],
      ),
    );
  }
}

/// A board's rows in outline: place, face, name and XP.
class BoardRowsSkeleton extends StatelessWidget {
  const BoardRowsSkeleton({required this.rows, required this.label, super.key});

  final int rows;
  final String label;

  @override
  Widget build(BuildContext context) {
    return LandingSkeletonGroup(
      label: label,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < rows; i++)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: <Widget>[
                  LandingSkeleton(width: 20, height: 12, radius: 999),
                  SizedBox(width: 12),
                  LandingSkeleton(width: 28, height: 28, radius: 999),
                  SizedBox(width: 12),
                  Expanded(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.7,
                      child: LandingSkeleton(height: 12, radius: 999),
                    ),
                  ),
                  SizedBox(width: 12),
                  LandingSkeleton(width: 56, height: 12, radius: 999),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A rail card's rows in outline: an icon tile, a line and a bar.
class RailRowsShape extends StatelessWidget {
  const RailRowsShape({this.rows = 3, super.key});

  final int rows;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      for (int i = 0; i < rows; i++)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: <Widget>[
              LandingSkeleton(width: 38, height: 38, radius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    FractionallySizedBox(
                      widthFactor: 0.6,
                      child: LandingSkeleton(height: 12, radius: 999),
                    ),
                    SizedBox(height: 8),
                    LandingSkeleton(height: 14, radius: 999),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// A rail card's rows in outline, as one status.
class RailRowsSkeleton extends StatelessWidget {
  const RailRowsSkeleton({required this.label, this.rows = 3, super.key});

  final String label;
  final int rows;

  @override
  Widget build(BuildContext context) => LandingSkeletonGroup(
    label: label,
    child: RailRowsShape(rows: rows),
  );
}
