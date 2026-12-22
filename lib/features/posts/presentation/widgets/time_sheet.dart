import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/time/account_clock.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/post_library_controllers.dart';
import '../../application/post_notice_controller.dart';
import '../post_words.dart';

/// What the sheet's pick button says: "Approve for today, 8:00 pm" or, for a
/// post already approved, "Move it to tomorrow, 9:00 am".
enum TimePickVerb { approve, move }

/// The web's TimeSheet (components/posts/TimeSheet.tsx) — "6:00 pm today has
/// passed", "Pick a time", "Change the time", "When should it go out?":
/// the heading, the line under it, "Publish now" first when [onPublishNow]
/// is given, then "Or pick a time" (else "Pick a time") over the six times
/// the web offers ([timeChoices]: the next of 9:00 am, 1:00 pm, 6:00 pm and
/// 8:00 pm, the first chosen), the zone's note, the wide glass "Approve for
/// …" / "Move it to …", and the sheet's own error line.
///
/// The web's select is drawn as the same six choices, in the same order,
/// as toggles — a phone's list of times one tap each.
///
/// The sheet stays open while the write runs, as the web's does: [onPick]
/// and [onPublishNow] return true when it went through (the sheet then
/// closes) and false when it did not (they put the reason in
/// [postNoticeProvider]'s `sheetError`, which the sheet says). What is in
/// flight is read off [postDetailActionProvider] for [postId].
Future<void> showTimeSheet(
  BuildContext context, {
  required String postId,
  required String heading,
  required String description,
  required Future<bool> Function(DateTime at) onPick,
  Future<bool> Function()? onPublishNow,
  TimePickVerb verb = TimePickVerb.approve,
}) => LandingSheet.show<void>(
  context,
  builder: (BuildContext sheetContext) => TimeSheet(
    postId: postId,
    heading: heading,
    description: description,
    onPick: onPick,
    onPublishNow: onPublishNow,
    verb: verb,
  ),
);

class TimeSheet extends ConsumerStatefulWidget {
  const TimeSheet({
    required this.postId,
    required this.heading,
    required this.description,
    required this.onPick,
    this.onPublishNow,
    this.verb = TimePickVerb.approve,
    super.key,
  });

  final String postId;
  final String heading;
  final String description;
  final Future<bool> Function(DateTime at) onPick;
  final Future<bool> Function()? onPublishNow;
  final TimePickVerb verb;

  @override
  ConsumerState<TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends ConsumerState<TimeSheet> {
  // The choices are taken when the sheet opens, so "Today, 8:00 pm" is
  // still ahead of the clock the user is looking at.
  late final List<DateTime> _choices = timeChoices();
  late DateTime? _choice = _choices.isEmpty ? null : _choices.first;

  String get _pickLabel {
    final DateTime? at = _choice;
    if (at == null) return 'Pick a time';
    return widget.verb == TimePickVerb.approve
        ? approveForChoice(at)
        : moveToChoice(at);
  }

  Future<void> _run(Future<bool> Function() action) async {
    ref.read(postNoticeProvider(widget.postId).notifier).sheetError(null);
    final bool done = await action();
    if (done && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final PostDetailOp? running = ref.watch(
      postDetailActionProvider(widget.postId),
    );
    final String? error = ref.watch(
      postNoticeProvider(widget.postId).select((PostNotice n) => n.sheetError),
    );
    final bool publishing = running == PostDetailOp.publish;
    final bool picking = running == PostDetailOp.schedule;
    final bool busy = running != null;
    final DateTime? choice = _choice;

    return LandingSheet(
      title: widget.heading,
      description: widget.description,
      closeLabel: 'Not now',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (widget.onPublishNow != null) ...<Widget>[
            PrimaryButton(
              label: publishing ? 'Publishing…' : 'Publish now',
              size: LandingButtonSize.lg,
              busy: publishing,
              expand: true,
              onPressed: busy ? null : () => _run(widget.onPublishNow!),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            widget.onPublishNow != null ? 'Or pick a time' : 'Pick a time',
            style: LandingType.mono(14, color: LandingColors.ink62),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final DateTime at in _choices)
                ChipToggle(
                  label: choiceLabel(at),
                  pressed: at == choice,
                  showCheck: false,
                  onPressed: busy ? null : () => setState(() => _choice = at),
                ),
            ],
          ),
          if (AccountClock.note() case final String note) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              note,
              style: LandingType.body(
                13,
                height: 1.54,
                color: LandingColors.ink55,
              ),
            ),
          ],
          const SizedBox(height: 14),
          GhostButton(
            label: _pickLabel,
            size: LandingButtonSize.lg,
            busy: picking,
            expand: true,
            onPressed: choice == null || busy
                ? null
                : () => _run(() => widget.onPick(choice)),
          ),
          Semantics(
            liveRegion: true,
            child: error == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      error,
                      style: LandingType.body(
                        13,
                        weight: FontWeight.w600,
                        height: 1.6,
                        color: LandingColors.error,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
