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
      boxed: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            controller: _profession,
            label: 'Profession or title',
            placeholder: 'e.g. Mobile Application Developer',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          LandingField(
            controller: _headline,
            label: 'LinkedIn headline',
            placeholder: 'e.g. Building next-gen apps',
            textInputAction: TextInputAction.done,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: QuietButton(
              label: 'Write a better one with Plexa',
              onPressed: () => context.push(ZaveRoutes.roadmapHeadlineHook),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              PrimaryButton(
                label: saving ? 'Saving…' : 'Save changes',
                size: LandingButtonSize.lg,
                busy: saving,
                onPressed: saving ? null : _save,
              ),
              const SizedBox(width: 14),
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

/// **Brand** — personal or company.
///
/// A deliberate addition. The web sets `brandType` during onboarding and never
/// offers it again, so a user who picked wrong has to ask support. It is one
/// PATCH against a field the mobile API already accepts, and it decides which
/// navigation, which compose screen and which half of this page the user sees —
/// which makes hiding it the expensive choice, not the safe one.
class BrandTypeSection extends ConsumerWidget {
  const BrandTypeSection({required this.preferences, super.key});

  final UserPreferences preferences;

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    String brandType,
  ) async {
    final SettingsWriteController writes = ref.read(
      settingsWriteControllerProvider.notifier,
    );
    // The chips are already nulled while a save is open; this is the second
    // belt the original carried, kept because a chip tap is the save here.
    if (writes.isBusy(SettingsWrite.brandType)) return;
    if (brandType == preferences.brandType) return;
    final String? failure = await writes.saveBrandType(brandType);
    if (!context.mounted) return;
    showSettingsMessage(
      context,
      failure ??
          (brandType == 'company'
              ? 'Switched to your company brand.'
              : 'Switched to your personal brand.'),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? current = preferences.brandType;
    final bool saving = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.brandType),
      ),
    );

    return SettingsSection(
      title: 'Brand',
      lead:
          'Who Plexaverse writes for. This decides your navigation, your '
          'compose screen, and which sections appear below.',
      boxed: false,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          ChipToggle(
            label: 'Personal',
            pressed: current == 'personal',
            onPressed: saving ? null : () => _select(context, ref, 'personal'),
          ),
          ChipToggle(
            label: 'Company',
            pressed: current == 'company',
            onPressed: saving ? null : () => _select(context, ref, 'company'),
          ),
        ],
      ),
    );
  }
}
