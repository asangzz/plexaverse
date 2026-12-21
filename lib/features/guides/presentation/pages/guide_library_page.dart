import 'package:flutter/material.dart';

import '../../../contest/presentation/widgets/level_sheet/level_sheet.dart';
import '../../domain/linkedin_guides.dart';
import '../widgets/watch_how.dart';

/// Every guide in one list (the web's `/levels/guides`, `GuideLibrary`; the
/// LandingGuideList board) — opened from the menu's "How-to videos" and the
/// levels page. The same cards the levels show, so a learner can watch one
/// again before the level comes round.
class GuideLibraryPage extends StatelessWidget {
  const GuideLibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return LevelSheet(
      children: <Widget>[
        const LevelBack(),
        const LevelHeader(
          kicker: 'Watch how',
          title: 'How-to videos',
          lead:
              'Every LinkedIn step Plexa can’t do for you, shown tap by tap '
              '— on your phone or your computer.',
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final Guide g in linkedinGuides) ...<Widget>[
              if (g != linkedinGuides.first) const SizedBox(height: 12),
              WatchHow(guide: g.id),
            ],
          ],
        ),
      ],
    );
  }
}
