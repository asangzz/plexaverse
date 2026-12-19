import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import 'calendar_kit.dart';

/// A row of selectable times, as kit toggle chips.
///
/// The web uses a native `<input type="time">`. Flutter's equivalent brings
/// the Material clock face, which is not the kit; a posting time is chosen
/// from a handful of sensible slots anyway, so the choice is chips: the one
/// chosen is lavender with a check, as every kit toggle is.
class TimeSlotPicker extends StatelessWidget {
  const TimeSlotPicker({
    required this.value,
    required this.onChanged,
    this.occupied = const <TimeOfDay>[],
    this.startHour = 7,
    this.endHour = 21,
    this.stepMinutes = 60,
    super.key,
  });

  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  /// Times that already have a post on this day. Marked, and said in words,
  /// but still selectable — the web's free-text input lets you double-book
  /// too, and there are real reasons to.
  final List<TimeOfDay> occupied;

  final int startHour;
  final int endHour;
  final int stepMinutes;

  /// `9:00 AM` / `18:30` depending on the device locale, from one place so the
  /// chip and the summary line never disagree.
  static String format(TimeOfDay time) =>
      DateFormat.jm().format(DateTime(2000, 1, 1, time.hour, time.minute));

  @override
  Widget build(BuildContext context) {
    final Set<int> taken = <int>{
      for (final TimeOfDay t in occupied) t.hour * 60 + t.minute,
    };

    // The suggested time can fall off the step grid — `suggestTimeForDay`
    // falls back to a 30-minute scan when every preferred hour is taken — so
    // the current value is always folded in. A picker whose own default is
    // not one of its options shows nothing selected, which reads as broken.
    final Set<int> minutes = <int>{
      for (int m = startHour * 60; m <= endHour * 60; m += stepMinutes) m,
      value.hour * 60 + value.minute,
    };
    final List<int> ordered = minutes.toList()..sort();

    final bool anyTaken = ordered.any(taken.contains);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (anyTaken) ...<Widget>[
          Row(
            children: <Widget>[
              const CalendarDot(LandingColors.periwinkle),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'A dot marks a time that already has a post.',
                  style: LandingType.small,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final int m in ordered)
              _SlotChip(
                label: format(TimeOfDay(hour: m ~/ 60, minute: m % 60)),
                selected: m == value.hour * 60 + value.minute,
                taken: taken.contains(m),
                onTap: () =>
                    onChanged(TimeOfDay(hour: m ~/ 60, minute: m % 60)),
              ),
          ],
        ),
      ],
    );
  }
}

/// The kit's `ChipToggle`, with room for the "already has a post" dot, which
/// the kit chip has no slot for.
class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.label,
    required this.selected,
    required this.taken,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool taken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg = selected ? LandingColors.lavenderInk : LandingColors.ink88;
    return LandingPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: taken ? '$label, already has a post' : label,
      builder: (BuildContext context, bool down) => AnimatedContainer(
        duration: calendarMotion(context, const Duration(milliseconds: 200)),
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          gradient: selected ? LandingSurfaces.lavender : null,
          color: selected
              ? null
              : down
              ? LandingColors.ghostHover
              : LandingColors.glass,
          borderRadius: BorderRadius.circular(999),
          border: selected ? null : Border.all(color: LandingColors.ghostLine),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (selected) ...<Widget>[
                LandingIcon(LandingIcons.check, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: LandingType.body(
                  14,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: fg,
                ),
              ),
              if (taken) ...<Widget>[
                const SizedBox(width: 8),
                CalendarDot(
                  selected
                      ? LandingColors.lavenderInk
                      : LandingColors.periwinkle,
                  size: 6,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
