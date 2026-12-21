import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/calendar_month.dart';
import '../../domain/calendar_post.dart';
import 'time_slot_picker.dart';
import '../../../../core/time/account_clock.dart';

/// Picks the time a post lands on a chosen day — the web's
/// `TimePickerDialog` ("Schedule post", the date, the post, a time,
/// Cancel / Schedule), as a kit sheet.
///
/// It opens on [suggestTimeForDay], the web's "first free slot for the day",
/// so the common case is one tap.
///
/// Returns the chosen instant, or null if the user backed out. The write is
/// the PAGE's job: the web keeps its dialog open with "Scheduling…", but a
/// sheet that stays up while the screen behind it changes reads as stuck on a
/// phone, so the sheet closes and the page says "Scheduling…".
class ScheduleTimeSheet extends StatefulWidget {
  const ScheduleTimeSheet({
    required this.day,
    required this.post,
    required this.occupied,
    super.key,
  });

  final DateTime day;
  final CalendarPost post;

  /// Times already taken on [day] — feeds both the suggested default and the
  /// marker on an occupied chip.
  final List<DateTime> occupied;

  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime day,
    required CalendarPost post,
    required List<DateTime> occupied,
  }) => LandingSheet.show<DateTime>(
    context,
    builder: (BuildContext _) =>
        ScheduleTimeSheet(day: day, post: post, occupied: occupied),
  );

  @override
  State<ScheduleTimeSheet> createState() => _ScheduleTimeSheetState();
}

class _ScheduleTimeSheetState extends State<ScheduleTimeSheet> {
  late TimeOfDay _time = TimeOfDay.fromDateTime(
    suggestTimeForDay(widget.day, widget.occupied),
  );

  @override
  Widget build(BuildContext context) {
    // "Friday, December 18" — the web's
    // `toLocaleDateString(undefined, {weekday, month, day})`.
    final String dateLabel = DateFormat('EEEE, MMMM d').format(widget.day);

    return LandingSheet(
      title: 'Schedule post',
      description: dateLabel,
      footer: <Widget>[
        QuietButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: 'Schedule',
          semanticLabel: 'Schedule for ${TimeSlotPicker.format(_time)}',
          onPressed: () => Navigator.of(context).pop(
            // The day and time are the account's clock; the instant is
            // that wall time in the account's zone.
            AccountClock.at(
              widget.day.year,
              widget.day.month,
              widget.day.day,
              _time.hour,
              _time.minute,
            ),
          ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          LandingPanel(
            tone: PanelTone.glass,
            radius: 20,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  truncate(widget.post.displayText, 200),
                  style: LandingType.body(
                    15,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
                // The web's "Publishing as <name>" under the post.
                if (widget.post.accountName case final String name)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text.rich(
                      TextSpan(
                        text: 'Publishing as ',
                        style: LandingType.body(13, color: LandingColors.ink55),
                        children: <InlineSpan>[
                          TextSpan(
                            text: name,
                            style: LandingType.body(
                              13,
                              color: LandingColors.ink88,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              Expanded(child: Text('Time', style: LandingType.fieldLabel)),
              Text(
                TimeSlotPicker.format(_time),
                style: LandingType.body(15, weight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TimeSlotPicker(
            value: _time,
            occupied: <TimeOfDay>[
              for (final DateTime t in widget.occupied)
                TimeOfDay.fromDateTime(t),
            ],
            onChanged: (TimeOfDay t) => setState(() => _time = t),
          ),
          if (AccountClock.note() case final String note) ...<Widget>[
            const SizedBox(height: 12),
            Text(note, style: LandingType.small),
          ],
        ],
      ),
    );
  }
}
