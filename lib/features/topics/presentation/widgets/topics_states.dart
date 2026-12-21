import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// Zave has no icon-size scale. [ZaveChip] sizes a leading icon at 16, and
/// this matches it so the two read as the same size class.
const double kTopicsPillIcon = 16;

/// The inline banner the web keeps at the top of the Topics page.
///
/// **Green for a success, amber for a failure.** The web uses green and red;
/// Zave has no red at all, and amber is its "this needs your attention"
/// signal. The colour is carried by the dot and the text — the card's own
/// glass never changes, because a surface is not a status.
///
/// It auto-dismisses after three seconds, which is the web's `setTimeout`. The
/// timer lives in the page, not here, so this widget stays a pure function of
/// its inputs.
class TopicsBanner extends StatelessWidget {
  const TopicsBanner({required this.message, required this.isError, super.key});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final Color signal = isError ? LandingColors.error : LandingColors.live;

    return Semantics(
      liveRegion: true,
      child: LandingPanel(
        tone: PanelTone.glass,
        radius: 20,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: _Dot(signal),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: LandingType.body(
                  14,
                  weight: FontWeight.w600,
                  color: signal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Level 5 Goal: Define 3 Topics" — the roadmap nudge above the list.
///
/// The web paints this an indigo→green gradient panel with a gradient-text
/// counter. In Zave the colour has to mean something, so: the goal is not met
/// yet, which is the "waiting on you" state, which is amber; and the counter
/// takes [ZaveType.num], the periwinkle numeral role the system already uses
/// for exactly this kind of progress figure.
///
/// The card disappears at three topics, which is also when the roadmap step
/// fires — see `TopicsController`.
class TopicsGoalCard extends StatelessWidget {
  const TopicsGoalCard({required this.count, required this.target, super.key});

  final int count;
  final int target;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      tone: PanelTone.nightCorner,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const _Dot(LandingColors.xp),
              const SizedBox(width: 8),
              const Expanded(child: LandingLabel('LEVEL 5 GOAL', size: 12)),
              Text(
                '$count/$target',
                style: LandingType.mono(14, color: LandingColors.white),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Define $target Topics', style: LandingType.cardTitle),
          const SizedBox(height: 6),
          Text(
            'Define at least $target topics to build your content foundations.',
            style: LandingType.body(14, color: LandingColors.ink62),
          ),
        ],
      ),
    );
  }
}

/// "No topics yet" — the web's empty state.
class TopicsEmpty extends StatelessWidget {
  const TopicsEmpty({required this.onCreate, super.key});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => LandingPanel(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const LandingCardTitle(title: 'No topics yet'),
        const SizedBox(height: 8),
        Text(
          'Create your first topic to start generating content',
          style: LandingType.body(15, color: LandingColors.ink62),
        ),
        const SizedBox(height: 16),
        GhostButton(
          label: 'Create Topic',
          icon: LandingIcons.plus,
          onPressed: onCreate,
        ),
      ],
    ),
  );
}

/// The load-failed state.
///
/// Amber, not red: **Zave has no red at all**, and a fetch that failed is a
/// "needs attention" state rather than a destructive one.
class TopicsError extends StatelessWidget {
  const TopicsError({required this.onRetry, this.detail, super.key});

  final String? detail;
  final VoidCallback onRetry;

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
              LandingLabel('COULD NOT LOAD', size: 12, color: LandingColors.xp),
            ],
          ),
          const SizedBox(height: 12),
          Text('Your topics did not load.', style: LandingType.cardTitle),
          if (detail != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              detail!,
              style: LandingType.body(15, color: LandingColors.ink62),
            ),
          ],
          const SizedBox(height: 16),
          GhostButton(label: 'Try again', onPressed: onRetry),
        ],
      ),
    );
  }
}

/// The loading list.
///
/// The cards occupy the space their content will, so the layout does not
/// jump, under one [ZaveShimmer] sweep for the whole list.
class TopicsSkeleton extends StatelessWidget {
  const TopicsSkeleton({this.rows = 3, super.key});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return LandingSkeletonGroup(
      label: 'Loading your topics',
      child: Column(
        children: <Widget>[
          for (int i = 0; i < rows; i++) ...<Widget>[
            const LandingSkeleton(height: 120),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// A small status dot.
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
