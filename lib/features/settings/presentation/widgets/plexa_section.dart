import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import 'settings_page_kit.dart';

/// **Plexa** — the way into the Duolingo-style Plexaverse while it is being
/// built (`/plexa`, [ZaveRoutes.plexa]).
///
/// Shown to everyone. On the web the same screen is still admin-only in the
/// sidebar; the app opened it up first, deliberately, so it can be tried on
/// real accounts while the rest of the experience is built.
class PlexaSection extends StatelessWidget {
  const PlexaSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: 'Plexa',
      rows: <Widget>[
        SettingsNavRow(
          glyph: SettingsGlyphs.play,
          leading: const Padding(
            padding: EdgeInsets.all(8),
            child: Image(
              image: AssetImage('assets/branding/logo_mark.png'),
              fit: BoxFit.contain,
            ),
          ),
          label: 'Meet Plexa',
          onTap: () => context.push(ZaveRoutes.plexa),
        ),
      ],
    );
  }
}
