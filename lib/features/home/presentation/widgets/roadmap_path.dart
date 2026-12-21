import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/levels_finished.dart';
import '../../domain/roadmap_level.dart';
import '../../domain/roadmap_planets.dart';

/// The roadmap's timeline as a phone draws it (the LandingRoadmap board, the
/// web's `GamifiedRoadmap` below 768px): the days from yesterday to two days
/// ahead, under the head of each planet they fall on, on one line.
///
/// A port of components/automate/roadmap/{PlanetHead,DayRow}.tsx at their
/// phone sizes. The web draws a wider window and hides all but these days
/// below 768px; the app is all phone, so it builds only these.
///
/// A day is a marker, not a control: a day row opens nothing. A planet's head
/// opens the planet's days sheet (LandingRoadmapPlanetDays,
/// `planet_days_sheet.dart`) when [onOpenPlanet] is given.
class RoadmapPath extends StatelessWidget {
  const RoadmapPath({
    required this.levels,
    required this.today,
    this.figures = const <int, LevelsFinishedDay>{},
    this.figuresKnown = false,
    this.onOpenPlanet,
    this.todayKey,
    super.key,
  });

  /// Put on today's row, so the page can tell whether it is in view and
  /// bring it back ("Today", the web's JumpToTodayButton).
  final GlobalKey? todayKey;

  /// Opens the planet's days sheet; null keeps the head a heading.
  final ValueChanged<RoadmapPlanet>? onOpenPlanet;

  /// The journey's days around today, for the rows' subtitles.
  final List<RoadmapLevel> levels;

  /// Today's roadmap day.
  final int today;

  /// How much of each day's levels was finished, by roadmap day.
  final Map<int, LevelsFinishedDay> figures;

  /// The figures were read: a day behind with none has none, and a screen
  /// reader is told so.
  final bool figuresKnown;

  /// The web's `ROADMAP_PHONE_DAYS_BEHIND` / `_AHEAD`.
  static const int daysBehind = 1;
  static const int daysAhead = 2;

  @override
  Widget build(BuildContext context) {
    final int from = math.max(1, today - daysBehind);
    final int to = math.min(roadmapTotalDays, today + daysAhead);
    final Map<int, RoadmapLevel> byDay = <int, RoadmapLevel>{
      for (final RoadmapLevel l in levels) l.id: l,
    };

    // Each planet with a day in the window, in order, with those days.
    final List<(RoadmapPlanet, List<RoadmapLevel>)> segments =
        <(RoadmapPlanet, List<RoadmapLevel>)>[];
    for (int day = from; day <= to; day++) {
      final RoadmapLevel? level = byDay[day];
      if (level == null) continue;
      final RoadmapPlanet planet = planetContextForDay(day).planet;
      if (segments.isNotEmpty && segments.last.$1.key == planet.key) {
        segments.last.$2.add(level);
      } else {
        segments.add((planet, <RoadmapLevel>[level]));
      }
    }

    final ({
      RoadmapPlanet planet,
      double fraction,
      int dayInPlanet,
      int totalDays,
    })
    here = planetContextForDay(today);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int s = 0; s < segments.length; s++) ...<Widget>[
          RoadmapPlanetHead(
            planet: segments[s].$1,
            status: _planetStatus(segments[s].$1, today),
            dayInPlanet: here.dayInPlanet,
            totalDays: here.totalDays,
            fraction: here.fraction,
            connectAbove: s > 0,
            onOpen: onOpenPlanet == null
                ? null
                : () => onOpenPlanet!(segments[s].$1),
          ),
          for (int i = 0; i < segments[s].$2.length; i++)
            _row(segments[s].$2[i], firstShown: i == 0),
        ],
      ],
    );
  }

  Widget _row(RoadmapLevel level, {required bool firstShown}) {
    final RoadmapDayStatus status = switch (roadmapDayStatus(level.id, today)) {
      LevelStatus.completed => RoadmapDayStatus.travelled,
      LevelStatus.active => RoadmapDayStatus.today,
      LevelStatus.locked => RoadmapDayStatus.ahead,
    };
    final ctx = planetContextForDay(level.id);
    final Widget row = RoadmapDayRow(
      day: level.id,
      label: 'Day ${ctx.dayInPlanet} of ${ctx.totalDays} — ${level.subtitle}',
      status: status,
      // Behind today and today only; a day ahead never shows one, whatever
      // the server sent.
      figure: status == RoadmapDayStatus.ahead ? null : figures[level.id],
      noFigureSaid:
          figuresKnown &&
          status == RoadmapDayStatus.travelled &&
          !figures.containsKey(level.id),
      dashedJoint: firstShown,
      lastOnPath: level.id == roadmapTotalDays,
    );
    return status == RoadmapDayStatus.today && todayKey != null
        ? KeyedSubtree(key: todayKey, child: row)
        : row;
  }

  static RoadmapDayStatus _planetStatus(RoadmapPlanet planet, int today) {
    if (today < planet.startDay) return RoadmapDayStatus.ahead;
    if (today > planet.endDay) return RoadmapDayStatus.travelled;
    return RoadmapDayStatus.today;
  }
}

