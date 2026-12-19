import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../../settings/application/settings_controllers.dart';
import '../../../settings/domain/settings_entities.dart';
import '../../application/profile_controllers.dart';

/// The signed-in Profile page — the dock's fifth section (the web's
/// `/profile`, the LandingProfile board): who you are, your public page, and
/// the way to Settings.
///
/// Every figure is read, never assumed: a fact still loading is left out
/// rather than drawn as a stand-in.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AccountIdentity? me = ref
        .watch(accountSnapshotProvider)
        .whenOrNull(data: (AccountSnapshot a) => a.user);
    final UserPreferences? prefs = ref
        .watch(preferencesControllerProvider)
        .whenOrNull(data: (UserPreferences p) => p);
    final PublicProfileSettings? page = ref
        .watch(publicProfileSettingsControllerProvider)
        .whenOrNull(data: (PublicProfileSettings s) => s);

    final String? name = (me?.name.trim().isNotEmpty ?? false)
        ? me!.name.trim()
        : null;
    final String? headline = (prefs?.headline?.trim().isNotEmpty ?? false)
        ? prefs!.headline!.trim()
        : null;
    final bool live = page != null && page.published && page.handle != null;

    return ColoredBox(
      color: LandingColors.black,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          LandingPanel(
            tone: PanelTone.night,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
            child: Column(
              children: <Widget>[
                AvatarFace(
                  size: 88,
                  url: me?.avatarUrl,
                  name: name,
                  ring: LandingColors.lavender,
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    name ?? 'Your profile',
                    textAlign: TextAlign.center,
                    style: LandingType.body(
                      28,
                      weight: FontWeight.w800,
                      em: -0.04,
                      height: 1.05,
                    ),
                  ),
                ),
                if (headline != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    headline,
                    textAlign: TextAlign.center,
                    style: LandingType.body(
                      15,
                      height: 1.6,
                      color: LandingColors.ink88,
                    ),
                  ),
                ],
                if (live) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    'plexaverse.com/${page.handle}',
                    style: LandingType.mono(13, color: LandingColors.ink62),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (page != null) ...<Widget>[
            LandingRow(
              label: 'Public profile',
              value: live ? 'On' : 'Off',
              valueColor: live ? LandingColors.live : LandingColors.ink62,
              onTap: () => context.push(ZaveRoutes.settings),
            ),
            const SizedBox(height: 12),
          ],
          LandingRow(
            label: 'Settings',
            chevron: true,
            onTap: () => context.push(ZaveRoutes.settings),
          ),
        ],
      ),
    );
  }
}
