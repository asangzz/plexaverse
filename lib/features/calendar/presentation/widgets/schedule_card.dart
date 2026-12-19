import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/post_schedule.dart';
import 'calendar_kit.dart';
import 'time_slot_picker.dart';

/// One recurring auto-post schedule, as the web's row has it: the LinkedIn
/// account, "Weekdays · 9:00 AM", the topic, and Active / Paused.
///
/// The web's status pill becomes a kit switch beside the same words: the
/// mobile API exposes `PATCH /schedules/{id}`, and a pill you cannot act on is
/// a worse answer to "stop posting for me" than a switch. Delete is the app's
/// own, after a confirm.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({
    required this.schedule,
    required this.onToggle,
    required this.onDelete,
    this.busy = false,
    super.key,
  });

  final PostSchedule schedule;

  /// Pause / resume.
  final ValueChanged<bool> onToggle;

  final VoidCallback onDelete;

  /// A write is in flight **for this row** — never for the screen.
  ///
  /// Only Delete reacts to it. The switch deliberately does not: see the
  /// comment at its call site below.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final ScheduleTopic? topic = schedule.topic;
    final String when =
        '${schedule.daysLabel} · ${_readableTime(schedule.timeOfDay)}';

    return LandingPanel(
      tone: PanelTone.ink,
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const ExcludeSemantics(
                child: LandingIcon(
                  LandingIcons.linkedin,
                  size: 18,
                  color: LandingColors.ink62,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  schedule.accountLabel,
                  style: LandingType.display(
                    18,
                    weight: FontWeight.w800,
                    em: -0.02,
                    height: 1.25,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(when, style: LandingType.mono(13, color: LandingColors.ink62)),
          if (topic != null && topic.name.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            CalendarTextChip(topic.name),
          ],
          const SizedBox(height: 14),
          Container(height: 1, color: LandingColors.hairline),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              CalendarDot(
                schedule.isActive ? LandingColors.live : LandingColors.ink50,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  schedule.isActive ? 'Active' : 'Paused',
                  style: LandingType.body(
                    14,
                    weight: FontWeight.w600,
                    color: LandingColors.ink88,
                  ),
                ),
              ),
              // Never gated on [busy]. `ScheduleWriteController.setActive` is
              // optimistic precisely so this switch moves on the tap; a
              // disabled switch is drawn at half opacity, so gating it would
              // dim the very change the controller just made.
              LandingSwitch(
                value: schedule.isActive,
                label: schedule.isActive
                    ? 'Pause this schedule'
                    : 'Resume this schedule',
                onChanged: onToggle,
              ),
              const SizedBox(width: 4),
              // `busy`, not a nulled handler: the kit button refuses taps
              // while busy. Blocks the double tap that would delete twice.
              QuietButton(
                label: 'Delete',
                icon: CalendarGlyphs.trash,
                busy: busy,
                semanticLabel: 'Delete the ${schedule.accountLabel} schedule',
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// `09:00` → the device's own rendering of nine in the morning.
  ///
  /// The wire value is always 24-hour `HH:MM` because that is what the server
  /// validates. An unparseable value falls back to the raw string rather than
  /// throwing — a schedule that renders oddly beats a screen that does not.
  static String _readableTime(String hhmm) {
    final List<String> parts = hhmm.split(':');
    if (parts.length != 2) return hhmm;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return hhmm;
    return TimeSlotPicker.format(TimeOfDay(hour: hour, minute: minute));
  }
}
