import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/plexaverse.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../domain/contest_repository.dart';
import '../../domain/contest_words.dart';
import '../../domain/levels_words.dart';
import 'levels_page_words.dart';
import 'path/level_glyphs.dart';

/// The levels page's notices and small cards, as the Landing-style boards
/// draw them (LandingLevelsNav, LandingLevelsAllDone, LandingLevelsPaused,
/// LandingLevelsWords; the web's `path/DayNotices.tsx`, `WeekTrophyCard.tsx`
/// and `RulesRow.tsx`).

TextStyle get _heading =>
    LandingType.display(22, weight: FontWeight.w800, height: 1.08, em: -0.035);

TextStyle get _body =>
    LandingType.body(15, height: 1.5, color: LandingColors.ink88);

const Color _red = Color(0xFFFF6369);

/// A glass notice: a round glyph beside its heading, then its words.
class LevelsNotice extends StatelessWidget {
  const LevelsNotice({
    required this.glyph,
    required this.title,
    required this.children,
    this.red = false,
    this.alert = false,
    super.key,
  });

  final LandingGlyph glyph;
  final String title;
  final List<Widget> children;

  /// The failure tone: a red glyph with no ring.
  final bool red;

  /// Said as soon as it appears (a failure), not only when reached.
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: alert,
      child: LandingPanel(
        tone: PanelTone.glass,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: red
                          ? null
                          : Border.all(color: LandingColors.glassLine),
                    ),
                    child: LandingIcon(
                      glyph,
                      size: 18,
                      color: red ? _red : LandingColors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: _heading),
                  ),
                ),
              ],
            ),
            for (final Widget c in children) ...<Widget>[
              const SizedBox(height: 10),
              c,
            ],
          ],
        ),
      ),
    );
  }
}

/// "You missed Tuesday’s lesson" — the day before today, when its lesson
/// was missed and the learner was already in the round. Nothing otherwise.
class MissedDayNotice extends StatelessWidget {
  const MissedDayNotice({required this.path, super.key});

  final ContestPath path;

  @override
  Widget build(BuildContext context) {
    final PathDay? day = missedYesterday(path);
    final PathDay? today = path.today;
    if (day == null || today == null) return const SizedBox.shrink();
    // The next Sunday after today: the next week of levels.
    final String? nextWeek = addDaysToKey(today.dayKey, 7 - today.weekday);
    final bool trophyGone =
        (path.weekReward?.missedDay ?? false) && nextWeek != null;
    return LevelsNotice(
      glyph: LevelGlyphs.alert,
      title: 'You missed ${kWeekdayLong[day.weekday]}’s lesson',
      children: <Widget>[
        Text(
          'Your days in a row start again today.'
          '${trophyGone ? ' This week’s trophy is out of reach; a new week '
                    'starts ${weekdayDayMonth(nextWeek)}.' : ''}',
          style: _body,
        ),
      ],
    );
  }
}

/// The bank has no questions left at the learner's level today.
class NoLessonNotice extends StatelessWidget {
  const NoLessonNotice({this.band, super.key});

  final String? band;

  @override
  Widget build(BuildContext context) {
    final String? b = band;
    return LevelsNotice(
      glyph: LevelGlyphs.dash,
      title: 'No lesson at your level today',
      children: <Widget>[
        Text(
          '${b != null && b.isNotEmpty ? 'The $b lesson questions have run out for now.' : 'The lesson questions at your level have run out for now.'}'
          ' Skip the lesson parts to reach today’s other levels.',
          style: _body,
        ),
      ],
    );
  }
}

/// Every level today is done (LandingLevelsAllDone): the lavender card,
/// and the way to this week's featured learners when there are some.
class DayDoneCard extends StatelessWidget {
  const DayDoneCard({
    required this.today,
    required this.count,
    required this.streak,
    this.xpToday,
    this.onSeeLearners,
    super.key,
  });

  final PathDay today;
  final ({int done, int offered}) count;
  final int streak;

  /// Today's XP, from the consistency meter's own count; null when it has
  /// none.
  final int? xpToday;

  /// Shown only when Learners of the week has people to show.
  final VoidCallback? onSeeLearners;

  @override
  Widget build(BuildContext context) {
    final String tomorrow = kWeekdayLong[(today.weekday + 1) % 7];
    final int xp = xpToday ?? 0;
    const Color ink = LandingColors.lavenderInk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          container: true,
          liveRegion: true,
          child: Container(
            key: const ValueKey<String>('day-done'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              gradient: LandingSurfaces.lavender,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  dayDoneLine(today, count),
                  style: LandingType.mono(13, color: ink),
                ),
                const SizedBox(height: 6),
                Semantics(
                  header: true,
                  child: Text(
                    'Today is done.'
                    '${streak > 0 ? ' ${plural(streak, 'day in a row', 'days in a row')}.' : ''}',
                    style: LandingType.display(
                      24,
                      weight: FontWeight.w800,
                      height: 1.08,
                      em: -0.035,
                      color: ink,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${xp > 0 ? '+${formatCount(xp)} XP today. ' : ''}'
                  '$tomorrow’s levels open at midnight.',
                  style: LandingType.body(15, height: 1.5, color: ink),
                ),
              ],
            ),
          ),
        ),
        if (onSeeLearners != null) ...<Widget>[
          const SizedBox(height: 12),
          GhostButton(
            label: 'See Learners of the week',
            onPressed: onSeeLearners,
          ),
        ],
      ],
    );
  }
}

