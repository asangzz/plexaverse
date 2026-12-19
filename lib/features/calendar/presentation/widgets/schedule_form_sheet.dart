import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/post_schedule.dart';
import 'time_slot_picker.dart';

/// Everything the create-schedule form collects.
class ScheduleDraft {
  const ScheduleDraft({
    required this.linkedinAccountId,
    required this.dayOfWeek,
    required this.timeOfDay,
    this.topicId,
  });

  final String linkedinAccountId;

  /// 0 = Sunday … 6 = Saturday, the server's numbering.
  final List<int> dayOfWeek;

  /// `HH:MM`, 24-hour — the only shape the server accepts.
  final String timeOfDay;

  final String? topicId;
}

/// Create a recurring auto-post schedule — the web's "Create Schedule" modal
/// as a kit sheet, field for field: LinkedIn account (required), topic
/// (optional), days (required), time. Its `<select>`s, day toggles and time
/// input are kit toggle chips: the chosen one is lavender with a check.
///
/// Returns the draft, or null if the user backed out.
class ScheduleFormSheet extends StatefulWidget {
  const ScheduleFormSheet({
    required this.accounts,
    required this.topics,
    super.key,
  });

  final List<CalendarAccount> accounts;
  final List<ScheduleTopic> topics;

  static Future<ScheduleDraft?> show(
    BuildContext context, {
    required List<CalendarAccount> accounts,
    required List<ScheduleTopic> topics,
  }) => LandingSheet.show<ScheduleDraft>(
    context,
    builder: (BuildContext _) =>
        ScheduleFormSheet(accounts: accounts, topics: topics),
  );

  @override
  State<ScheduleFormSheet> createState() => _ScheduleFormSheetState();
}

class _ScheduleFormSheetState extends State<ScheduleFormSheet> {
  late String? _accountId = widget.accounts.isEmpty
      ? null
      : widget.accounts.first.id;
  String? _topicId;

  /// The web's defaults, kept: weekdays at 09:00.
  final Set<int> _days = <int>{1, 2, 3, 4, 5};
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);

  bool get _valid => _accountId != null && _days.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return LandingSheet(
      title: 'Create schedule',
      footer: <Widget>[
        QuietButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: 'Create schedule',
          onPressed: _valid ? () => _submit(context) : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const _FieldLabel('LinkedIn account', LandingFieldTag.required),
          const SizedBox(height: 10),
          _Choices(
            children: <Widget>[
              for (final CalendarAccount account in widget.accounts)
                ChipToggle(
                  label: account.displayName,
                  pressed: account.id == _accountId,
                  onPressed: () => setState(() => _accountId = account.id),
                ),
            ],
          ),

          const SizedBox(height: 24),
          const _FieldLabel('Topic', LandingFieldTag.optional),
          const SizedBox(height: 10),
          _Choices(
            children: <Widget>[
              // The web's placeholder option, made selectable: "no topic" is a
              // real choice here, not an empty state.
              ChipToggle(
                label: 'No specific topic',
                pressed: _topicId == null,
                onPressed: () => setState(() => _topicId = null),
              ),
              for (final ScheduleTopic topic in widget.topics)
                ChipToggle(
                  label: topic.name,
                  pressed: topic.id == _topicId,
                  onPressed: () => setState(() => _topicId = topic.id),
                ),
            ],
          ),

          const SizedBox(height: 24),
          const _FieldLabel('Days', LandingFieldTag.required),
          const SizedBox(height: 10),
          _Choices(
            children: <Widget>[
              for (int day = 0; day < kScheduleDayNames.length; day++)
                ChipToggle(
                  label: kScheduleDayNames[day],
                  showCheck: false,
                  pressed: _days.contains(day),
                  onPressed: () => setState(() {
                    if (!_days.remove(day)) _days.add(day);
                  }),
                ),
            ],
          ),
          if (_days.isEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                'Pick at least one day.',
                style: LandingType.body(
                  13,
                  weight: FontWeight.w600,
                  height: 1.6,
                  color: LandingColors.error,
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              const Expanded(
                child: _FieldLabel('Time', LandingFieldTag.required),
              ),
              Text(
                TimeSlotPicker.format(_time),
                style: LandingType.body(15, weight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TimeSlotPicker(
            value: _time,
            onChanged: (TimeOfDay t) => setState(() => _time = t),
          ),
        ],
      ),
    );
  }

  void _submit(BuildContext context) {
    final String? accountId = _accountId;
    if (accountId == null) return;
    final String hh = _time.hour.toString().padLeft(2, '0');
    final String mm = _time.minute.toString().padLeft(2, '0');
    Navigator.of(context).pop(
      ScheduleDraft(
        linkedinAccountId: accountId,
        dayOfWeek: (_days.toList()..sort()),
        timeOfDay: '$hh:$mm',
        topicId: _topicId,
      ),
    );
  }
}

/// A field's label as `LandingField` sets it: 14px semibold white/62 and the
/// Required / Optional chip.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label, this.tag);

  final String label;
  final LandingFieldTag tag;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(label, style: LandingType.fieldLabel),
        LandingTagChip(tag),
      ],
    ),
  );
}

class _Choices extends StatelessWidget {
  const _Choices({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: children);
}
