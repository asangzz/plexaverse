import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/calendar_month.dart';
import '../../domain/calendar_post.dart';
import '../calendar_status_ui.dart';
import 'calendar_kit.dart';
import '../../../../core/time/account_clock.dart';

/// What the day sheet asks the page to do once it has closed.
enum DaySheetIntent {
  /// Put this pending post on the day the sheet was opened for.
  scheduleHere,

  /// Move this already-scheduled post to some OTHER day the user has yet to
  /// choose. The page puts the grid into pick-a-day mode.
  moveElsewhere,
}

/// The sheet's answer. Null means the user just closed it.
class DaySheetRequest {
  const DaySheetRequest(this.post, this.intent);

  final CalendarPost post;
  final DaySheetIntent intent;
}

/// One day's posts, plus the touch path to scheduling — the web's
/// `DayDetailSheet`: the date, "N scheduled", the day's posts, and a
/// "Schedule a pending post here" footer that flips the body into a picker.
///
/// The one addition is **Move to another day** on an already-scheduled post.
/// On the web that is a drag from one cell to another; a phone needs a named
/// action.
class DayDetailSheet extends StatefulWidget {
  const DayDetailSheet({
    required this.day,
    required this.scheduled,
    required this.pending,
    super.key,
  });

  final DateTime day;

  /// The posts already on this day.
  final List<CalendarPost> scheduled;

  /// The whole pending backlog — the picker shows it all, because the user is
  /// choosing WHICH post lands on this day.
  final List<CalendarPost> pending;

  static Future<DaySheetRequest?> show(
    BuildContext context, {
    required DateTime day,
    required List<CalendarPost> scheduled,
    required List<CalendarPost> pending,
  }) => LandingSheet.show<DaySheetRequest>(
    context,
    builder: (BuildContext _) =>
        DayDetailSheet(day: day, scheduled: scheduled, pending: pending),
  );

  @override
  State<DayDetailSheet> createState() => _DayDetailSheetState();
}

class _DayDetailSheetState extends State<DayDetailSheet> {
  bool _picking = false;

  @override
  Widget build(BuildContext context) {
    // "Friday, December 18" — the web's
    // `toLocaleDateString(undefined, {weekday, month, day})`.
    final String dateLabel = DateFormat('EEEE, MMMM d').format(widget.day);

    return LandingSheet(
      title: dateLabel,
      description: '${widget.scheduled.length} scheduled',
      footer: <Widget>[
        if (_picking)
          GhostButton(
            label: 'Back',
            onPressed: () => setState(() => _picking = false),
          )
        else
          PrimaryButton(
            label: 'Schedule a pending post here',
            icon: LandingIcons.plus,
            // Disabled with nothing to schedule, exactly as the web does.
            onPressed: widget.pending.isEmpty
                ? null
                : () => setState(() => _picking = true),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: _picking ? _pickerBody(context) : _dayBody(context),
      ),
    );
  }

  List<Widget> _dayBody(BuildContext context) => <Widget>[
    if (widget.scheduled.isEmpty)
      Text('Nothing scheduled for this day yet.', style: LandingType.bodyText)
    else
      for (int i = 0; i < widget.scheduled.length; i++) ...<Widget>[
        if (i > 0) const SizedBox(height: 12),
        _ScheduledRow(
          post: widget.scheduled[i],
          onMove: widget.scheduled[i].status.isMovable
              ? () => Navigator.of(context).pop(
                  DaySheetRequest(
                    widget.scheduled[i],
                    DaySheetIntent.moveElsewhere,
                  ),
                )
              : null,
        ),
      ],
  ];

  List<Widget> _pickerBody(BuildContext context) => <Widget>[
    const CalendarSectionLabel('Pick a pending post'),
    const SizedBox(height: 12),
    if (widget.pending.isEmpty)
      Text('No pending posts to schedule.', style: LandingType.bodyText)
    else
      for (int i = 0; i < widget.pending.length; i++) ...<Widget>[
        if (i > 0) const SizedBox(height: 12),
        _PendingRow(
          post: widget.pending[i],
          onTap: () => Navigator.of(context).pop(
            DaySheetRequest(widget.pending[i], DaySheetIntent.scheduleHere),
          ),
        ),
      ],
  ];
}

/// A post already on this day: its status in words, its time, its text, why
/// it failed if it did, and a way to move it.
class _ScheduledRow extends StatelessWidget {
  const _ScheduledRow({required this.post, this.onMove});

  final CalendarPost post;

  /// Null for a published post — the server refuses to edit one, so offering
  /// the action would only ever produce a 409.
  final VoidCallback? onMove;

  @override
  Widget build(BuildContext context) {
    final ({Color color, String label, String description}) signal =
        calendarSignal(post.status);
    final DateTime? at = post.calendarDate;
    final String? reason = post.failureReason;

    return LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: CalendarTextChip(signal.label, dot: signal.color),
              ),
              const SizedBox(width: 12),
              if (at != null)
                Text(
                  DateFormat.jm().format(AccountClock.wall(at)),
                  style: LandingType.mono(13, color: LandingColors.ink62),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            truncate(
              post.content.isEmpty ? post.displayText : post.content,
              220,
            ),
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink88,
            ),
          ),
          if (reason != null && reason.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: LandingIcon(
                    LandingIcons.alert,
                    size: 16,
                    color: LandingColors.error,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    reason,
                    style: LandingType.body(
                      13,
                      weight: FontWeight.w600,
                      height: 1.6,
                      color: LandingColors.error,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (onMove != null) ...<Widget>[
            const SizedBox(height: 14),
            GhostButton(
              label: 'Move to another day',
              icon: CalendarGlyphs.move,
              expand: true,
              onPressed: onMove,
            ),
          ],
        ],
      ),
    );
  }
}

/// One candidate from the backlog, in picker mode.
class _PendingRow extends StatelessWidget {
  const _PendingRow({required this.post, required this.onTap});

  final CalendarPost post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ({Color color, String label, String description}) signal =
        calendarSignal(post.status);
    final String text = truncate(post.displayText, 110);

    return LandingPressable(
      onTap: onTap,
      semanticLabel: '${signal.label}. $text. Schedule it here',
      builder: (BuildContext context, bool pressed) => AnimatedContainer(
        duration: calendarMotion(context, const Duration(milliseconds: 180)),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: pressed ? LandingColors.ghostLine : LandingColors.glassLine,
          ),
        ),
        child: ExcludeSemantics(
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CalendarTextChip(signal.label, dot: signal.color),
                    const SizedBox(height: 10),
                    Text(
                      text,
                      style: LandingType.body(
                        15,
                        height: 1.5,
                        color: LandingColors.ink62,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const LandingIcon(
                LandingIcons.chevronRight,
                size: 18,
                color: LandingColors.ink50,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