/// Where a day or a planet stands against today.
enum RoadmapDayStatus { travelled, today, ahead }

/// The line's x: half the 60px planet ring (`--rail`).
const double _rail = 30;

/// Where a row's words start (`--indent`).
const double _indent = 72;

/// A planet's head: the orbit ring with its sphere, the name and where the
/// journey is on it ("Day 17 of 30", "Travelled", "Ahead").
class RoadmapPlanetHead extends StatelessWidget {
  const RoadmapPlanetHead({
    required this.planet,
    required this.status,
    required this.dayInPlanet,
    required this.totalDays,
    required this.fraction,
    this.connectAbove = false,
    this.onOpen,
    super.key,
  });

  final RoadmapPlanet planet;
  final RoadmapDayStatus status;

  /// The whole head is one button that opens the planet's days ("See its
  /// days"); null keeps it a heading.
  final VoidCallback? onOpen;

  /// Today's place on TODAY's planet; read only when this is that planet.
  final int dayInPlanet;
  final int totalDays;
  final double fraction;

  /// A planet above it on the path: 20px of dashed line joins them.
  final bool connectAbove;

  @override
  Widget build(BuildContext context) {
    final double arc = switch (status) {
      RoadmapDayStatus.today => fraction,
      RoadmapDayStatus.travelled => 1,
      RoadmapDayStatus.ahead => 0,
    };
    final String where = switch (status) {
      RoadmapDayStatus.today => 'Day $dayInPlanet of $totalDays',
      RoadmapDayStatus.travelled => 'Travelled',
      RoadmapDayStatus.ahead => 'Ahead',
    };

    final Widget head = Row(
      children: <Widget>[
        RoadmapPlanetMark(
          fraction: arc,
          showDot: status != RoadmapDayStatus.ahead,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  planet.name,
                  style: LandingType.display(
                    20,
                    em: -0.03,
                    height: 1.1,
                    color: LandingColors.white,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                where,
                style: LandingType.mono(
                  13,
                  lineHeight: 18,
                  color: LandingColors.ink62,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final Widget shown = onOpen == null
        ? head
        : Semantics(
            button: true,
            header: true,
            label: planet.name,
            hint: 'See its days',
            onTap: onOpen,
            excludeSemantics: true,
            child: LandingPressable(
              isButton: false,
              onTap: onOpen,
              builder: (BuildContext context, bool pressed) =>
                  Opacity(opacity: pressed ? 0.8 : 1, child: head),
            ),
          );
    if (!connectAbove) return shown;
    return Stack(
      children: <Widget>[
        const Positioned(
          left: _rail - 1,
          top: 0,
          height: 20,
          child: _DashedLine(),
        ),
        Padding(padding: const EdgeInsets.only(top: 20), child: shown),
      ],
    );
  }

  /// `radial-gradient(140% 90% at 50% 100%, glow-1 0%, glow-2 22%, glow-3
  /// 42%, glow-4 62%, black 82%)` — an ellipse 1.4 wide by 0.9 tall, centred
  /// on the sphere's foot.
  static const RadialGradient _sphere = RadialGradient(
    center: Alignment.bottomCenter,
    radius: 0.9,
    colors: <Color>[
      LandingColors.nightGlow1,
      LandingColors.nightGlow2,
      LandingColors.nightGlow3,
      LandingColors.nightGlow4,
      LandingColors.black,
    ],
    stops: <double>[0, 0.22, 0.42, 0.62, 0.82],
    transform: _StretchX(140 / 90),
  );
}

/// A planet's 60px mark: the orbit ring (an arc of [fraction] from the top,
/// a lavender dot where it ends) around the night sphere. Shared by the
/// planet head and the planet's days sheet.
class RoadmapPlanetMark extends StatelessWidget {
  const RoadmapPlanetMark({
    required this.fraction,
    this.showDot = true,
    super.key,
  });

  final double fraction;
  final bool showDot;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 60,
      height: 60,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _RingPainter(fraction: fraction, showDot: showDot),
            ),
          ),
          Positioned(
            left: 12,
            top: 12,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RoadmapPlanetHead._sphere,
                border: Border.all(color: LandingColors.hairline),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Stretches a radial gradient sideways about its centre (the bottom middle
/// of the box), so a circle becomes the CSS ellipse.
class _StretchX extends GradientTransform {
  const _StretchX(this.factor);

  final double factor;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final double cx = bounds.center.dx;
    final double cy = bounds.bottom;
    return Matrix4.identity()
      ..translateByDouble(cx, cy, 0, 1)
      ..scaleByDouble(factor, 1, 1, 1)
      ..translateByDouble(-cx, -cy, 0, 1);
  }
}

/// The 60px orbit ring: a glass-line circle, a white arc of [fraction] from
/// the top, clockwise, and a lavender dot where the arc ends.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.fraction, required this.showDot});

  final double fraction;
  final bool showDot;

  static const double _r = 27;
  static const double _dot = 3.5;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double f = fraction.clamp(0.0, 1.0);
    canvas.drawCircle(
      c,
      _r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = LandingColors.glassLine,
    );
    if (f > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: _r),
        -math.pi / 2,
        f * 2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = LandingColors.white,
      );
    }
    if (showDot) {
      final double angle = f * 2 * math.pi;
      final Offset at = Offset(
        c.dx + _r * math.sin(angle),
        c.dy - _r * math.cos(angle),
      );
      canvas
        ..drawCircle(at, _dot, Paint()..color = LandingColors.lavender)
        ..drawCircle(
          at,
          _dot,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = LandingColors.black,
        );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.showDot != showDot;
}

/// One day on the line: "Travelled" with its figure, the lavender Today pill,
/// or a quiet day ahead.
class RoadmapDayRow extends StatelessWidget {
  const RoadmapDayRow({
    required this.day,
    required this.label,
    required this.status,
    this.figure,
    this.noFigureSaid = false,
    this.dashedJoint = false,
    this.lastOnPath = false,
    super.key,
  });

  final int day;

  /// "Day 17 of 30 — " and the day's subtitle.
  final String label;
  final RoadmapDayStatus status;
  final LevelsFinishedDay? figure;

  /// Say "No figure for this day" to a screen reader (a day behind, figures
  /// read, none for it).
  final bool noFigureSaid;

  /// The first day drawn under its planet: the line comes down dashed.
  final bool dashedJoint;

  /// Day 1000: no line below it.
  final bool lastOnPath;

  @override
  Widget build(BuildContext context) {
    final bool isToday = status == RoadmapDayStatus.today;
    final EdgeInsets padding = EdgeInsets.only(
      left: _indent,
      top: _padY,
      bottom: _padY,
    );

    final Widget words = switch (status) {
      RoadmapDayStatus.ahead => Text(
        label,
        style: LandingType.body(15, lineHeight: 22, color: LandingColors.ink55),
      ),
      RoadmapDayStatus.today => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: LandingSurfaces.lavender,
          borderRadius: BorderRadius.circular(20),
        ),
        child: _Words(
          status: 'Today',
          statusColor: LandingColors.lavenderInk,
          label: label,
          labelStyle: LandingType.body(
            15,
            weight: FontWeight.w700,
            lineHeight: 22,
            color: LandingColors.lavenderInk,
          ),
          trailing: figure == null
              ? null
              : LevelsFinishedFigure(figure: figure!, isToday: true),
        ),
      ),
      RoadmapDayStatus.travelled => _Words(
        status: 'Travelled',
        statusColor: LandingColors.ink55,
        label: label,
        labelStyle: LandingType.body(
          15,
          lineHeight: 22,
          color: LandingColors.ink88,
        ),
        trailing: figure != null
            ? LevelsFinishedFigure(figure: figure!, isToday: false)
            : noFigureSaid
            ? Semantics(
                container: true,
                label: 'No figure for this day',
                child: const SizedBox(width: 1, height: 18),
              )
            : null,
      ),
    };

    return Semantics(
      container: true,
      selected: isToday ? true : null,
      child: CustomPaint(
        painter: _LinePainter(
          status: status,
          dashedJoint: dashedJoint,
          lastOnPath: lastOnPath,
        ),
        child: Padding(padding: padding, child: words),
      ),
    );
  }

  double get _padY => switch (status) {
    RoadmapDayStatus.travelled => 8,
    RoadmapDayStatus.today => 6,
    RoadmapDayStatus.ahead => 5,
  };
}

/// The status word with the figure beside it, and the day under both.
class _Words extends StatelessWidget {
  const _Words({
    required this.status,
    required this.statusColor,
    required this.label,
    required this.labelStyle,
    this.trailing,
  });

