import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/plexaverse.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/contest_controllers.dart';
import '../../domain/contest_path.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/skip_level.dart';

/// A first-week profile step's title — the web's lib/habit-levels.ts.
String profileStepTitle(String step) => switch (step) {
  'headline' => 'Write your headline',
  'about' => 'Rewrite your About',
  'banner' => 'Update your banner',
  'guide' => 'Feature your free guide',
  _ => 'Your profile',
};

/// `/contest/profile?step=…` — the first week's profile steps (owner, 3 Dec
/// 2026). Each step is a chat with Plexa on the web (the headline grader,
/// the About rewrite, the banner art, the guide); this build opens that page
/// rather than drawing a second copy of it, and keeps the level's Skip here.
class ContestProfilePage extends ConsumerWidget {
  const ContestProfilePage({this.step, super.key});

  final String? step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ContestPath? path = ref.watch(contestPathProvider).value;
    PathNode? node;
    for (final PathNode n in path?.today?.nodes ?? const <PathNode>[]) {
      if (n.kind == PathNodeKind.profile &&
          (step == null || n.profile?.step == step)) {
        node = n;
        break;
      }
    }
    final String s = step ?? node?.profile?.step ?? 'headline';
    final bool done =
        node != null &&
        (node.state == PathNodeState.done ||
            node.state == PathNodeState.approved);
    final String url = '$plexaverseLevelsProfileUrl?step=$s';
    return LevelSheet(
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: 'LinkedIn · Profile',
          title: profileStepTitle(s),
          lead:
              'Your profile is the page people check after a post. Plexa '
              'works through it with you, one step a day, on the web.',
        ),
        LevelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              LevelDot(
                tone: done ? LevelTone.live : LevelTone.waiting,
                label: done ? 'Done' : 'To do',
              ),
              const SizedBox(height: 12),
              Text(
                'This step opens on plexaverse.com, where you can read and '
                'copy what Plexa writes. Come back here once it is done.',
                style: LevelType.body,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Open this step',
                onPressed: () => openLinkAndReport(context, ref, url),
              ),
            ],
          ),
        ),
        if (done)
          const LevelNext(from: PathNodeKind.profile)
        else
          const ContestSkipLevel(kind: PathNodeKind.profile),
      ],
    );
  }
}
