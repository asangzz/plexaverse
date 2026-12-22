import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/settings_write_controller.dart';
import 'settings_section.dart';

/// **Profile Details** — the web's first Settings section.
///
/// Two fields that between them decide how every generated post introduces the
/// user: the profession the AI writes *as*, and the headline it writes *under*.
/// The Profile board's (LandingSettingsProfile) labels and sentence.
class ProfileSection extends ConsumerStatefulWidget {
  const ProfileSection({required this.preferences, super.key});

  final UserPreferences preferences;

  @override
  ConsumerState<ProfileSection> createState() => _ProfileSectionState();
}

class _ProfileSectionState extends ConsumerState<ProfileSection> {
  late final TextEditingController _profession = TextEditingController(
    text: widget.preferences.profession ?? '',
  );
  late final TextEditingController _headline = TextEditingController(
    text: widget.preferences.headline ?? '',
  );

  /// The last save went through — the board's "Saved" beside the button,
  /// until the next edit.
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    void edited() {
      if (_saved) setState(() => _saved = false);
    }

    _profession.addListener(edited);
    _headline.addListener(edited);
  }

  @override
  void dispose() {
    _profession.dispose();
    _headline.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String? failure = await ref
        .read(settingsWriteControllerProvider.notifier)
        .saveProfile(
          profession: _profession.text.trim(),
          headline: _headline.text.trim(),
        );
    if (!mounted) return;
    if (failure != null) {
      showSettingsMessage(context, failure);
      return;
    }
    setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final bool saving = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.profile),
      ),
    );

    return SettingsSection(
      title: 'Profile details',
      lead: 'Plexa writes your posts for this role and this headline.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            controller: _profession,
            label: 'Profession or title',
            placeholder: 'e.g. Mobile app developer',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          LandingField(
            controller: _headline,
            label: 'LinkedIn headline',
            placeholder: 'e.g. I build apps people open every day',
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 16),
          // The web's row: Save changes, then the headline chat beside it.
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              PrimaryButton(
                label: saving ? 'Saving…' : 'Save changes',
                size: LandingButtonSize.lg,
                busy: saving,
                onPressed: saving ? null : _save,
              ),
              QuietButton(
                label: 'Write a better headline with Plexa',
                onPressed: () => context.push(ZaveRoutes.roadmapHeadlineHook),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              if (_saved)
                Semantics(
                  liveRegion: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: LandingColors.live,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Saved',
                        style: LandingType.body(14, color: LandingColors.ink88),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
