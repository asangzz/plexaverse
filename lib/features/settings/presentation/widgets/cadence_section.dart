import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/settings_write_controller.dart';
import '../../domain/time_zones.dart';
import 'settings_page_kit.dart';
import 'settings_section.dart';

/// **Time zone** — the App screen's time zone (chosen from every zone, as the
/// web's `TimezoneField`).
///
/// ## Why there is no mission time and no cadence here
///
/// The web's App screen dropped its "Mission Schedule": it has handed out no
/// daily missions since 12 Nov 2026 (components/settings/screens/
/// AppSettings.tsx). The app follows the web, so the "Daily mission time" row
/// is not drawn either. The stored `preferredTime` is left as it is — the
/// field, its API and the write are untouched; only the row is gone.
///
/// POSTS PER WEEK and PUBLISHING DAYS were dropped earlier: `preferredDays`
/// is read by nothing, and `postsPerWeek` only by the planner's maintenance
/// mode, which a two-post week makes a no-op. The web has no cadence UI.
class CadenceSection extends StatelessWidget {
  const CadenceSection({required this.preferences, super.key});

  final UserPreferences preferences;

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: 'Time zone',
      boxed: false,
      child: _TimeZoneField(saved: preferences.timezone),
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

  /// The web's AutoPostSection: on at once; off only after "Pause
  /// auto-post?" — then the line that says what happened.
  Future<void> _apply(BuildContext context, WidgetRef ref, bool next) async {
    if (!next) {
      final bool ok = await showLandingConfirm(
        context,
        title: 'Pause auto-post?',
        description:
            'Plexa stops writing your planned posts. Nothing already written '
            'is deleted.',
        confirmLabel: 'Yes, pause',
        cancelLabel: 'Keep it on',
      );
      if (!ok || !context.mounted) return;
    }
    await ref.read(preferencesControllerProvider.notifier).setAutoPost(next);
    if (!context.mounted) return;
    final bool? now = ref
        .read(preferencesControllerProvider)
        .value
        ?.autoPostEnabled;
    showSettingsMessage(
      context,
      now != next
          ? 'Could not change auto-post. Try again.'
          : next
          ? 'On. Your next planned post will be ready the day before.'
          : 'Paused. Turn it back on any time.',
    );
  }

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
              'Plexa writes each planned post the day before and sends it to '
              'you for approval. Off stops it writing (and spending on AI) '
              'until you turn it back on.',
          value: enabled,
          onChanged: (bool next) => _apply(context, ref, next),
        ),
      ),
    );
  }
}

/// The web's `TimezoneField`: the saved zone, tapped to choose another from
/// every zone the app knows; saved at once ("Saved — India (IST)").
///
/// "Use this device's time zone", as the web offers it, whenever the phone's
/// zone can be named. Dart gives the phone's zone only as an abbreviation and
/// an offset ("IST", +5:30), never an IANA name, so [deviceTimeZone] maps
/// them to the one zone they fit — and offers nothing when they fit several
/// (EST, CET …) rather than guess.
class _TimeZoneField extends ConsumerWidget {
  const _TimeZoneField({required this.saved});

  final String saved;

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    final String? picked = await LandingSheet.show<String>(
      context,
      builder: (BuildContext _) => _TimeZoneSheet(saved: saved),
    );
    if (picked == null || picked == saved || !context.mounted) return;
    await _save(context, ref, picked);
  }

  Future<void> _save(BuildContext context, WidgetRef ref, String zone) async {
    final String picked = zone;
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
    final DateTime now = DateTime.now();
    final String? device = deviceTimeZone(
      abbreviation: now.timeZoneName,
      offset: now.timeZoneOffset,
    );
    // The web shows the offer while the device's zone differs from the saved
    // one; a saved alias of the same zone (Asia/Calcutta) counts as the same.
    final String? detected =
        device == null ||
            sameTimeZoneNow(
              saved,
              abbreviation: now.timeZoneName,
              offset: now.timeZoneOffset,
            )
        ? null
        : device;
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
        if (detected != null) ...<Widget>[
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                'This device is on ${timeZoneOption(detected)}.',
                style: LandingType.body(14, color: LandingColors.ink62),
              ),
              GhostButton(
                label: 'Use this device’s time zone',
                busy: saving,
                onPressed: saving ? null : () => _save(context, ref, detected),
              ),
            ],
          ),
        ],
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
