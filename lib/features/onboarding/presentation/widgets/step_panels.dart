import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import 'onboarding_chrome.dart';
import 'onboarding_glyphs.dart';

/// The LinkedIn step for a personal brand — the web's `LinkedInAsks` and its
/// Connect pill, as the live phone layout draws them: what LinkedIn's screen
/// will ask to allow, and why each, so its permission screen holds no
/// surprise; then the one way on.
///
/// The live web is followed over LandingOnbLinkedIn (which has two rows and
/// a lock note): the posting permission is the one people hesitate at, so
/// it is named. The note says what the app does — LinkedIn opens in the
/// browser and comes back — rather than the web's "in this tab".
class LinkedInConnectPanel extends StatelessWidget {
  const LinkedInConnectPanel({
    required this.onConnect,
    this.onLater,
    this.busy = false,
    super.key,
  });

  final VoidCallback onConnect;

  /// "I'll connect later" — only after an attempt has actually failed.
  final VoidCallback? onLater;

  /// LinkedIn is open: the pill holds still until it comes back.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        OnboardingPanel(
          children: <Widget>[
            const OnboardingPanelLabel('LinkedIn will ask you to allow'),
            const OnboardingNoteRow(
              glyph: OnboardingGlyphs.user,
              title: 'Your name and photo',
              why: 'So you can see which account is connected.',
            ),
            const OnboardingNoteRow(
              glyph: OnboardingGlyphs.mail,
              title: 'Your email address',
              why: 'LinkedIn sends it with your sign-in.',
            ),
            const OnboardingNoteRow(
              glyph: OnboardingGlyphs.pen,
              title: 'Posting on your behalf',
              why: 'So I can publish the posts I write for you.',
            ),
            OnboardingPanelFoot(
              child: Text(
                'LinkedIn opens in your browser, then brings you back here. '
                'Your posts go out through this connection.',
                style: LandingType.body(
                  13,
                  height: 1.55,
                  color: LandingColors.ink62,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OnboardingWidePill(
          label: 'Connect LinkedIn',
          icon: OnboardingGlyphs.linkedin,
          busy: busy,
          onPressed: busy ? null : onConnect,
        ),
        if (onLater != null) ...<Widget>[
          const SizedBox(height: 12),
          Center(
            child: GhostButton(label: "I'll connect later", onPressed: onLater),
          ),
        ],
      ],
    );
  }
}

/// Finishing up — the web's `PhoneFinishPanel`, as LandingOnbFinish draws it
/// while the setup is saved: what is being prepared, each with why, the
/// posts marked "Later"; the notification note under a hairline; and the
/// "Setting things up…" status under the panel.
///
/// Every row says "Next": the app moves on to the levels the moment the save
/// lands, so it never shows a row as under way.
class FinishPanel extends StatelessWidget {
  const FinishPanel({super.key});

  static const List<(String, String, bool)> _rows = <(String, String, bool)>[
    ('Your roadmap', 'Your 1000-day journey, phase by phase.', false),
    (
      'This week’s topic',
      'One problem from your field. The whole week is about it.',
      false,
    ),
    (
      'Thursday’s article',
      'Your newsletter. I write it before the posts, and each post is one '
          'part of it.',
      false,
    ),
    (
      'Your posts',
      'Monday, Wednesday and Friday. Each one is written the day before it '
          'goes out.',
      true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        OnboardingPanel(
          children: <Widget>[
            const OnboardingPanelLabel('What I’m preparing'),
            for (final (String title, String why, bool later) in _rows)
              _PrepRow(title: title, why: why, later: later),
            OnboardingPanelFoot(
              child: Text(
                'You’ll get a notification when your week is planned.',
                style: LandingType.body(
                  13,
                  height: 1.55,
                  color: LandingColors.ink62,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const DockHint(text: 'Setting things up…'),
      ],
    );
  }
}

class _PrepRow extends StatelessWidget {
  const _PrepRow({required this.title, required this.why, required this.later});

  final String title;
  final String why;
  final bool later;

  @override
  Widget build(BuildContext context) {
    final String status = later ? 'Later' : 'Next';
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: later
                ? const LandingIcon(
                    LandingIcons.clock,
                    size: 16,
                    color: LandingColors.ink50,
                  )
                : const OnboardingRing(spinning: false),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        title,
                        style: LandingType.body(
                          15,
                          weight: FontWeight.w700,
                          height: 1.45,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      status,
                      style: LandingType.mono(
                        13,
                        lineHeight: 18,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  why,
                  style: LandingType.body(
                    14,
                    height: 1.5,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The save failed — the web's finalise `StateCard` on a phone: the alert
/// mark and "I couldn’t save your setup.", the red "Not saved yet" chip,
/// where the answers are, then "Try again" across and the way out under it.
///
/// Plexa's line above names the reason; the card says what is kept. The way
/// out is the web's "Leave setup for now", echoed as the user's message too.
class FinaliseErrorCard extends StatelessWidget {
  const FinaliseErrorCard({
    required this.onRetry,
    required this.onSkip,
    super.key,
  });

  final VoidCallback onRetry;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return OnboardingPanel(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: LandingColors.glass,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: LandingColors.glassLine),
              ),
              child: const LandingIcon(
                LandingIcons.alert,
                size: 18,
                color: LandingColors.ink88,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Semantics(
                  header: true,
                  child: Text(
                    'I couldn’t save your setup.',
                    style: LandingType.display(20, em: -0.03, height: 1.2),
                  ),
                ),
              ),
            ),
          ],
        ),
        const Align(
          alignment: Alignment.centerLeft,
          child: LandingChip(label: 'Not saved yet', dot: LandingColors.red),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            'Your answers are still here while this screen stays open.',
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PrimaryButton(
              label: 'Try again',
              size: LandingButtonSize.lg,
              expand: true,
              onPressed: onRetry,
            ),
            const SizedBox(height: 6),
            Center(
              child: GhostButton(
                label: 'Leave setup for now',
                onPressed: onSkip,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
