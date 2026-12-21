import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';
import '../../application/discover_controllers.dart';

/// Discover's compass — a private glyph: the kit has none, and this is the
/// only screen that uses it (the Menu row and the levels' shortcut).
const LandingGlyph kDiscoverGlyph = LandingGlyph(
  '<circle cx="12" cy="12" r="10"/>'
  '<path d="M16.24 7.76l-2.12 6.36-6.36 2.12 2.12-6.36z"/>',
);

/// "Today’s comments · 2 of 5 · 40 XP" with a pip per comment
/// (LandingDiscover's strip).
class DiscoverTodayStrip extends StatelessWidget {
  const DiscoverTodayStrip({required this.today, this.onOpenLevel, super.key});

  final DiscoverToday today;
  final VoidCallback? onOpenLevel;

  @override
  Widget build(BuildContext context) {
    final int of = today.of;
    final int sent = today.sent.clamp(0, of);
    final int left = (of - sent).clamp(0, of);
    final bool half = today.discoverHalf != null;
    final String label = half
        ? 'Today’s comments from Discover'
        : 'Today’s valuable comments';
    // Not a day the comments level is on offer (or not in a round): no
    // count, only why (the web's TodayCard).
    if (!today.levelOpen) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: LandingType.mono(12, color: LandingColors.ink62),
            ),
            const SizedBox(height: 8),
            Text(
              'Comments count toward your levels on days they offer “Post 10 '
              'valuable comments”. They still help your network today.',
              style: LandingType.small,
            ),
          ],
        ),
      );
    }
    return Semantics(
      container: true,
      label: '$sent of $of comments counted today',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    style: LandingType.mono(12, color: LandingColors.ink62),
                  ),
                ),
                Text(
                  '$sent of $of',
                  style: LandingType.body(14, weight: FontWeight.w700),
                ),
                if (today.perComment > 0)
                  Text(
                    ' · ${sent * today.perComment} XP',
                    style: LandingType.body(
                      14,
                      weight: FontWeight.w700,
                      color: LandingColors.xp,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ExcludeSemantics(
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < of; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: i < sent
                              ? LandingColors.lavender
                              : LandingColors.tickOff,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              left > 0
                  ? '$left more today, ${today.perComment} XP each. One per '
                        'member a day.'
                  : half
                  ? 'All $of from Discover are in for today. Your own '
                        'comments are on the comments level.'
                  : 'All $of are in for today. You can still comment — it '
                        'helps your network — it just won’t count.',
              style: LandingType.small,
            ),
            if (onOpenLevel != null) ...<Widget>[
              const SizedBox(height: 6),
              QuietButton(
                label: 'Open today’s comments level',
                onPressed: onOpenLevel,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The three steps, quietly, beside the feed.
class DiscoverHowItWorks extends StatelessWidget {
  const DiscoverHowItWorks({super.key});

  static const List<String> _steps = <String>[
    'Tap Comment — Plexa drafts something specific.',
    'Copy & open LinkedIn, paste and post it.',
    'Come back and tap “I’ve posted it”.',
  ];

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 20,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'How it works',
          style: LandingType.body(15, weight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        for (int i = 0; i < _steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('${i + 1}. ${_steps[i]}', style: LandingType.small),
          ),
        const SizedBox(height: 10),
        Text(kDiscoverCountsLine, style: LandingType.small),
        const SizedBox(height: 12),
        const WatchHow(
          guide: GuideId.discoverComment,
          variant: WatchHowVariant.pill,
        ),
      ],
    ),
  );
}

/// The viewer reads without being shown.
class DiscoverNotShownLine extends StatelessWidget {
  const DiscoverNotShownLine({required this.onShowMe, super.key});

  final VoidCallback onShowMe;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 20,
    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(kDiscoverNotShownLine, style: LandingType.small),
        QuietButton(label: 'Show me in Discover', onPressed: onShowMe),
      ],
    ),
  );
}

/// A read that failed, with a way to try again.
class DiscoverLoadFailed extends StatelessWidget {
  const DiscoverLoadFailed({required this.onRetry, this.message, super.key});

  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: <Widget>[
        Text(
          message ?? 'Discover could not load just now.',
          textAlign: TextAlign.center,
          style: LandingType.bodyText,
        ),
        const SizedBox(height: 12),
        GhostButton(
          label: 'Try again',
          icon: LandingIcons.retry,
          onPressed: onRetry,
        ),
      ],
    ),
  );
}

/// A small glass label beside a name ("Following", "Your field").
class DiscoverTag extends StatelessWidget {
  const DiscoverTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: LandingColors.glass,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: LandingColors.glassLine),
    ),
    child: Text(label, style: LandingType.mono(12, color: LandingColors.ink88)),
  );
}
