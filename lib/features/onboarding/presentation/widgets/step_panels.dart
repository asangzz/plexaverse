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

/// The save failed — the web's finalise `StateCard` on a phone
/// (LandingOnbResume "Setup could not be saved"): the alert mark and "I
/// couldn’t save your setup.", the red "Not saved yet" chip, why and where
/// the answers are, then "Try again" across and the way out under it.
///
/// With the answers kept on this phone the way out is "Finish later"; when
/// they could not be kept it is the web's "Leave setup for now".
class FinaliseErrorCard extends StatelessWidget {
  const FinaliseErrorCard({
    required this.body,
    required this.onRetry,
    required this.onSkip,
    this.onFinishLater,
    super.key,
  });

  /// Why, then where the answers are (`finishFailureBody`).
  final String body;
  final VoidCallback onRetry;
  final VoidCallback onSkip;

  /// Set when the answers are kept on this phone.
  final VoidCallback? onFinishLater;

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
            body,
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
              child: onFinishLater != null
                  ? GhostButton(label: 'Finish later', onPressed: onFinishLater)
                  : GhostButton(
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

/// "Finish later" (LandingOnbResume): Plexa, "Saved for later." at 28px,
/// the line, and the bottom band with Log out full width and "Try again
/// now" under it — the web's `FinishLaterScreen`.
class FinishLaterScreen extends StatelessWidget {
  const FinishLaterScreen({
    required this.onLogout,
    required this.onRetry,
    super.key,
  });

  final VoidCallback onLogout;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(width: 96, child: PlexaArt(PlexaArt.shoutout)),
                const SizedBox(height: 14),
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    'Saved for later.',
                    style: LandingType.display(28, em: -0.04, height: 1.08),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Your answers are kept on this phone. Setup reopens here, at '
                  'Finishing up, the next time you sign in on it.',
                  style: LandingType.body(
                    15,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: LandingColors.black,
            border: Border(top: BorderSide(color: LandingColors.hairline)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                PrimaryButton(
                  label: 'Log out',
                  size: LandingButtonSize.lg,
                  expand: true,
                  onPressed: onLogout,
                ),
                const SizedBox(height: 6),
                Center(
                  child: QuietButton(
                    label: 'Try again now',
                    onPressed: onRetry,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// What is already behind someone who came back (LandingOnbResume): the
/// "Done so far" lines in a glass panel, read from what the server holds,
/// then the "Welcome back · signed in again" divider. With no lines (a
/// finish kept on this phone) the divider alone — the web's `ResumeHeader`.
class ResumeHeader extends StatelessWidget {
  const ResumeHeader({required this.lines, super.key});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final Widget divider = ExcludeSemantics(
      child: Row(
        children: <Widget>[
          const Expanded(child: Divider(color: LandingColors.hairline)),
          const SizedBox(width: 10),
          Flexible(
            flex: 3,
            child: Text(
              'Welcome back · signed in again',
              textAlign: TextAlign.center,
              style: LandingType.mono(
                12,
                lineHeight: 18,
                color: LandingColors.ink50,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Divider(color: LandingColors.hairline)),
        ],
      ),
    );
    if (lines.isEmpty) return divider;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LandingPanel(
          tone: PanelTone.glass,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Semantics(
            container: true,
            label: 'Done so far',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Done so far',
                  style: LandingType.mono(
                    13,
                    lineHeight: 18,
                    color: LandingColors.ink62,
                  ),
                ),
                for (final String line in lines) ...<Widget>[
                  const SizedBox(height: 9),
                  Row(
                    children: <Widget>[
                      const LandingIcon(
                        LandingIcons.check,
                        size: 14,
                        color: LandingColors.live,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          line,
                          style: LandingType.body(
                            14,
                            height: 1.5,
                            color: LandingColors.ink88,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        divider,
      ],
    );
  }
}