/// The free days of XP, counting down (LandingLevelsPaused's first card).
class FreeDaysCard extends StatelessWidget {
  const FreeDaysCard({required this.daysLeft, super.key});

  final int daysLeft;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: LandingPanel(
        child: Semantics(
          key: const ValueKey<String>('free-days-line'),
          container: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Free days of XP',
                  style: LandingType.mono(
                    13,
                    height: 1.35,
                    color: LandingColors.lavender,
                  ),
                ),
                const SizedBox(height: 10),
                Semantics(
                  header: true,
                  child: Text(freeDaysHeading(daysLeft), style: _heading),
                ),
                const SizedBox(height: 10),
                Text(
                  'After that, XP and days in a row count only with a plan. '
                  'Lessons stay open.',
                  style: _body,
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'See plans',
                  onPressed: () => unawaited(context.push(ZaveRoutes.pricing)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Scoring has stopped: the free days are over and there is no plan.
class PausedCard extends StatelessWidget {
  const PausedCard({super.key});

  @override
  Widget build(BuildContext context) {
    return LevelsNotice(
      glyph: LevelGlyphs.pause,
      title: 'Scoring is paused.',
      children: <Widget>[
        Text(
          'XP and days in a row have stopped. Lessons stay open. A plan '
          'restarts both from the day it starts.',
          style: _body,
        ),
        GhostButton(
          label: 'See plans',
          onPressed: () => unawaited(context.push(ZaveRoutes.pricing)),
        ),
      ],
    );
  }
}

/// A read that failed (LandingLevelsNav): the red notice, the reason, the
/// time of what is still shown, and Try again.
class LoadFailedCard extends StatelessWidget {
  const LoadFailedCard({
    required this.title,
    this.error,
    this.shownAt,
    this.onRetry,
    this.retrying = false,
    super.key,
  });

  final String title;
  final Object? error;

  /// When what is still on screen was read; null when nothing is.
  final DateTime? shownAt;
  final VoidCallback? onRetry;
  final bool retrying;

  @override
  Widget build(BuildContext context) {
    final DateTime? at = shownAt;
    return LevelsNotice(
      glyph: LevelGlyphs.alert,
      red: true,
      alert: true,
      title: title,
      children: <Widget>[
        Text(
          '${failureLine(error)}'
          '${at != null ? ' Showing what you had at ${clockTime(at)}.' : ''}',
          style: _body,
        ),
        if (onRetry != null)
          GhostButton(
            label: retrying ? 'Trying again…' : 'Try again',
            icon: LevelGlyphs.retry,
            busy: retrying,
            onPressed: retrying ? null : onRetry,
          ),
      ],
    );
  }
}

/// The week trophy, in the aside: what it pays, what is left, and the
/// week's lesson days finished.
class WeekTrophyCard extends StatelessWidget {
  const WeekTrophyCard({required this.reward, required this.days, super.key});

  final WeekReward? reward;
  final List<PathDay> days;

  @override
  Widget build(BuildContext context) {
    final WeekReward? r = reward;
    if (r == null) return const SizedBox.shrink();
    final WeekTrophy t = weekTrophy(r);
    final WeekRewardDays? count = (r.days?.required ?? 0) > 0 ? r.days : null;
    final String? line = trophyRemainingLine(r, days);
    final Color ink = t.missed
        ? LandingColors.white
        : LandingColors.lavenderInk;
    return SizedBox(
      width: double.infinity,
      child: LandingPanel(
        tone: t.missed ? PanelTone.glass : PanelTone.lavender,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(t.label, style: LandingType.display(18, color: ink)),
                  if (line != null)
                    Text(line, style: LandingType.body(14, color: ink)),
                ],
              ),
            ),
            if (count != null) ...<Widget>[
              const SizedBox(width: 12),
              Semantics(
                label: trophyDaysSpoken(count.done, count.required),
                excludeSemantics: true,
                child: Text(
                  '${count.done}/${count.required}',
                  style: LandingType.display(22, color: ink),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The way to the published rules: a 52px glass row with a chevron. The
/// rules are a web page, opened in the browser.
class RulesRow extends ConsumerWidget {
  const RulesRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      link: true,
      label: kLevelsRulesTitle,
      excludeSemantics: true,
      child: LandingPressable(
        onTap: () => unawaited(
          openLinkAndReport(context, ref, plexaverseLevelsRulesUrl),
        ),
        builder: (BuildContext context, bool pressed) => Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LandingColors.glassLine),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(kLevelsRulesTitle, style: LandingType.body(15)),
              ),
              const SizedBox(width: 12),
              const LandingIcon(LandingIcons.chevronRight, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
