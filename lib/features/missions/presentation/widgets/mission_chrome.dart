import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/mission_form_state.dart';

/// The page every `/roadmap/*` mission sits in: the kit's black scaffold, a
/// back header, the mission's name as the page title, then [children].
class MissionPage extends StatelessWidget {
  const MissionPage({
    required this.title,
    required this.children,
    this.backLabel = 'Back to roadmap',
    this.onBack,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final String backLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => LandingScaffold(
    header: LandingBackHeader(backLabel: backLabel, onBack: onBack),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: <Widget>[
        LandingPageTitle(title),
        const SizedBox(height: 16),
        ...children,
      ],
    ),
  );
}

/// The glass card every mission section sits in.
class MissionCard extends StatelessWidget {
  const MissionCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 24,
    padding: padding,
    child: child,
  );
}

/// A small status dot.
class MissionDot extends StatelessWidget {
  const MissionDot(this.color, {super.key});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// The quiet sentence under a heading.
TextStyle get missionBodyStyle =>
    LandingType.body(15, height: 1.55, color: LandingColors.ink62);

/// The small print.
TextStyle get missionCaptionStyle =>
    LandingType.body(13, height: 1.45, color: LandingColors.ink50);

/// A row's name.
TextStyle get missionLabelStyle =>
    LandingType.body(15, weight: FontWeight.w600, height: 1.4);

/// A numbered step's number.
TextStyle get missionNumberStyle =>
    LandingType.mono(13, color: LandingColors.lavender);

/// The header every `/roadmap/*` mission shares, under the page title.
///
/// There is no reward pill any more. It promised "Reward: N XP", and roadmap
/// steps award nothing since wallet XP was retired; "XP" now means only the
/// contest score.
class MissionHeader extends StatelessWidget {
  const MissionHeader({
    required this.subtitle,
    required this.level,
    required this.step,
    required this.totalSteps,
    this.title,
    super.key,
  });

  /// The mission's name, or null when the [MissionPage] already carries it
  /// as the page title.
  ///
  /// Null is the normal case now. These screens used to wear the name twice —
  /// a compact bar reading "Headline Hook" over a body h2 reading "The
  /// Headline Hook", and on Banner Blueprint the two were the same string
  /// exactly. The name belongs in the header, where it collapses out of the
  /// way once you start reading; repeating it here would put the screen back
  /// to two names, which is the thing the expanded header was added to fix.
  ///
  /// The kicker stays regardless: "LEVEL 1 · STEP 3 OF 7" is a fact about the
  /// step, not a second title.
  final String? title;

  final String subtitle;
  final int level;
  final int step;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LandingLabel('Level $level · Step $step of $totalSteps', size: 13),
        const SizedBox(height: 10),
        if (title != null) ...<Widget>[
          Text(
            title!,
            style: LandingType.display(24, weight: FontWeight.w700, em: -0.02),
          ),
          const SizedBox(height: 10),
        ],
        Text(
          subtitle,
          style: LandingType.body(16, height: 1.55, color: LandingColors.ink62),
        ),
      ],
    );
  }
}

/// The inline banner the mission pages use instead of a toast.
///
/// The web renders it in the card footer, immediately above the action it
/// relates to, which is where the user is already looking.
class MissionMessage extends StatelessWidget {
  const MissionMessage({required this.text, required this.tone, super.key});

  final String text;
  final MissionTone tone;

  @override
  Widget build(BuildContext context) {
    final Color color = tone == MissionTone.success
        ? LandingColors.live
        : LandingColors.error;

    return Semantics(
      liveRegion: true,
      child: LandingPanel(
        tone: PanelTone.glass,
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: MissionDot(color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: LandingType.body(14, height: 1.45, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A live counter badge — "2/3 Paragraphs", "412 Characters", "180 / 220".
///
/// Its dot turns green once its threshold is met: this requirement is DONE.
class MissionBadge extends StatelessWidget {
  const MissionBadge({required this.label, required this.met, super.key});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) => LandingChip(
    label: label,
    dot: met ? LandingColors.live : LandingColors.ink45,
  );
}

/// The retryable failure card shared by all four screens in this slice.
class MissionErrorCard extends StatelessWidget {
  const MissionErrorCard({
    required this.title,
    required this.detail,
    required this.onRetry,
    super.key,
  });

  final String title;
  final String detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MissionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LandingChip(label: 'Could not load', dot: LandingColors.error),
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Text(
              title,
              style: LandingType.body(17, weight: FontWeight.w700, height: 1.3),
            ),
          ),
          const SizedBox(height: 8),
          Text(detail, style: missionBodyStyle),
          const SizedBox(height: 16),
          GhostButton(label: 'Try again', onPressed: onRetry),
        ],
      ),
    );
  }
}

/// A block used while a section loads — the kit's skeleton.
class MissionSkeleton extends StatelessWidget {
  const MissionSkeleton({required this.height, super.key});

  final double height;

  @override
  Widget build(BuildContext context) =>
      LandingSkeleton(height: height, radius: 24);
}
