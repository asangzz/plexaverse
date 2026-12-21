import 'package:flutter/material.dart';

import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/contest_repository.dart';
import '../../domain/contest_words.dart';
import 'contest_kit.dart';
import 'levels_page_words.dart';

/// Streak, XP and rank — the figures the design keeps in sight. The web's
/// `StatsBar`, in its two looks:
///
/// * [StatsBar.panel] — the running page's aside (LandingMain): a glass
///   panel of large figures over their words — days in a row, XP this
///   round, levels done today and your place.
/// * [StatsBar] — the compact row before a round opens: a Day chip, then
///   flame, bolt, gauge and trophy figures.
///
/// ## The rank only once the board opens
///
/// [rank] is null until the round's last days, and then there is no figure
/// at all — not a dash, not "#–": the server has not ranked anyone, and a
/// placeholder would read as a rank to come.
///
/// Plain values, no provider: the page reads the overview once and hands the
/// figures down, so this bar and the board can never show two totals.
///
/// ## The consistency figure (compact only)
///
/// [consistency] is set only while the meter is measuring
/// (`ConsistencyView.figure`): the gauge and the percent, which takes the
/// learner to the meter's card — the web's link to `#consistency`.
class StatsBar extends StatelessWidget {
  const StatsBar({
    required this.streak,
    required this.total,
    this.rank,
    this.dayNumber,
    this.consistency,
    this.onConsistencyTap,
    super.key,
  }) : panel = false,
       levelsToday = null;

  /// The running page's figures panel.
  const StatsBar.panel({
    required this.streak,
    required this.total,
    this.rank,
    this.levelsToday,
    super.key,
  }) : panel = true,
       dayNumber = null,
       consistency = null,
       onConsistencyTap = null;

  final int streak;
  final int total;
  final int? rank;

  /// The round's day (compact): the Day chip.
  final int? dayNumber;

  /// The meter's figure while it measures (compact).
  final ConsistencyFigure? consistency;

  /// The figure's way to the meter's card.
  final VoidCallback? onConsistencyTap;

  /// Today's levels finished of offered (panel); null leaves it out.
  final ({int done, int offered})? levelsToday;

  final bool panel;

  @override
  Widget build(BuildContext context) => panel ? _panel() : _compact();

  Widget _panel() {
    final int? place = rank;
    final ({int done, int offered})? today = levelsToday;
    final int cells = 2 + (today != null ? 1 : 0) + (place != null ? 1 : 0);
    final List<Widget> figures = <Widget>[
      _Figure(
        figure: formatCount(streak),
        label: kStatStreak,
        spoken: '${formatCount(streak)} $kStatStreak',
      ),
      _Figure(
        figure: formatCount(total),
        label: kStatXp,
        colour: LandingColors.xp,
        spoken: '${formatCount(total)} $kStatXp',
      ),
      if (today != null)
        _Figure(
          figure: '${today.done}/${today.offered}',
          label: kStatLevelsToday,
          spoken: '${today.done} of ${today.offered} $kStatLevelsToday',
        ),
      if (place != null)
        _Figure(
          figure: '#${formatCount(place)}',
          label: kStatRank,
          spoken: 'Rank ${formatCount(place)}, $kStatRank',
        ),
    ];
    return Semantics(
      container: true,
      label: 'Your standing',
      explicitChildNodes: true,
      child: SizedBox(
        width: double.infinity,
        child: LandingPanel(
          tone: PanelTone.glass,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          child: cells == 3
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final (int i, Widget f)
                        in figures.indexed) ...<Widget>[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: f),
                    ],
                  ],
                )
              : Column(
                  children: <Widget>[
                    for (int r = 0; r < figures.length; r += 2) ...<Widget>[
                      if (r > 0) const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: figures[r]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: r + 1 < figures.length
                                ? figures[r + 1]
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _compact() {
    final int? day = dayNumber;
    final int? place = rank;
    final ConsistencyFigure? meter = consistency;
    return Semantics(
      container: true,
      label: 'Your standing',
      explicitChildNodes: true,
      child: SizedBox(
        // Full width, so spaceBetween spreads the figures across it.
        width: double.infinity,
        // A Wrap, not a Row: at the largest text size on the narrowest
        // phone the four do not fit on one line, and the rank is the one
        // that would be pushed off it.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: <Widget>[
            if (day != null && day > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: LandingColors.glass,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: LandingColors.glassLine),
                ),
                child: Text(
                  'Day ${formatCount(day)}',
                  style: LandingType.mono(
                    13,
                    weight: FontWeight.w500,
                    color: LandingColors.ink88,
                  ),
                ),
              ),
            _Stat(
              icon: AppIcons.fire,
              iconColour: ContestColors.flame,
              text: formatCount(streak),
              colour: ContestColors.flame,
              spoken: '${formatCount(streak)}-day streak',
            ),
            _Stat(
              icon: AppIcons.bolt,
              iconColour: LandingColors.xp,
              text: '${formatCount(total)} XP',
              colour: LandingColors.xp,
              spoken: '${formatCount(total)} XP',
            ),
            if (meter != null)
              _ConsistencyStat(figure: meter, onTap: onConsistencyTap),
            if (place != null)
              _Stat(
                icon: AppIcons.trophy,
                iconColour: LandingColors.lavender,
                text: '#${formatCount(place)}',
                colour: LandingColors.lavender,
                spoken: 'Rank ${formatCount(place)}',
              ),
          ],
        ),
      ),
    );
  }
}

/// One figure of the panel: large, over its word.
class _Figure extends StatelessWidget {
  const _Figure({
    required this.figure,
    required this.label,
    required this.spoken,
    this.colour = LandingColors.white,
  });

  final String figure;
  final String label;
  final String spoken;
  final Color colour;

  @override
  Widget build(BuildContext context) => Semantics(
    label: spoken,
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            figure,
            maxLines: 1,
            style: LandingType.display(26, color: colour).copyWith(
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(label, style: LandingType.body(13, color: LandingColors.ink62)),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.iconColour,
    required this.text,
    required this.colour,
    required this.spoken,
  });

  final IconData icon;
  final Color iconColour;
  final String text;
  final Color colour;
  final String spoken;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: spoken,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 17, color: iconColour),
            const SizedBox(width: 6),
            Text(
              text,
              style: LandingType.display(16, color: colour).copyWith(
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsistencyStat extends StatelessWidget {
  const _ConsistencyStat({required this.figure, this.onTap});

  final ConsistencyFigure figure;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String percent = '${formatCount(figure.percent)}%';
    final Widget stat = _Stat(
      icon: AppIcons.gauge,
      iconColour: LandingColors.lavender,
      text: percent,
      colour: LandingColors.lavender,
      spoken: '$percent consistency this month',
    );
    final VoidCallback? tap = onTap;
    if (tap == null) return stat;
    return Semantics(
      link: true,
      child: GestureDetector(
        onTap: tap,
        behavior: HitTestBehavior.opaque,
        child: stat,
      ),
    );
  }
}
