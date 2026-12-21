import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/roadmap_days_controller.dart';
import '../../domain/home_repository.dart';
import '../../domain/roadmap_planets.dart';
import 'roadmap_path.dart';

/// "Mercury's days" — what the learner did on each day of a planet
/// (LandingRoadmapPlanetDays; the web's `PlanetDaysSheet`). Opened from the
/// planet's head on the roadmap; a record, never a to-do list: a day opens
/// nothing, days ahead stay blank.
///
/// A black sheet 64px from the top, its top corners 28px, a handle, the
/// planet's ring, name and range, Close; a table of the days — date and
/// journey day, the levels figure (green with its bar when complete) and what
/// else the day holds — with today the lavender pill; "Show earlier days" at
/// the foot. Newest first.
class PlanetDaysSheet extends ConsumerWidget {
  const PlanetDaysSheet({required this.planet, super.key});

  final RoadmapPlanet planet;

  /// Opens the sheet over the roadmap.
  static Future<void> show(BuildContext context, RoadmapPlanet planet) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: false,
      backgroundColor: const Color(0x00000000),
      barrierColor: const Color(0xB8000000),
      builder: (BuildContext context) => PlanetDaysSheet(planet: planet),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<RoadmapDaysState> async = ref.watch(
      roadmapDaysControllerProvider,
    );
    final RoadmapDaysState? shown = async.value;
    final RoadmapDays? data = shown?.days;
    final int today = data?.today ?? 0;
    final List<RoadmapDayRecord> days =
        (data?.days ?? const <RoadmapDayRecord>[])
            .where(
              (RoadmapDayRecord d) =>
                  d.day >= planet.startDay && d.day <= planet.endDay,
            )
            .toList()
          ..sort(
            (RoadmapDayRecord a, RoadmapDayRecord b) => b.day.compareTo(a.day),
          );
    final int oldest = (data?.days.isNotEmpty ?? false)
        ? data!.days.map((RoadmapDayRecord d) => d.day).reduce(math.min)
        : 1;
    final bool loadingMore = shown?.loadingMore ?? false;
    final bool moreFailed = shown?.moreFailed ?? false;
    final bool canShowEarlier =
        data != null &&
        (moreFailed || shown!.behind < roadmapDaysSheetMaxBehind) &&
        oldest > planet.startDay &&
        oldest > 1;
    final double fraction = today == 0
        ? 0
        : ((today - planet.startDay + 1) /
                  (planet.endDay - planet.startDay + 1))
              .clamp(0.0, 1.0);
    final String caption = days.isEmpty
        ? ''
        : daysRangeCaption(days.last.day, days.first.day);
    final String phase = phaseForDay(planet.startDay).name;
    final double height = MediaQuery.sizeOf(context).height - 64;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    final Widget body;
    if (async.isLoading && shown == null) {
      body = LandingSkeletonGroup(
        label: 'Loading ${planet.name}’s days',
        child: Column(
          children: <Widget>[
            for (int i = 0; i < 5; i++)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: LandingSkeleton(height: 44),
              ),
          ],
        ),
      );
    } else if (async.hasError && shown == null) {
      body = Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Couldn’t load ${planet.name}’s days.',
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink88,
              ),
            ),
            const SizedBox(height: 12),
            GhostButton(
              label: 'Try again',
              onPressed: () =>
                  ref.read(roadmapDaysControllerProvider.notifier).retry(),
            ),
          ],
        ),
      );
    } else if (days.isEmpty) {
      body = Text(
        'No days on ${planet.name} yet.',
        style: LandingType.body(15, height: 1.6, color: LandingColors.ink62),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              caption,
              style: LandingType.mono(
                13,
                lineHeight: 18,
                color: LandingColors.ink62,
              ),
            ),
          ),
          const _HeaderRow(),
          for (final RoadmapDayRecord d in days)
            d.day == today
                ? _TodayRow(d: d)
                : _DayRow(d: d, ahead: d.day > today),
          if (moreFailed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'Couldn’t load earlier days. Your days above are still here.',
                  style: LandingType.body(14, height: 1.5),
                ),
              ),
            ),
        ],
      );
    }

    return Container(
      height: height,
      margin: const EdgeInsets.only(top: 64),
      decoration: const BoxDecoration(
        color: LandingColors.black,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: LandingColors.glassLine),
          left: BorderSide(color: LandingColors.glassLine),
          right: BorderSide(color: LandingColors.glassLine),
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + bottomInset),
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: '${planet.name}’s days',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: LandingColors.ghostLine,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                RoadmapPlanetMark(
                  fraction: fraction,
                  showDot: today >= planet.startDay,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          '${planet.name}’s days',
                          style: LandingType.display(
                            24,
                            em: -0.035,
                            height: 1.08,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Days ${planet.startDay}–${planet.endDay} · $phase',
                        style: LandingType.mono(
                          13,
                          lineHeight: 18,
                          color: LandingColors.ink62,
                        ),
                      ),
                    ],
                  ),
                ),
                LandingIconButton(
                  glyph: LandingIcons.close,
                  label: 'Close, back to the roadmap',
                  iconSize: 18,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'What you did each day. Days ahead stay blank.',
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(child: SingleChildScrollView(child: body)),
            if (canShowEarlier) ...<Widget>[
              const SizedBox(height: 12),
              GhostButton(
                label: loadingMore
                    ? 'Loading earlier days…'
                    : moreFailed
                    ? 'Try again'
                    : 'Show earlier days',
                size: LandingButtonSize.lg,
                expand: true,
                onPressed: loadingMore
                    ? () {}
                    : () => ref
                          .read(roadmapDaysControllerProvider.notifier)
                          .showEarlier(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The three columns: 34% / 24% / 42% (the board).
const List<int> _flex = <int>[34, 24, 42];

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final TextStyle style = LandingType.mono(
      12,
      weight: FontWeight.w500,
      lineHeight: 16,
      color: LandingColors.ink55,
    );
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.only(bottom: 8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: LandingColors.glassLine)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              flex: _flex[0],
              child: Text('Day', style: style),
            ),
            Expanded(
              flex: _flex[1],
              child: Text('Levels done', style: style),
            ),
            Expanded(
              flex: _flex[2],
              child: Text('Also', style: style),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.d, required this.ahead});

  final RoadmapDayRecord d;
  final bool ahead;

  @override
  Widget build(BuildContext context) {
    final String notes = dayNotesLine(d.notes);
    final RoadmapDayFigure? figure = d.figure;
    final String spoken = <String>[
      '${dayKeyShort(d.dayKey)}, Day ${d.day}',
      if (figure != null)
        _spoken(figure)
      else if (!ahead)
        'No figure for this day',
      if (notes.isNotEmpty) notes,
    ].join('. ');
    return Semantics(
      container: true,
      label: spoken,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: LandingColors.hairline)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: _flex[0],
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        dayKeyShort(d.dayKey),
                        style: LandingType.body(
                          15,
                          weight: FontWeight.w600,
                          lineHeight: 20,
                          color: ahead
                              ? LandingColors.ink55
                              : LandingColors.ink88,
                        ),
                      ),
                      Text(
                        'Day ${d.day}',
                        style: LandingType.mono(
                          12,
                          lineHeight: 16,
                          color: LandingColors.ink55,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: _flex[1],
                child: figure == null
                    ? const SizedBox.shrink()
                    : _Figure(figure: figure, today: false),
              ),
              Expanded(
                flex: _flex[2],
                child: Text(
                  notes,
                  style: LandingType.body(
                    13,
                    lineHeight: 18,
                    color: LandingColors.ink62,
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

class _TodayRow extends StatelessWidget {
  const _TodayRow({required this.d});

  final RoadmapDayRecord d;

  @override
  Widget build(BuildContext context) {
    final String notes = dayNotesLine(d.notes);
    final RoadmapDayFigure? figure = d.figure;
    final String spoken = <String>[
      'Today, ${dayKeyWeekdayDate(d.dayKey)}, Day ${d.day}',
      if (figure != null) _spoken(figure) else 'No figure for this day',
      if (notes.isNotEmpty) notes,
    ].join('. ');
    return Semantics(
      container: true,
      label: spoken,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  LandingColors.lavenderTabTop,
                  LandingColors.lavenderTabBottom,
                ],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: _flex[0],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Today',
                        style: LandingType.body(
                          15,
                          weight: FontWeight.w700,
                          lineHeight: 20,
                          color: LandingColors.lavenderInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${dayKeyWeekdayDate(d.dayKey)} · Day ${d.day}',
                        style: LandingType.mono(
                          12,
                          lineHeight: 16,
                          color: LandingColors.lavenderInk,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: _flex[1],
                  child: figure == null
                      ? const SizedBox.shrink()
                      : _Figure(figure: figure, today: true),
                ),
                Expanded(
                  flex: _flex[2],
                  child: Text(
                    notes,
                    style: LandingType.body(
                      13,
                      lineHeight: 18,
                      color: LandingColors.lavenderInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _spoken(RoadmapDayFigure f) {
  final String noun = f.offered == 1 ? 'level' : 'levels';
  return '${f.done} of ${f.offered} $noun finished, ${f.percent}%';
}

/// "5/5 · 100%" and a 44px bar: green when complete, the pill's ink today.
class _Figure extends StatelessWidget {
  const _Figure({required this.figure, required this.today});

  final RoadmapDayFigure figure;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final bool complete = figure.offered > 0 && figure.done >= figure.offered;
    final Color ink = today
        ? LandingColors.lavenderInk
        : complete
        ? LandingColors.live
        : LandingColors.ink88;
    final Color fill = today
        ? LandingColors.lavenderInk
        : complete
        ? LandingColors.live
        : LandingColors.ink62;
    final double share = (figure.percent / 100).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${figure.done}/${figure.offered} · ${figure.percent}%',
            style: LandingType.body(
              15,
              weight: FontWeight.w700,
              lineHeight: 20,
              color: ink,
            ),
          ),
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            width: 44,
            height: 4,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: ColoredBox(
                    color: today
                        ? LandingColors.lavenderInk.withValues(alpha: 0.2)
                        : LandingColors.dockTile,
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: share,
                  heightFactor: 1,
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
    );
  }
}
