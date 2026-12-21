import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/calendar_month.dart';
import '../../domain/calendar_post.dart';
import '../calendar_status_ui.dart';
import 'calendar_kit.dart';
import '../../../../core/time/account_clock.dart';

/// The month grid — six rows of seven days, Monday-first, as the web's
/// `CalendarGrid` draws it.
///
/// ## What a phone cell can and cannot show
///
/// The web cell is 110px tall and shows up to three post chips, each with a
/// time and 30 characters of title. A phone column is about 45px wide, where
/// thirty characters are not legible at any size. So the cell shows the date
/// and up to three status DOTS, and the chips move into the day sheet; the
/// legend under the grid names every dot colour in words.
///
/// The web's drag-and-drop is likewise absent — see `CalendarPage`, which
/// moves a post by putting the grid into an explicit pick-a-day mode.
class CalendarMonthGrid extends StatelessWidget {
  const CalendarMonthGrid({
    required this.viewMonth,
    required this.byDay,
    required this.onSelectDay,
    this.selectedDay,
    this.pickMode = false,
    super.key,
  });

  /// Any date inside the month being shown.
  final DateTime viewMonth;

  /// Scheduled posts keyed by `dayKey`.
  final Map<String, List<CalendarPost>> byDay;

  final ValueChanged<DateTime> onSelectDay;
  final DateTime? selectedDay;

  /// The page is waiting for the user to choose a day for a post being moved.
  /// Every day of the month becomes a target, including the empty ones.
  final bool pickMode;

  static const double _gap = 4;

  @override
  Widget build(BuildContext context) {
    final List<DateTime> days = buildMonthGrid(viewMonth.year, viewMonth.month);
    final DateTime today = AccountClock.nowWall();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ExcludeSemantics(
          child: Row(
            children: <Widget>[
              for (final String label in kWeekdayLabels)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: LandingType.mono(12, color: LandingColors.ink50),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (int row = 0; row < 6; row++) ...<Widget>[
          Row(
            children: <Widget>[
              for (int col = 0; col < 7; col++) ...<Widget>[
                if (col > 0) const SizedBox(width: _gap),
                Expanded(child: _cell(days[row * 7 + col], today)),
              ],
            ],
          ),
          if (row < 5) const SizedBox(height: _gap),
        ],
        const SizedBox(height: 16),
        const _Legend(),
      ],
    );
  }

  Widget _cell(DateTime day, DateTime today) {
    final DateTime? selected = selectedDay;
    return _DayCell(
      day: day,
      posts: byDay[dayKey(day)] ?? const <CalendarPost>[],
      inMonth: isSameMonth(day, viewMonth),
      isToday: isSameDay(day, today),
      isSelected: selected != null && isSameDay(day, selected),
      pickMode: pickMode,
      onTap: () => onSelectDay(day),
    );
  }
}

/// One day: a glass tile for a day of the month, nothing for a day outside
/// it, a white edge when selected or waiting to be picked.
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.posts,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.pickMode,
    required this.onTap,
  });

  final DateTime day;
  final List<CalendarPost> posts;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final bool pickMode;
  final VoidCallback onTap;

  /// How many status dots a cell holds before it stops trying.
  static const int _maxDots = 3;

  String get _semanticLabel {
    final String date = DateFormat('EEEE d MMMM').format(day);
    final String today = isToday ? ', today' : '';
    if (posts.isEmpty) return '$date$today, nothing scheduled';
    final String statuses = <String>{
      for (final CalendarPost p in posts) calendarSignal(p.status).label,
    }.join(', ');
    final String count = posts.length == 1 ? '1 post' : '${posts.length} posts';
    return '$date$today, $count: $statuses';
  }

  @override
  Widget build(BuildContext context) {
    final bool target = pickMode && inMonth;

    return LandingPressable(
      onTap: onTap,
      semanticLabel: _semanticLabel,
      selected: isSelected,
      builder: (BuildContext context, bool pressed) {
        final Color fill = pressed || isSelected
            ? LandingColors.ghostHover
            : (inMonth ? LandingColors.glass : const Color(0x00000000));
        final Color edge = isSelected || target
            ? LandingColors.ghostLine
            : (inMonth ? LandingColors.hairline : const Color(0x00000000));

        return AspectRatio(
          // A little taller than wide, so the date and its dot row both have
          // room; at seven columns the width decides the size.
          aspectRatio: 0.86,
          child: AnimatedContainer(
            duration: calendarMotion(
              context,
              const Duration(milliseconds: 180),
            ),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: edge,
                width: isSelected || target ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _DayNumber(day: day, inMonth: inMonth, isToday: isToday),
                const SizedBox(height: 4),
                SizedBox(
                  height: 6,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (
                          int i = 0;
                          i < posts.length && i < _maxDots;
                          i++
                        ) ...<Widget>[
                          if (i > 0) const SizedBox(width: 3),
                          CalendarDot(
                            calendarSignal(posts[i].status).color,
                            size: 6,
                          ),
                        ],
                      ],
                    ),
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

/// The date. Today is a white disc with dark figures — the kit's "this one"
/// (a white pill is the one selected thing on a view).
class _DayNumber extends StatelessWidget {
  const _DayNumber({
    required this.day,
    required this.inMonth,
    required this.isToday,
  });

  final DateTime day;
  final bool inMonth;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = LandingType.body(
      14,
      weight: isToday ? FontWeight.w800 : FontWeight.w600,
      height: 1,
      color: isToday
          ? LandingColors.lavenderInk
          : (inMonth ? LandingColors.ink88 : LandingColors.ink45),
    );
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: isToday
          ? const BoxDecoration(
              color: LandingColors.white,
              shape: BoxShape.circle,
            )
          : null,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('${day.day}', style: style),
      ),
    );
  }
}

/// The dot colours, in words.
class _Legend extends StatelessWidget {
  const _Legend();

  static const List<CalendarPostStatus> _shown = <CalendarPostStatus>[
    CalendarPostStatus.scheduled,
    CalendarPostStatus.approved,
    CalendarPostStatus.pendingApproval,
    CalendarPostStatus.published,
    CalendarPostStatus.failed,
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final CalendarPostStatus s in _shown)
          LandingChip(
            label: calendarSignal(s).label,
            dot: calendarSignal(s).color,
          ),
      ],
    ),
  );
}
