import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// The roadmap while it loads (LandingRoadmapStates "Loading", the web's
/// `RoadmapSkeleton`): the heading's two lines, a planet head, three day
/// rows, "Open planner", and the words.
class RoadmapSkeleton extends StatelessWidget {
  const RoadmapSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return LandingSkeletonGroup(
      label: 'Loading your roadmap',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final double w = c.maxWidth;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              LandingSkeleton(width: w * 0.62, height: 36, radius: 999),
              const SizedBox(height: 12),
              LandingSkeleton(width: w * 0.88, height: 16, radius: 999),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  const LandingSkeleton(width: 60, height: 60, radius: 999),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints r) =>
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              LandingSkeleton(
                                width: r.maxWidth * 0.4,
                                height: 20,
                                radius: 999,
                              ),
                              const SizedBox(height: 8),
                              LandingSkeleton(
                                width: r.maxWidth * 0.3,
                                height: 14,
                                radius: 999,
                              ),
                            ],
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.only(left: 72),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    LandingSkeleton(height: 44),
                    SizedBox(height: 10),
                    LandingSkeleton(height: 44),
                    SizedBox(height: 10),
                    LandingSkeleton(height: 44),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              LandingSkeleton(width: w, height: 52, radius: 999),
              const SizedBox(height: 12),
              SizedBox(
                width: w,
                child: Text(
                  'Loading your roadmap',
                  textAlign: TextAlign.center,
                  style: LandingType.mono(
                    13,
                    lineHeight: 18,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "Couldn’t load your roadmap" (LandingRoadmapStates, the web's
/// `RoadmapLoadError`): above the copy still on screen when a re-read failed,
/// or alone when there is nothing to show — never a made-up day 1.
class RoadmapLoadError extends StatelessWidget {
  const RoadmapLoadError({
    required this.onRetry,
    this.keptAt,
    this.retrying = false,
    super.key,
  });

  /// When the copy still on screen was read; null when there is none.
  final DateTime? keptAt;
  final bool retrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final DateTime? at = keptAt;
    return LandingPanel(
      tone: PanelTone.glass,
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: LandingColors.glassLine),
                ),
                child: const LandingIcon(LandingIcons.alert, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(
                        'Couldn’t load your roadmap',
                        style: LandingType.display(17, em: -0.03, height: 1.15),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      at != null
                          ? 'You’re seeing what you had at ${_copyTime(at)}.'
                          : 'Check your connection, then try again.',
                      style: LandingType.body(
                        14,
                        height: 1.5,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              LandingPressable(
                onTap: retrying ? null : onRetry,
                enabled: !retrying,
                builder: (BuildContext context, bool pressed) =>
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 150),
                      opacity: retrying ? 0.6 : 1,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: pressed
                              ? LandingColors.ghostHover
                              : LandingColors.glass,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: LandingColors.ghostLine),
                        ),
                        child: Text(
                          retrying ? 'Trying…' : 'Try again',
                          style: LandingType.body(
                            15,
                            weight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `3:05 pm` — the web's `toLocaleTimeString('en-US', { hour: 'numeric',
/// minute: '2-digit' })`, lower-cased.
String _copyTime(DateTime at) =>
    DateFormat('h:mm a', 'en_US').format(at.toLocal()).toLowerCase();
