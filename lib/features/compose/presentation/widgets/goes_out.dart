import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/compose_draft.dart';
import '../compose_words.dart';
import 'compose_bits.dart';
import '../../../../core/time/account_clock.dart';

/// "Goes out" — when the post goes out once approved (the web's `GoesOut`):
/// the next seven days at the user's usual time, another time, or no time
/// yet. One field; the choices open in a sheet.
class GoesOut extends StatefulWidget {
  const GoesOut({
    required this.draft,
    required this.preferredTime,
    required this.onScheduled,
    required this.onDate,
    required this.onTime,
    this.now,
    super.key,
  });

  final ComposeDraft draft;

  /// The user's usual time, 'HH:mm'.
  final String preferredTime;
  final ValueChanged<bool> onScheduled;
  final ValueChanged<DateTime> onDate;

  /// 'HH:mm', 24-hour.
  final ValueChanged<String> onTime;

  /// Injectable clock, for tests.
  final DateTime? now;

  @override
  State<GoesOut> createState() => _GoesOutState();
}

/// What the sheet hands back.
sealed class _Choice {
  const _Choice();
}

class _At extends _Choice {
  const _At(this.at);
  final DateTime at;
}

class _Custom extends _Choice {
  const _Custom();
}

class _NoTime extends _Choice {
  const _NoTime();
}

String _hhmm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class _GoesOutState extends State<GoesOut> {
  /// "Pick another time" is open.
  bool _custom = false;

  List<({DateTime at, String label})> get _options =>
      goesOutOptions(widget.preferredTime, now: widget.now);

  void _apply(_Choice choice) {
    switch (choice) {
      case _NoTime():
        widget.onScheduled(false);
        setState(() => _custom = false);
      case _Custom():
        final DateTime seed =
            widget.draft.scheduledFor ??
            (_options.isNotEmpty ? _options.first.at : AccountClock.nowWall());
        widget.onScheduled(true);
        widget.onDate(seed);
        widget.onTime(_hhmm(seed));
        setState(() => _custom = true);
      case _At(:final DateTime at):
        widget.onScheduled(true);
        widget.onDate(at);
        widget.onTime(_hhmm(at));
        setState(() => _custom = false);
    }
  }

  Future<void> _openChoices(
    List<({DateTime at, String label})> options,
    String current,
  ) async {
    final _Choice? choice = await LandingSheet.show<_Choice>(
      context,
      builder: (BuildContext ctx) => LandingSheet(
        title: 'Goes out',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final ({DateTime at, String label}) o in options)
              _ChoiceRow(
                label: o.label,
                selected: current == o.label,
                onTap: () => Navigator.of(ctx).pop(_At(o.at)),
              ),
            _ChoiceRow(
              label: 'Pick another time',
              selected: current == 'Pick another time',
              onTap: () => Navigator.of(ctx).pop(const _Custom()),
            ),
            _ChoiceRow(
              label: 'No time yet',
              selected: current == 'No time yet',
              onTap: () => Navigator.of(ctx).pop(const _NoTime()),
            ),
          ],
        ),
      ),
    );
    if (choice != null && mounted) _apply(choice);
  }

  Future<void> _pickDate() async {
    final DateTime now = widget.now ?? AccountClock.nowWall();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: widget.draft.date ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 30)),
    );
    if (picked != null) widget.onDate(picked);
  }

  Future<void> _pickTime() async {
    final List<String> parts = widget.draft.time.split(':');
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts.first) ?? 9,
        minute: parts.length < 2 ? 0 : (int.tryParse(parts[1]) ?? 0),
      ),
    );
    if (picked == null) return;
    widget.onTime(
      '${picked.hour.toString().padLeft(2, '0')}:'
      '${picked.minute.toString().padLeft(2, '0')}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<({DateTime at, String label})> options = _options;
    final DateTime? at = widget.draft.scheduledFor;
    final ({DateTime at, String label})? preset = at == null
        ? null
        : options.where((o) => o.at == at).firstOrNull;
    final bool custom = _custom || (at != null && preset == null);
    final String current = at == null
        ? 'No time yet'
        : custom
        ? 'Pick another time'
        : preset!.label;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const ComposeMonoLabel('Goes out'),
        const SizedBox(height: 8),
        _SelectField(
          label: 'Goes out',
          value: current,
          onTap: () => _openChoices(options, current),
        ),
        if (custom && at != null) ...<Widget>[
          const SizedBox(height: 8),
          // The web's two kit fields (`FIELD`, 48px): the date takes the
          // room (min 170), the time beside it (min 130).
          Row(
            children: <Widget>[
              Expanded(
                child: _SmallField(
                  label: 'Date',
                  value: fullPostTime(at).split(',').first,
                  minWidth: 170,
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(width: 8),
              _SmallField(
                label: 'Time',
                value: clockTime(at),
                onTap: _pickTime,
              ),
            ],
          ),
        ],
        // The web's zoneNote, under the choice while a time is set.
        if (at != null)
          if (AccountClock.note() case final String note) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              note,
              style: LandingType.body(
                13,
                height: 20 / 13,
                color: LandingColors.ink55,
              ),
            ),
          ],
      ],
    );
  }
}

/// The web's select: glass, a 20px corner, 52px tall, the chevron inside.
class _SelectField extends StatelessWidget {
  const _SelectField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      semanticLabel: '$label: $value',
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: LandingSize.hitLarge),
        padding: const EdgeInsets.only(left: 18, right: 18),
        decoration: BoxDecoration(
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Row(
          children: <Widget>[
            Expanded(child: Text(value, style: LandingType.body(16))),
            const SizedBox(width: 12),
            const LandingIcon(
              LandingIcons.chevronDown,
              size: 18,
              color: LandingColors.ink62,
            ),
          ],
        ),
      ),
    );
  }
}

/// The kit's field (the web's `FIELD` class — 20px corners, a white/40 edge
/// that brightens to white/60 under a finger, white/6, 20px in, 16px text) at
/// the web's 48px, opening the date or time picker.
class _SmallField extends StatelessWidget {
  const _SmallField({
    required this.label,
    required this.value,
    required this.onTap,
    this.minWidth = 130,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      semanticLabel: '$label: $value',
      builder: (BuildContext context, bool pressed) => Container(
        constraints: BoxConstraints(minHeight: 48, minWidth: minWidth),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
          border: Border.all(
            color: pressed ? const Color(0x99FFFFFF) : LandingColors.fieldLine,
          ),
        ),
        child: Text(value, style: LandingType.body(16)),
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: LandingPressable(
        onTap: onTap,
        selected: selected,
        semanticLabel: label,
        builder: (BuildContext context, bool pressed) => Container(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: LandingColors.hairline)),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: LandingType.body(
                    16,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: pressed || selected
                        ? LandingColors.white
                        : LandingColors.ink88,
                  ),
                ),
              ),
              if (selected)
                const LandingIcon(
                  LandingIcons.check,
                  size: 18,
                  color: LandingColors.lavender,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
