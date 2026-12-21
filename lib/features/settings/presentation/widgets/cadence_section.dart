import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/settings_write_controller.dart';
import 'settings_page_kit.dart';
import 'settings_section.dart';

/// **Time zone** and **Daily mission time** — the App board's time zone, and
/// when the daily mission arrives.
///
/// ## Why there is no cadence here any more
///
/// This screen used to offer POSTS PER WEEK (3 / 5 / 7) and PUBLISHING DAYS
/// (a Sun–Sat picker). Both wrote real columns. Neither changed anything.
///
/// `preferredDays` is validated by the zod schema, stored on
/// `UserPreferences`, and **read by nothing** — no scheduler, no planner, no
/// publish path. The week's shape comes from `WEEK_SHAPE`, which is fixed.
///
/// `postsPerWeek` is read in exactly one place, `generateWeekPlan`'s
/// maintenance mode, and that is now a no-op: the kept set is
/// `postingDays().slice(0, 3)` and the week has two post days, so a cap of
/// three blanks nothing. The field is NOT dead — `season.service` still sets
/// it to 3 when a user picks the maintenance path at the end of a season, and
/// if the week ever regains a fourth posting day the cap bites again. What was
/// wrong was letting someone set it HERE, where it reads as a promise about
/// how often they will post.
///
/// The web has no cadence UI at all; it captures these at onboarding and never
/// shows them again. So this is not mobile losing something the web has — it
/// is mobile no longer offering a choice the product cannot honour, which is
/// the thing the alignment work exists to fix.
///
/// What is left is live: `preferredTime` feeds the publish time, the chain
/// fire time, the daily mission and the calendar event.
class CadenceSection extends ConsumerStatefulWidget {
  const CadenceSection({required this.preferences, super.key});

  final UserPreferences preferences;

  @override
  ConsumerState<CadenceSection> createState() => _CadenceSectionState();
}

class _CadenceSectionState extends ConsumerState<CadenceSection> {
  /// The picked time, unsaved. A form draft like the text fields in the
  /// sections either side of this one — it means nothing until Save, and
  /// backing out is how you discard it.
  late TimeOfDay _time = _parseTime(widget.preferences.preferredTime);

  static TimeOfDay _parseTime(String raw) {
    final List<String> parts = raw.split(':');
    final int? hour = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final int? minute = parts.length > 1 ? int.tryParse(parts[1]) : null;
    // A malformed stored value must not crash the screen; 09:00 is the
    // server's own default.
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return const TimeOfDay(hour: 9, minute: 0);
    }
    return TimeOfDay(hour: hour, minute: minute);
  }

  static String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime() async {
    // Material's own picker. The kit has no time picker, and building one
    // would be a large surface with no web counterpart to align to.
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _save() async {
    final String? failure = await ref
        .read(settingsWriteControllerProvider.notifier)
        .saveMissionTime(_formatTime(_time));
    if (!mounted) return;
    showSettingsMessage(context, failure ?? 'Schedule updated.');
  }

  @override
  Widget build(BuildContext context) {
    final bool saving = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.missionTime),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SettingsSection(
          title: 'Time zone',
          boxed: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Your time zone',
                style: LandingType.body(
                  14,
                  weight: FontWeight.w700,
                  lineHeight: 18,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: LandingColors.glass,
                  border: Border.all(color: LandingColors.glassLine),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  widget.preferences.timezone,
                  style: LandingType.body(16, lineHeight: 22),
                ),
              ),
              const SizedBox(height: 8),
              // The web re-detects this with `Intl.DateTimeFormat()
              // .resolvedOptions().timeZone`, which hands back an IANA name.
              // Flutter has no IANA zone without a package —
              // `DateTime.now().timeZoneName` is an abbreviation ("IST"), and
              // writing that into the column would break the scheduler it
              // feeds. So the app shows the stored zone and does not offer
              // re-detection.
              const SettingsNote(
                'Detected from your device during setup. Change it from the '
                'web app if you have moved. Your lesson reminder comes between '
                '7 and 10 pm in this time zone.',
              ),
            ],
          ),
        ),
        SizedBox(height: SettingsSection.gap),
        SettingsSection(
          title: 'Daily mission time',
          lead: 'When should your mission directive hit your inbox?',
          boxed: false,
          child: Row(
            children: <Widget>[
              GhostButton(
                label: _formatTime(_time),
                icon: LandingIcons.clock,
                semanticLabel: 'Daily mission time, ${_formatTime(_time)}',
                onPressed: _pickTime,
              ),
              const Spacer(),
              PrimaryButton(
                label: saving ? 'Saving…' : 'Save',
                busy: saving,
                onPressed: saving ? null : _save,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// **Auto-post** — the daily-generation kill switch (the Posting board's
/// "Write my planned posts for me").
///
/// Live, via `PATCH /user/autopost-toggle`.
///
/// It goes through its own endpoint rather than the preferences PATCH because
/// it is not a preference: enabling stamps a resume time so the server's
/// auto-pause engine starts from a clean slate, re-arms the next generation
/// task, and clears stale "Auto-post paused" notifications. That is also why
/// `autoPostEnabled` is deliberately absent from the preferences schema — it
/// was not an oversight there, and adding it would skip all of the above.
class AutoPostSection extends ConsumerWidget {
  const AutoPostSection({required this.preferences, super.key});

  final UserPreferences preferences;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool enabled = preferences.autoPostEnabled;

    return SettingsSection(
      title: 'Auto-post',
      padded: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: SettingsSwitchRow(
          title: 'Write my planned posts for me',
          subtitle:
              'Plexa writes each planned post the day before and sends it '
              'for your approval.',
          value: enabled,
          onChanged: (bool next) => ref
              .read(preferencesControllerProvider.notifier)
              .setAutoPost(next),
        ),
      ),
    );
  }
}