  final String status;
  final Color statusColor;
  final String label;
  final TextStyle labelStyle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Row(
        children: <Widget>[
          Expanded(
            child: Text(
              status,
              style: LandingType.mono(13, lineHeight: 18, color: statusColor),
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
      const SizedBox(height: 2),
      Text(label, style: labelStyle),
    ],
  );
}

/// The line through a row and its marker on the axis.
///
/// The axis is 39px down a travelled row (the middle of its day line) and
/// half-way down the others. A first row comes down dashed for 22px (half
/// the row for a day ahead) and then solid; a day ahead is dashed alone.
class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.status,
    required this.dashedJoint,
    required this.lastOnPath,
  });

  final RoadmapDayStatus status;
  final bool dashedJoint;
  final bool lastOnPath;

  @override
  void paint(Canvas canvas, Size size) {
    final double axis = status == RoadmapDayStatus.travelled
        ? 39
        : size.height / 2;
    final double dash = status == RoadmapDayStatus.ahead ? axis : 22;
    final Color above = status == RoadmapDayStatus.ahead
        ? LandingColors.ghostLine
        : LandingColors.ink50;
    final Color below = status == RoadmapDayStatus.travelled
        ? LandingColors.ink50
        : LandingColors.ghostLine;

    void solid(double from, double to, Color color) {
      if (to <= from) return;
      canvas.drawRect(
        Rect.fromLTRB(_rail - 1, from, _rail + 1, to),
        Paint()..color = color,
      );
    }

    if (dashedJoint) {
      _paintDashes(canvas, 0, dash);
      if (status != RoadmapDayStatus.ahead) solid(dash, axis, above);
    } else {
      solid(0, axis, above);
    }
    if (!lastOnPath) solid(axis, size.height, below);

    final Offset at = Offset(_rail, axis);
    switch (status) {
      case RoadmapDayStatus.today:
        canvas
          ..drawCircle(at, 11, Paint()..color = LandingColors.black)
          ..drawCircle(
            at,
            10.25,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = LandingColors.lavender,
          )
          ..drawCircle(at, 6, Paint()..color = LandingColors.lavender);
      case RoadmapDayStatus.travelled:
        canvas.drawCircle(at, 5, Paint()..color = LandingColors.white);
      case RoadmapDayStatus.ahead:
        canvas
          ..drawCircle(at, 5, Paint()..color = LandingColors.black)
          ..drawCircle(
            at,
            4.25,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = LandingColors.ink50,
          );
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.status != status ||
      old.dashedJoint != dashedJoint ||
      old.lastOnPath != lastOnPath;
}

/// A 2px dashed ghost line down the rail, from [from] to [to].
void _paintDashes(Canvas canvas, double from, double to) {
  final Paint paint = Paint()..color = LandingColors.ghostLine;
  for (double y = from; y < to; y += _dashOn + _dashOff) {
    canvas.drawRect(
      Rect.fromLTRB(_rail - 1, y, _rail + 1, math.min(y + _dashOn, to)),
      paint,
    );
  }
}

/// A 2px CSS dashed border: dashes three times its width, as long apart.
const double _dashOn = 6;
const double _dashOff = 6;

/// The dashed joint between two planets.
class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(2, 20), painter: _DashPainter());
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(-(_rail - 1), 0);
    _paintDashes(canvas, 0, size.height);
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

/// How much of a day's levels was finished — "3/5 levels · 60%" and a 40px
/// bar. The web's `LevelsFinishedFigure`.
///
/// The words carry it and the bar only repeats them, so a screen reader hears
/// the sentence instead ("3 of 5 levels finished, 60%"). On the Today pill it
/// is in the pill's ink; a finished day is green; a part-finished one white.
class LevelsFinishedFigure extends StatelessWidget {
  const LevelsFinishedFigure({
    required this.figure,
    required this.isToday,
    super.key,
  });

  final LevelsFinishedDay figure;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final ({String short, String spoken}) words = levelsFinishedWords(figure);
    final bool complete = figure.offered > 0 && figure.done >= figure.offered;
    final Color fill = isToday
        ? LandingColors.lavenderInk
        : complete
        ? LandingColors.live
        : LandingColors.ink62;
    final TextStyle style = LandingType.body(
      13,
      weight: isToday || complete ? FontWeight.w700 : FontWeight.w600,
      lineHeight: 18,
      color: isToday
          ? LandingColors.lavenderInk
          : complete
          ? LandingColors.live
          : LandingColors.ink88,
    );
    final double share = (figure.percent / 100).clamp(0.0, 1.0);

    return Semantics(
      container: true,
      label: words.spoken,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(words.short, style: style),
            const SizedBox(width: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                width: 40,
                height: 4,
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: ColoredBox(
                        color: isToday
                            ? LandingColors.lavenderInk.withValues(alpha: 0.2)
                            : LandingColors.dockTile,
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 40 * share,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
