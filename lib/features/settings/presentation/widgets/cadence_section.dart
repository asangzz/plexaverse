import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/settings_write_controller.dart';
import '../../domain/time_zones.dart';
import 'settings_page_kit.dart';
import 'settings_section.dart';

/// **Time zone** and **Daily mission time** — the App board's time zone
/// (chosen from every zone, as the web's `TimezoneField`), and when the daily
/// mission arrives.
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
          child: _TimeZoneField(saved: widget.preferences.timezone),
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

/// The web's `TimezoneField`: the saved zone, tapped to choose another from
/// every zone the app knows; saved at once ("Saved — India (IST)").
///
/// The web also offers "Use this device's time zone". Flutter reads the
/// phone's zone only as an abbreviation ("IST"), never an IANA name, so the
/// app cannot offer it without a plugin; the list is the way to change it.
class _TimeZoneField extends ConsumerWidget {
  const _TimeZoneField({required this.saved});

  final String saved;

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    final String? picked = await LandingSheet.show<String>(
      context,
      builder: (BuildContext _) => _TimeZoneSheet(saved: saved),
    );
    if (picked == null || picked == saved || !context.mounted) return;
    final String? failure = await ref
        .read(settingsWriteControllerProvider.notifier)
        .saveTimezone(picked);
    if (!context.mounted) return;
    showSettingsMessage(context, failure ?? 'Saved — ${timeZoneLabel(picked)}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool saving = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.timezone),
      ),
    );
    final String shown = saved.trim().isEmpty
        ? 'Choose your time zone'
        : timeZoneOption(saved);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Your time zone',
          style: LandingType.body(14, weight: FontWeight.w700, lineHeight: 18),
        ),
        const SizedBox(height: 8),
        LandingPressable(
          onTap: saving ? null : () => _choose(context, ref),
          semanticLabel: 'Your time zone, $shown. Change',
          builder: (BuildContext context, bool pressed) => ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: pressed ? LandingColors.ghostHover : LandingColors.glass,
                border: Border.all(color: LandingColors.glassLine),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      shown,
                      style: LandingType.body(
                        16,
                        lineHeight: 22,
                        color: saved.trim().isEmpty
                            ? LandingColors.ink62
                            : LandingColors.white,
                      ),
                    ),
                  ),
                  if (saving)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: LandingColors.white,
                      ),
                    )
                  else
                    const LandingIcon(
                      LandingIcons.chevronDown,
                      size: 18,
                      color: LandingColors.ink62,
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const SettingsNote(
          'Your lesson reminder comes between 7 and 10 pm in this time zone.',
        ),
      ],
    );
  }
}

/// Every zone, with a search box; pops with the one tapped.
class _TimeZoneSheet extends StatefulWidget {
  const _TimeZoneSheet({required this.saved});

  final String saved;

  @override
  State<_TimeZoneSheet> createState() => _TimeZoneSheetState();
}

class _TimeZoneSheetState extends State<_TimeZoneSheet> {
  late final List<String> _zones = timeZoneChoices(widget.saved);
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<String> words = _query.text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .toList();
    final List<String> shown = <String>[
      for (final String z in _zones)
        if (words.every(
          (String w) => timeZoneOption(z).toLowerCase().contains(w),
        ))
          z,
    ];
    return LandingSheet(
      title: 'Your time zone',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            label: 'Search time zones',
            hideLabel: true,
            placeholder: 'Search, e.g. Kolkata or London',
            controller: _query,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 360,
            child: shown.isEmpty
                ? const Align(
                    alignment: Alignment.topLeft,
                    child: SettingsNote('No time zone matches that.'),
                  )
                : ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (BuildContext context, int i) {
                      final String z = shown[i];
                      final bool selected = z == widget.saved;
                      return LandingPressable(
                        onTap: () => Navigator.of(context).pop(z),
                        selected: selected,
                        semanticLabel: timeZoneOption(z),
                        builder: (BuildContext context, bool pressed) =>
                            ExcludeSemantics(
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: pressed
                                      ? LandingColors.ghostHover
                                      : null,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        timeZoneOption(z),
                                        style: LandingType.body(
                                          15,
                                          weight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                          lineHeight: 20,
                                        ),
                                      ),
                                    ),
                                    if (selected)
                                      const LandingIcon(
                                        LandingIcons.check,
                                        size: 18,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
