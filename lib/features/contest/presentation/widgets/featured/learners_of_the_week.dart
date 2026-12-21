import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../application/contest_controllers.dart';
import '../../../domain/contest_dates.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/shoutout_words.dart';
import '../contest_kit.dart';
import 'person_tile.dart';

/// "Learners of the week" — on the contest page, AFTER today's lesson. The
/// web's `LearnersOfTheWeek`.
///
/// The server decides everything: the people only come back once the
/// learner's lesson for today is finished, and they are only learners who
/// agreed to be featured. So this draws nothing until the answer is `ready`
/// with someone in it — no teaser before the lesson, because the card must
/// never read as a step the lesson leads to or a level to unlock. It is never
/// a level and never inside one.
///
/// ## No rank, no XP, no order
///
/// The people in the day's shuffle, with nothing numbered: the board stays
/// hidden until the contest's last days, and this card must not become it.
class LearnersOfTheWeek extends ConsumerWidget {
  const LearnersOfTheWeek({
    this.padding = EdgeInsets.zero,
    this.aside = false,
    super.key,
  });

  /// Around the card when it shows — nothing at all when it does not.
  final EdgeInsetsGeometry padding;

  /// The running page's look: a blue-glow card of rows beside the levels.
  /// Otherwise a section of tiles.
  final bool aside;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LearnersOfWeek? week = ref.watch(contestFeaturedProvider).value?.week;
    if (week == null || !week.shows) return const SizedBox.shrink();
    final String line =
        '$kLearnersOfTheWeekLine Week of ${dayKeyShort(week.weekStart)} – '
        '${dayKeyShort(week.weekEnd)}.';
    final List<Widget> people = <Widget>[
      for (final (int i, FeaturedPerson p)
          in week.learners.indexed) ...<Widget>[
        if (i > 0) SizedBox(height: aside ? 8 : 12),
        PersonTile(
          key: ValueKey<String>('week-${p.key}'),
          person: p,
          row: aside,
        ),
      ],
    ];
    final Widget title = Semantics(
      header: true,
      child: Text(
        'Learners of the week',
        style: LandingType.mono(
          22,
          weight: FontWeight.w500,
          height: 1.15,
          em: -0.01,
        ),
      ),
    );
    if (aside) {
      return Padding(
        padding: padding,
        child: SizedBox(
          width: double.infinity,
          child: LandingPanel(
            tone: PanelTone.blueGlow,
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                title,
                const SizedBox(height: 6),
                Text(
                  line,
                  style: LandingType.body(
                    14,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
                const SizedBox(height: 14),
                ...people,
                const SizedBox(height: 14),
                Text(
                  kFollowOptionalLine,
                  style: LandingType.body(
                    13,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          title,
          const SizedBox(height: 4),
          Text(line, style: ContestType.meta),
          const SizedBox(height: 16),
          ...people,
          const SizedBox(height: 16),
          Text(
            kFollowOptionalLine,
            style: ContestType.meta.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}
