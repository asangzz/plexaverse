import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/linkedin_guides.dart';
import 'guide_player.dart';

enum WatchHowVariant { card, pill, icon }

const LinearGradient _thumb = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: <Color>[Color(0xFFB8B0FF), Color(0xFF6D63D9)],
);

/// The way into a guide (the LandingGuideEntry board; the web's `WatchHow`):
/// a card with a play thumbnail, "Watch how · 0:16", the guide's title and
/// what it shows — or, where a card would crowd the screen, a small
/// "Watch how" pill or a round play button. Each opens the [GuidePlayer].
class WatchHow extends StatelessWidget {
  const WatchHow({
    required this.guide,
    this.variant = WatchHowVariant.card,
    super.key,
  });

  final GuideId guide;
  final WatchHowVariant variant;

  @override
  Widget build(BuildContext context) {
    final Guide g = guideById(guide);
    final String duration = guideDuration(
      guideSteps(g, defaultGuideDevice(context)).length,
    );
    void open() => showGuidePlayer(context, guide);

    switch (variant) {
      case WatchHowVariant.icon:
        return LandingPressable(
          onTap: open,
          semanticLabel: 'Watch how: ${g.title}',
          builder: (BuildContext context, bool pressed) => Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: _thumb,
            ),
            child: const Center(
              child: LandingIcon(LandingIcons.play, size: 16),
            ),
          ),
        );
      case WatchHowVariant.pill:
        return LandingPressable(
          onTap: open,
          semanticLabel: 'Watch how: ${g.title}',
          builder: (BuildContext context, bool pressed) => Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
            decoration: BoxDecoration(
              color: pressed ? LandingColors.ghostHover : LandingColors.glass,
              border: Border.all(color: LandingColors.glassLine),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _thumb,
                  ),
                  child: const Center(
                    child: LandingIcon(LandingIcons.play, size: 14),
                  ),
                ),
                const SizedBox(width: 8),
                ExcludeSemantics(
                  child: Text(
                    'Watch how',
                    style: LandingType.body(14, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );
      case WatchHowVariant.card:
        return LandingPressable(
          onTap: open,
          semanticLabel: 'Watch how, $duration: ${g.title}. ${g.short}',
          builder: (BuildContext context, bool pressed) => Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
            decoration: BoxDecoration(
              color: pressed ? LandingColors.ghostHover : LandingColors.glass,
              border: Border.all(color: LandingColors.glassLine),
              borderRadius: BorderRadius.circular(24),
            ),
            child: ExcludeSemantics(
              child: Row(
                children: <Widget>[
                  Container(
                    width: 84,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: _thumb,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: LandingIcon(LandingIcons.play, size: 24),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Watch how · $duration',
                          style: LandingType.mono(
                            12,
                            color: LandingColors.lavender,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          g.title,
                          style: LandingType.body(
                            16,
                            weight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          g.short,
                          style: LandingType.body(
                            13,
                            height: 1.4,
                            color: LandingColors.ink62,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const LandingIcon(
                    LandingIcons.chevronRight,
                    size: 18,
                    color: LandingColors.ink55,
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}
