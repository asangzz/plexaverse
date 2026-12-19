import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../plexa/presentation/widgets/plexa_clips.dart';
import '../../../plexa/presentation/widgets/plexa_mascot.dart';
import 'auth_parts.dart';

/// The signed-out entry screen: the mark and word, Plexa, the landing's
/// headline and its lead, and two ways in.
///
/// No board draws it — the sign-in boards' Back goes to "#welcome", and on
/// the web a phone's Back goes home. So it is the web's own words in the
/// kit: the landing's headline (`HERO_TITLE_LINES`), the lead without the
/// price sentence (`heroLead`'s international base — true in every country,
/// and the app does not know which one it is in), the plain "LinkedIn +
/// Business English" line the web shows when it has no levels to name, and
/// Plexa waving hello as she does beside the web's sign-in form. The
/// buttons keep their words.
class AuthWelcome extends StatelessWidget {
  const AuthWelcome({
    required this.onGoogle,
    required this.onEmail,
    this.googleBusy = false,
    this.notice,
    super.key,
  });

  final VoidCallback? onGoogle;
  final VoidCallback onEmail;
  final bool googleBusy;

  /// What the last Google attempt from here came to ("cancelled", a
  /// failure), drawn above the two ways in so it is read before trying
  /// again.
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    return LandingScaffold(
      bottomSafe: true,
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // Plexa takes what the words leave, between 140 and 240 tall.
          final double plexa = (constraints.maxHeight * 0.34).clamp(140, 240);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Semantics(
                  header: true,
                  label: 'Plexaverse',
                  excludeSemantics: true,
                  child: Row(
                    children: <Widget>[
                      const PlexaverseMark(),
                      const SizedBox(width: 4),
                      Text('Plexaverse', style: LandingType.wordmark),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: PlexaMascot(
                    clip: PlexaClip.hello,
                    clips: const <PlexaClip>[PlexaClip.hello],
                    height: plexa,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'LinkedIn + Business English',
                  style: LandingType.body(
                    14,
                    weight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: Text(
                    'Build a 1M\u2011follower LinkedIn brand '
                    'in 15 minutes a day.',
                    style: LandingType.display(36, em: -0.045, height: 1.02),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Plexa writes your LinkedIn posts in your voice, and short '
                  'daily levels teach you to sound like a leader.',
                  style: LandingType.body(
                    16,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
                if (notice != null) ...<Widget>[
                  const SizedBox(height: 16),
                  notice!,
                ],
              ],
            ),
          );
        },
      ),
      // The two ways in, pinned as the sign-in boards pin their action.
      bottom: AuthBar(
        children: <Widget>[
          AuthPrimaryPill(
            label: googleBusy ? 'Opening Google\u2026' : 'Sign in with Google',
            leading: const LandingIcon(LandingIcons.google),
            busy: googleBusy,
            onPressed: onGoogle,
          ),
          GhostButton(
            label: 'Sign in with Email',
            icon: LandingIcons.mail,
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: onEmail,
          ),
        ],
      ),
    );
  }
}
