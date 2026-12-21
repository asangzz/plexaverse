import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/engagement_repository.dart';

/// The loading list for either habit screen.
///
/// The cards occupy the space their content will, so nothing jumps when the
/// batch lands; one group announces the load to a screen reader.
class EngagementSkeleton extends StatelessWidget {
  const EngagementSkeleton({this.rows = 3, super.key});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return LandingSkeletonGroup(
      label: 'Loading today’s list',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LandingSkeleton(width: 120),
          const SizedBox(height: 12),
          const LandingSkeleton(width: 260, height: 30),
          const SizedBox(height: 24),
          for (int i = 0; i < rows; i++) ...<Widget>[
            const LandingSkeleton(height: 132),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// A small coloured dot before a label.
class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// The card both habit screens show when a generation is refused.
///
/// One widget with three branches rather than three call sites, because the
/// branch is the whole point: a user without a plan, a user at today's limit
/// and a user with an empty profile need different sentences and different
/// buttons, and collapsing them
/// into one "something went wrong" is how a user ends up on the pricing page
/// to fix a missing job title.
///
/// Gold, never red: none of these is destructive — each is a state the user
/// can walk out of.
class EngagementBlocked extends StatelessWidget {
  const EngagementBlocked({
    required this.failure,
    required this.onRetry,
    required this.onSeePlans,
    required this.onCompleteProfile,
    super.key,
  });

  final EngagementFailure failure;
  final VoidCallback onRetry;
  final VoidCallback onSeePlans;
  final VoidCallback onCompleteProfile;

  @override
  Widget build(BuildContext context) {
    final (
      String kicker,
      String title,
      String body,
      Widget? action,
    ) = switch (failure.kind) {
      EngagementBlock.needsPlan => (
        'NEEDS A PLAN',
        'This is part of a plan',
        failure.refusal?.message ??
            failure.message ??
            'Daily suggestions come with a Plexaverse plan.',
        PrimaryButton(label: 'See plans', onPressed: onSeePlans),
      ),
      // No button: the only remedy is time, and the line under the title
      // says how much. "Try again" would be refused the same way.
      EngagementBlock.limitReached => (
        'LIMIT REACHED',
        failure.refusal?.backAtLabel() ?? 'Back soon',
        failure.refusal?.message ??
            failure.message ??
            "You've used this feature's limit for now.",
        null,
      ),
      EngagementBlock.profileIncomplete => (
        'PROFILE INCOMPLETE',
        'We need to know what you do',
        'Add your headline or profession in settings, and this screen can find '
            'people worth reaching out to. Without it the list would be '
            'generic, so nothing was generated.',
        GhostButton(label: 'Complete profile', onPressed: onCompleteProfile),
      ),
      EngagementBlock.unavailable => (
        'COULD NOT LOAD',
        'That did not come back',
        failure.message ??
            'The connection dropped, or the model refused. Try again.',
        GhostButton(label: 'Try again', onPressed: onRetry),
      ),
    };

    return LandingPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const _Dot(LandingColors.xp),
              const SizedBox(width: 8),
              LandingLabel(kicker, size: 12, color: LandingColors.xp),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: LandingType.cardTitle),
          const SizedBox(height: 8),
          Text(body, style: LandingType.body(15, color: LandingColors.ink62)),
          if (action != null) ...<Widget>[const SizedBox(height: 16), action],
        ],
      ),
    );
  }
}

/// "Today's set — come back any time, it's free until tomorrow."
///
/// The web's cached-batch notice, and worth keeping: the screen auto-generates
/// on open, so a user who does not know about the daily cache reasonably
/// assumes every visit counts against their plan's limit.
class CachedBatchNote extends StatelessWidget {
  const CachedBatchNote({super.key});

  @override
  Widget build(BuildContext context) => Text(
    "Today's set — come back any time, it stays until tomorrow.",
    style: LandingType.body(13, color: LandingColors.ink55),
  );
}

/// The "new set" control, disabled, with the reason said out loud.
///
/// The web offers a regenerate ("↺ New set") behind a confirm. The
/// mobile route at `app/api/mobile/v1/ai/{comments,connections}/route.ts` never
/// forwards a `force` flag to the service, so the request would be accepted,
/// ignored, and answered with today's cached batch. A button that spends
/// nothing and changes nothing is worse than no button, and a silently
/// swallowed no-op is the exact failure mode this codebase's API layer was
/// rebuilt to stop — so the control renders, disabled, saying why.
class NewSetUnavailable extends StatelessWidget {
  const NewSetUnavailable({super.key});

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 20,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'New set',
            style: LandingType.body(
              15,
              weight: FontWeight.w600,
              color: LandingColors.ink45,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Asking for a different set is not available on mobile yet. '
            "Today's set is here whenever you come back.",
            style: LandingType.body(13, color: LandingColors.ink55),
          ),
        ],
      ),
    );
  }
}

/// "How it works", plus the one thing this app cannot do.
///
/// The web's four numbered steps assume its `LinkedInWebviewPanel`: a drawer
/// that opens LinkedIn's own search beside the list. **This build has no URL
/// launcher and no webview**, so that drawer cannot be ported and step two of
/// the web's list would be a lie. The steps are restated for what actually
/// happens on a phone — copy here, switch to LinkedIn — and the missing
/// capability is named rather than papered over.
class HowItWorksCard extends StatelessWidget {
  const HowItWorksCard({required this.steps, required this.handoff, super.key});

  final List<String> steps;

  /// The one-line version of what the user does after copying.
  final String handoff;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LandingLabel('HOW IT WORKS', size: 12),
          const SizedBox(height: 16),
          for (int i = 0; i < steps.length; i++) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 28,
                  child: Text(
                    '${i + 1}',
                    style: LandingType.mono(14, color: LandingColors.ink55),
                  ),
                ),
                Expanded(
                  child: Text(
                    steps[i],
                    style: LandingType.body(14, color: LandingColors.ink62),
                  ),
                ),
              ],
            ),
            if (i < steps.length - 1) const SizedBox(height: 12),
          ],
          const SizedBox(height: 16),
          LandingPanel(
            tone: PanelTone.glass,
            radius: 16,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: _Dot(LandingColors.xp),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    handoff,
                    style: LandingType.body(14, color: LandingColors.ink62),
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

/// The gold rule box on `/connections`.
///
/// Kept verbatim in substance because it is the single most expensive thing a
/// user can get wrong here: LinkedIn's free plan caps personalised connection
/// notes at roughly five a week, and spending them on accounts that cannot
/// receive them wastes the whole week's allowance.
class FreePlanRuleCard extends StatelessWidget {
  const FreePlanRuleCard({super.key});

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              _Dot(LandingColors.xp),
              SizedBox(width: 8),
              Flexible(
                child: LandingLabel(
                  'LINKEDIN FREE PLAN RULE',
                  size: 12,
                  color: LandingColors.xp,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Send these personalised notes only to Premium accounts — the ones '
            'with the gold badge. For ordinary accounts, send the request with '
            'no note at all.',
            style: LandingType.body(15, color: LandingColors.ink62),
          ),
        ],
      ),
    );
  }
}
