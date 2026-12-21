import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/time/account_clock.dart';
import '../../../../core/ui/landing/landing_kit.dart';

/// What the schedule sheet returned: a time, or "remove the schedule".
class ScheduleChoice {
  const ScheduleChoice.at(DateTime at)
    : when = at,
      cleared = false,
      publishNow = false;
  const ScheduleChoice.clear()
    : when = null,
      cleared = true,
      publishNow = false;

  /// "Publish now", offered first when the time went by unapproved.
  const ScheduleChoice.publishNow()
    : when = null,
      cleared = false,
      publishNow = true;

  final DateTime? when;
  final bool cleared;
  final bool publishNow;
}

/// "When should this go out?" — a day in the next week and an hour from
/// 6 am to 9 pm, on the kit's sheet (LandingPostsStates1's time sheet).
///
/// The app keeps its finer choice (any of seven days × sixteen hours) where
/// the web offers six fixed times; "Remove schedule" stays for a post that
/// has one. [heading] and [description] let a caller say why it asks
/// ("Pick a time" for a post that didn't go out).
///
/// Days and hours are the account's clock ([AccountClock]); the returned
/// instant is that wall time in the account's zone.
Future<ScheduleChoice?> pickSchedule(
  BuildContext context, {
  DateTime? initial,
  String heading = 'When should this go out?',
  String? description,
  String confirmLabel = 'Schedule post',
  String Function(DateTime at)? confirmLabelFor,
  bool offerPublishNow = false,
  bool offerRemove = true,
}) => LandingSheet.show<ScheduleChoice>(
  context,
  builder: (BuildContext sheetContext) => _ScheduleSheet(
    initial: initial,
    heading: heading,
    description: description,
    confirmLabel: confirmLabel,
    confirmLabelFor: confirmLabelFor,
    offerPublishNow: offerPublishNow,
    offerRemove: offerRemove,
  ),
);

class _ScheduleSheet extends StatefulWidget {
  const _ScheduleSheet({
    required this.heading,
    required this.confirmLabel,
    this.confirmLabelFor,
    this.initial,
    this.description,
    this.offerPublishNow = false,
    this.offerRemove = true,
  });

  final DateTime? initial;
  final String heading;
  final String? description;
  final String confirmLabel;

  /// The confirm button naming the chosen time, as the web's TimeSheet does
  /// ("Approve for today, 8:00 pm"). Wins over [confirmLabel].
  final String Function(DateTime at)? confirmLabelFor;

  /// The web's TimeSheet for a post whose time went by: "Publish now" first,
  /// then "Or pick a time".
  final bool offerPublishNow;

  /// "Remove schedule" for a post that has a time.
  final bool offerRemove;

  @override
  State<_ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState extends State<_ScheduleSheet> {
  static final DateFormat _dayLabel = DateFormat('EEE d MMM');

  static const List<int> _hours = <int>[
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
    19,
    20,
    21,
  ];

  late DateTime _day;
  late int _hour;

  @override
  void initState() {
    super.initState();
    final DateTime now = AccountClock.nowWall();
    final DateTime? initial = widget.initial == null
        ? null
        : AccountClock.wall(widget.initial!);
    _day = initial == null
        ? DateTime(now.year, now.month, now.day)
        : DateTime(initial.year, initial.month, initial.day);
    _hour = initial == null ? 9 : initial.hour.clamp(_hours.first, _hours.last);
  }

  List<DateTime> get _days {
    final DateTime now = AccountClock.nowWall();
    final DateTime today = DateTime(now.year, now.month, now.day);
    return <DateTime>[
      for (int i = 0; i < 7; i++)
        DateTime(today.year, today.month, today.day + i),
    ];
  }

  String _labelFor(DateTime day, int index) => switch (index) {
    0 => 'Today',
    1 => 'Tomorrow',
    _ => _dayLabel.format(day),
  };

  String _hourLabel(int h) =>
      '${h % 12 == 0 ? 12 : h % 12}:00 ${h < 12 ? 'am' : 'pm'}';

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime get _chosen =>
      AccountClock.at(_day.year, _day.month, _day.day, _hour);

  @override
  Widget build(BuildContext context) {
    final List<DateTime> days = _days;
    // At least 15 minutes ahead, as the web's timeChoices: a task booked for
    // a moment already gone would publish at once — that is "Publish now".
    final bool past = !_chosen.isAfter(
      DateTime.now().add(const Duration(minutes: 15)),
    );

    return LandingSheet(
      title: widget.heading,
      description: widget.description,
      footer: <Widget>[
        PrimaryButton(
          label: widget.confirmLabelFor?.call(_chosen) ?? widget.confirmLabel,
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: past
              ? null
              : () => Navigator.of(context).pop(ScheduleChoice.at(_chosen)),
        ),
        if (widget.initial != null && widget.offerRemove)
          GhostButton(
            label: 'Remove schedule',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: () =>
                Navigator.of(context).pop(const ScheduleChoice.clear()),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (widget.offerPublishNow) ...<Widget>[
            PrimaryButton(
              label: 'Publish now',
              size: LandingButtonSize.lg,
              expand: true,
              onPressed: () =>
                  Navigator.of(context).pop(const ScheduleChoice.publishNow()),
            ),
            const SizedBox(height: 14),
            Text(
              'Or pick a time',
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
            const SizedBox(height: 12),
          ],
          Text('Day', style: LandingType.mono(14, color: LandingColors.ink62)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (int i = 0; i < days.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 8),
                  ChipToggle(
                    label: _labelFor(days[i], i),
                    pressed: _sameDay(days[i], _day),
                    showCheck: false,
                    onPressed: () => setState(() => _day = days[i]),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Time', style: LandingType.mono(14, color: LandingColors.ink62)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final int hour in _hours)
                ChipToggle(
                  label: _hourLabel(hour),
                  pressed: hour == _hour,
                  showCheck: false,
                  onPressed: () => setState(() => _hour = hour),
                ),
            ],
          ),
          if (AccountClock.note() case final String note) ...<Widget>[
            const SizedBox(height: 12),
            Text(note, style: LandingType.small),
          ],
          if (past) ...<Widget>[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                'That time has passed. Pick a later one.',
                style: LandingType.body(13, color: LandingColors.error),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
