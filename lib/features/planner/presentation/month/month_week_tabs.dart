import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// One week of the month, as its tab shows it.
class MonthTab {
  const MonthTab({
    required this.label,
    required this.dates,
    required this.semanticLabel,
    required this.progress,
  });

  /// "Week 3".
  final String label;

  /// "13–19 Dec".
  final String dates;

  /// "Week 3, 13 to 19 December: 1 of 3 posts approved".
  final String semanticLabel;

  /// 0–1: the week's posts approved or out.
  final double progress;
}

/// The month's weeks (LandingPlanner; the web's `MonthWeekTabs`): glass tabs
/// under a lavender lens that rides the card row — it holds on a week while
/// its cards lead and glides to the next as its first card comes in. The lens
/// is a tab-sized window over an ink copy of the tabs, both moved by [lens].
class MonthWeekTabs extends StatelessWidget {
  const MonthWeekTabs({
    required this.tabs,
    required this.active,
    required this.lens,
    required this.monthName,
    required this.onSelect,
    super.key,
  });

  final List<MonthTab> tabs;

  /// The week the lens rests on (announced as the current one).
  final int active;

  /// The lens's place, in tabs (0 = the first).
  final ValueListenable<double> lens;
  final String monthName;
  final ValueChanged<int> onSelect;

  static const double _gap = 6;
  static const double _height = 52;

  @override
  Widget build(BuildContext context) {
    final int n = tabs.isEmpty ? 1 : tabs.length;
    // Six weeks leave a phone's tab too narrow for its dates.
    final bool hideDates = tabs.length > 5;
    return Semantics(
      container: true,
      label: '$monthName, week by week',
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            final double width = box.maxWidth;
            final double tabW = (width - (n - 1) * _gap) / n;
            return Stack(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    for (int i = 0; i < tabs.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: _gap),
                      SizedBox(
                        width: tabW,
                        child: LandingPressable(
                          onTap: () => onSelect(i),
                          semanticLabel: tabs[i].semanticLabel,
                          selected: i == active,
                          builder: (BuildContext context, bool pressed) =>
                              ExcludeSemantics(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: pressed
                                        ? LandingColors.ghostHover
                                        : LandingColors.glass,
                                    border: Border.all(
                                      color: LandingColors.glassLine,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: _TabFace(
                                    tab: tabs[i],
                                    onLens: false,
                                    hideDates: hideDates,
                                  ),
                                ),
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
                ValueListenableBuilder<double>(
                  valueListenable: lens,
                  builder: (BuildContext context, double pos, Widget? copy) {
                    final double step = tabW + _gap;
                    return Positioned(
                      left: pos * step,
                      top: 0,
                      width: tabW,
                      height: _height,
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: <Color>[
                                    LandingColors.lavenderTabTop,
                                    LandingColors.lavenderTabBottom,
                                  ],
                                ),
                              ),
                              child: Stack(
                                clipBehavior: Clip.hardEdge,
                                children: <Widget>[
                                  Positioned(
                                    left: -pos * step,
                                    top: 0,
                                    width: width,
                                    height: _height,
                                    child: copy!,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  child: Row(
                    children: <Widget>[
                      for (int i = 0; i < tabs.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: _gap),
                        SizedBox(
                          width: tabW,
                          child: _TabFace(
                            tab: tabs[i],
                            onLens: true,
                            hideDates: hideDates,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TabFace extends StatelessWidget {
  const _TabFace({
    required this.tab,
    required this.onLens,
    required this.hideDates,
  });

  final MonthTab tab;
  final bool onLens;
  final bool hideDates;

  @override
  Widget build(BuildContext context) => Stack(
    children: <Widget>[
      Positioned.fill(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              tab.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.clip,
              style: LandingType.body(
                13,
                weight: FontWeight.w600,
                lineHeight: 16,
                color: onLens ? LandingColors.lavenderInk : LandingColors.white,
              ),
            ),
            if (!hideDates) ...<Widget>[
              const SizedBox(height: 1),
              Text(
                tab.dates,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: LandingType.body(
                  12,
                  lineHeight: 15,
                  color: onLens ? const Color(0xB80B0830) : LandingColors.ink55,
                ),
              ),
            ],
          ],
        ),
      ),
      Positioned(
        left: 12,
        right: 12,
        bottom: 6,
        height: 2,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: onLens ? const Color(0x2E0B0830) : LandingColors.dockTile,
            borderRadius: BorderRadius.circular(2),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: tab.progress.clamp(0, 1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: onLens
                      ? LandingColors.lavenderInk
                      : LandingColors.live,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const SizedBox(height: 2, width: double.infinity),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
