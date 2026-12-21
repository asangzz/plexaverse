import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/contest_dates.dart';

/// The quiet line at the foot of the levels page: a round ends and the
/// levels reset, the roadmap does not. The web's `RoadmapLine`.
///
/// The levels are an overlay on the 1000-day roadmap, not a replacement for
/// it, so the page says so once and links back — quietly, because this page
/// should not argue with the roadmap.
class RoadmapLine extends StatelessWidget {
  const RoadmapLine({this.lastDayKey, super.key});

  /// The round's last day; null leaves the first sentence out.
  final String? lastDayKey;

  @override
  Widget build(BuildContext context) {
    final String last = dayKeyShort(lastDayKey);
    final TextStyle style = LandingType.body(
      14,
      height: 1.6,
      color: LandingColors.ink55,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '${last.isEmpty ? '' : 'This round’s last day is $last; then the levels reset. '}'
          'Your 1000-day roadmap is the bigger goal, and it keeps going.',
          style: style,
        ),
        Semantics(
          link: true,
          label: 'Back to your roadmap',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => context.go(ZaveRoutes.roadmap),
            behavior: HitTestBehavior.opaque,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: LandingSize.hit),
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: 1,
                child: Text(
                  'Back to your roadmap',
                  style: style.copyWith(
                    color: LandingColors.white,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: const Color(0x66FFFFFF),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
