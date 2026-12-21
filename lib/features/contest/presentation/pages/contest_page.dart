import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../placement/presentation/widgets/placement_level_hint.dart';
import '../../../plexa/presentation/widgets/plexa_moment.dart';
import '../../../plexa/presentation/widgets/quiz_plexa.dart';
import '../../application/contest_controllers.dart';
import '../../application/contest_home_controllers.dart';
import '../../application/feed_comments_controllers.dart';
import '../../domain/contest_dates.dart';
import '../../domain/contest_repository.dart';
import '../../domain/levels_words.dart';
import '../widgets/contest_board_view.dart';
import '../widgets/contest_kit.dart';
import '../widgets/contest_skeletons.dart';
import '../widgets/day_notices.dart';
import '../widgets/featured/hall_of_fame.dart';
import '../widgets/feed/feed_halves.dart';
import '../widgets/featured/learners_of_the_week.dart';
import '../widgets/featured/shoutout_card.dart';
import '../widgets/levels_page_words.dart';
import '../widgets/name_on_board_card.dart';
import '../widgets/path/level_chain.dart';
import '../widgets/path/path_view.dart';
import '../widgets/rail/consistency_card.dart';
import '../widgets/rail/daily_quests.dart';
import '../widgets/rail/mini_board.dart';
import '../widgets/rail/prize_card.dart';
import '../widgets/rail/week_tasks_card.dart';
import '../widgets/roadmap_line.dart';
import '../widgets/stats_bar.dart';
import '../../../guides/presentation/widgets/guides_row.dart';

/// The levels page — the signed-in home — in the Landing style the boards
/// draw (LandingMain, LandingLevelsWeek, LandingLevelsAllDone,
/// LandingLevelsPaused, LandingLevelsNav; the web's `ContestClient.tsx`).
///
/// ## A viewport of levels, then the round
///
/// The first screen is the headline, the Today / This week tabs and the
/// level chain, which scrolls inside it. Under it, in the page's own scroll:
/// the figures, the consistency card, the week trophy and the live extras
/// (free days or paused scoring, the placement nudge, Learners of the week,
/// the rail's cards), then the full board, the name switch, the shoutout
/// choice, the Hall of Fame, the rules and the roadmap line.
///
/// The shell draws the header (with its XP chip) and the dock; the page
/// draws neither.
///
/// ## Every state the page can be in
///
/// Loading → the outline of the page. A failed read → the red notice and
/// Try again. No round, or one that ended → "New levels are on the way".
/// Entered but not open yet → the round's first day. Running → the levels.
/// Running with no entry → entering failed; reading again retries it.
class ContestPage extends ConsumerWidget {
  const ContestPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Re-reads the standing and the path whenever the app comes back to the
    // foreground: an approval or an audit reaches the learner no other way.
    ref.watch(contestResumeRefreshProvider);
    final AsyncValue<ContestOverview?> overview = ref.watch(
      contestOverviewProvider,
    );

    // A value being re-read is still a value: a pull to refresh must not
    // blank the page to its skeleton and rebuild the path under it.
    final Widget body;
    if (overview.hasValue) {
      body = _forOverview(overview.value);
    } else if (overview.hasError) {
      body = _Quiet(children: <Widget>[_LoadFailed(error: overview.error!)]);
    } else {
      body = const _Quiet(
        maxWidth: _runningWidth,
        top: 16,
        children: <Widget>[ContestDashboardSkeleton()],
      );
    }

    return ContestGround(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(bottom: false, child: body),
      ),
    );
  }

  Widget _forOverview(ContestOverview? overview) {
    // No round, or one that ended with no next one yet (automatic rounds
    // switched off). Its result is the Hall of Fame card, never a page.
    if (overview == null || overview.isEnded) {
      return const _Quiet(
        children: <Widget>[
          _Empty(
            title: 'New levels are on the way',
            line:
                'Levels reset every $kRoundMonths months, and the next round '
                'starts soon. Your roadmap carries on as usual.',
          ),
          _WinnerShoutout(padding: EdgeInsets.only(top: 40)),
          HallOfFame(padding: EdgeInsets.only(top: 40)),
          SizedBox(height: 40),
          RulesRow(),
        ],
      );
    }
    final ContestEntryView? entry = overview.entry;
    if (entry != null && overview.isRunning) {
      return _Running(overview: overview, entry: entry);
    }
    if (entry != null) {
      return _Quiet(
        children: <Widget>[_Upcoming(overview: overview, entry: entry)],
      );
    }
    // Running or upcoming and still no entry: entering failed on the server.
    // Reading again retries it.
    return const _Quiet(
      children: <Widget>[
        _Empty(
          title: 'Your levels are not ready yet',
          line: 'We could not open your levels just now.',
          retry: true,
        ),
        _WinnerShoutout(padding: EdgeInsets.only(top: 40)),
        HallOfFame(padding: EdgeInsets.only(top: 40)),
      ],
    );
  }
}

/// The shoutout card for a learner placed in the round that ended — the one
/// time it leads, so a winner can answer it. Nothing for anyone else.
class _WinnerShoutout extends ConsumerWidget {
  const _WinnerShoutout({this.padding = EdgeInsets.zero});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool placed =
        ref.watch(contestFeaturedProvider).value?.viewerPlaced ?? false;
    if (!placed) return const SizedBox.shrink();
    return ShoutoutCard(padding: padding);
  }
}

/// The running page's column: the web's 660px levels column.
const double _runningWidth = 660;

/// A quiet state's column: the web's 920px frame.
const double _quietWidth = 920;

/// Pull to refresh: the standing, the path and everything they feed.
Future<void> _refresh(WidgetRef ref) async {
  refreshContestStanding(ref.invalidate);
  try {
    await ref.read(contestOverviewProvider.future);
  } on Object {
    // The page draws the failure; the spinner only has to stop.
  }
}

/// A page that is not the running levels: one column, pull to refresh.
class _Quiet extends ConsumerWidget {
  const _Quiet({
    required this.children,
    this.maxWidth = _quietWidth,
    this.top = 32,
  });

  final List<Widget> children;
  final double maxWidth;
  final double top;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      color: LandingColors.lavenderInk,
      backgroundColor: LandingColors.white,
      onRefresh: () => _refresh(ref),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, top, 16, 64),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

PlexaMomentClip _clipFor(ContestMoment moment) => switch (moment) {
  ContestMoment.joined => PlexaMomentClip.contestJoined,
  ContestMoment.streakReset => PlexaMomentClip.streakReset,
  ContestMoment.streakFlame => PlexaMomentClip.streakFlame,
  ContestMoment.finale => PlexaMomentClip.contestFinale,
};

/// The overview could not be read and there is nothing to show from before.
class _LoadFailed extends ConsumerWidget {
  const _LoadFailed({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Plexa with her wrench, as the app has always shown a failed read.
        const Center(
          child: PlexaMoment(PlexaMomentClip.oopsWrench, width: 160),
        ),
        const SizedBox(height: 20),
        LoadFailedCard(
          title: 'Couldn’t load your levels',
          error: error,
          retrying: ref.watch(contestOverviewProvider).isLoading,
          onRetry: () => unawaited(_refresh(ref)),
        ),
      ],
    );
  }
}

/// A page with nothing running: Plexa waiting (from a tablet's width up,
/// as the web draws her), the title, the line, and the way back.
class _Empty extends ConsumerWidget {
  const _Empty({required this.title, required this.line, this.retry = false});

  final String title;
  final String line;

  /// Offer Try again: entering failed, and reading again retries it.
  final bool retry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool wide = MediaQuery.sizeOf(context).width >= 640;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Plexa scanning the horizon for the next round. Decoration only.
        // The web draws her from a tablet's width up; the app has always
        // shown her on a phone too, smaller, and keeps her.
        PlexaMoment(PlexaMomentClip.waitingRoom, width: wide ? 200 : 160),
        const SizedBox(height: 20),
        Semantics(header: true, child: Text(title, style: _quietTitle)),
        const SizedBox(height: 20),
        Text(line, style: ContestType.lead),
        if (retry) ...<Widget>[
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: GhostButton(
              label: 'Try again',
              onPressed: () => unawaited(_refresh(ref)),
            ),
          ),
        ],
        const SizedBox(height: 20),
        const RoadmapLine(),
      ],
    );
  }
}

/// A quiet page's one title (the web's `pageTitle`: 30 on a phone).
TextStyle get _quietTitle => LandingType.display(30, height: 1.08, em: -0.04);

/// Entered, and the round has not opened yet.
class _Upcoming extends ConsumerStatefulWidget {
  const _Upcoming({required this.overview, required this.entry});

  final ContestOverview overview;
  final ContestEntryView entry;

  @override
  ConsumerState<_Upcoming> createState() => _UpcomingState();
}

class _UpcomingState extends ConsumerState<_Upcoming> {
  /// When the page was opened: "just joined" is judged once, not per frame.
  final DateTime _openedAt = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final ContestOverview overview = widget.overview;
    final ContestInfo contest = overview.contest;
    final ContestMoment? moment = quietMoment(overview, _openedAt);
    final ConsistencyView? meter = watchConsistency(ref);
    final String opens = dayKeyShort(contest.firstDayKey);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (moment != null) ...<Widget>[
          Center(child: PlexaMoment(_clipFor(moment), width: 200)),
          const SizedBox(height: 20),
        ],
        Text(
          'Opens $opens',
          style: LandingType.mono(
            14,
            weight: FontWeight.w500,
            color: LandingColors.ink62,
          ),
        ),
        const SizedBox(height: 12),
        Semantics(header: true, child: Text('Your levels', style: _quietTitle)),
        const SizedBox(height: 12),
        Text(
          'Level 1 opens on $opens. You are in: there is nothing to join.',
          style: ContestType.lead,
        ),
        const SizedBox(height: 40),
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: StatsBar(
              streak: widget.entry.streak,
              total: widget.entry.total,
              rank: widget.entry.rank,
              consistency: meter?.figure,
            ),
          ),
        ),
        // The web's max-w-[640px]: a consent card should not stretch to a
        // tablet's full width.
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ShoutoutCard(padding: EdgeInsets.only(top: 40)),
                NameOnBoardCard(padding: EdgeInsets.only(top: 40)),
              ],
            ),
          ),
        ),
        const HallOfFame(padding: EdgeInsets.only(top: 40)),
        const SizedBox(height: 40),
        const RulesRow(),
        const SizedBox(height: 16),
        const RoadmapLine(),
      ],
    );
  }
}

/// Which view of the levels the tabs show. Today first, every visit.
enum _LevelsView { today, week }

/// The running levels.
class _Running extends ConsumerStatefulWidget {
  const _Running({required this.overview, required this.entry});

  final ContestOverview overview;
  final ContestEntryView entry;

  @override
  ConsumerState<_Running> createState() => _RunningState();
}

class _RunningState extends ConsumerState<_Running> {
  /// When the page was opened: "just joined" is judged once, not per frame.
  final DateTime _openedAt = DateTime.now();

  _LevelsView _view = _LevelsView.today;

  /// When the path on screen was read — said beside a failed re-read.
  DateTime? _pathReadAt;

  final GlobalKey _learnersAnchor = GlobalKey(debugLabel: 'levels-learners');
  final GlobalKey _boardAnchor = GlobalKey(debugLabel: 'levels-board');

  void _reveal(BuildContext? target) {
    if (target == null) return;
    final bool still = MediaQuery.disableAnimationsOf(context);
    unawaited(
      Scrollable.ensureVisible(
        target,
        duration: still ? Duration.zero : const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ContestOverview overview = widget.overview;
    final ContestInfo contest = overview.contest;
    final ContestEntryView entry = widget.entry;

    ref.listen<AsyncValue<ContestPath>>(contestPathProvider, (
      AsyncValue<ContestPath>? before,
      AsyncValue<ContestPath> now,
    ) {
      if (now.hasValue && !now.hasError && !now.isLoading) {
        _pathReadAt = DateTime.now();
      }
    });
    final AsyncValue<ContestPath> path = ref.watch(contestPathProvider);
    if (path.hasValue && _pathReadAt == null) _pathReadAt = DateTime.now();

    final TodayQuiz? quiz = ref.watch(todayQuizProvider).value;
    // Discover's way in, above today's levels while its half has room.
    final FeedCommentsView? feedComments = ref
        .watch(feedCommentsProvider)
        .value;
    final LessonProgress? lesson = lessonProgressOf(quiz);
    final ContestMoment? moment = runningMoment(entry, _openedAt);
    final AsyncValue<ConsistencyView> meterRead = ref.watch(
      contestConsistencyProvider,
    );
    final ConsistencyView? meter = watchConsistency(ref);
    final LearnersOfWeek? learners = ref
        .watch(contestFeaturedProvider)
        .value
        ?.week;
    final bool learnersShown = learners != null && learners.shows;

    // The rail's cards read the path only when it says running; loading,
    // failed or briefly out of step with the overview, they say so in
    // words rather than drawing an empty week.
    final ContestPath? week = path.value;
    final ContestPath? ready =
        week != null &&
            week.status == ContestPathStatus.running &&
            week.days.isNotEmpty
        ? week
        : null;
    final bool pathLoading = !path.hasValue && !path.hasError;
    const String waiting = 'This week is not in yet.';
    final PathDay? today = ready?.today;
    final ({int done, int offered})? levelsToday = today == null
        ? null
        : countDayLevels(today.nodes);
    final ({int done, int offered})? dayDone = isDayDone(today);
    final bool allDone = _view == _LevelsView.today && dayDone != null;
    final bool bankEnded =
        quiz?.status == QuizStatus.noQuizToday &&
        quiz?.reason == QuizReason.bankEnded;

    final bool cardShows = meter != null && !meter.state.isHidden;
    final bool momentInAside =
        moment != null && !cardShows && !meterRead.isLoading;
    final Widget art = moment != null
        ? PlexaMoment(_clipFor(moment), width: 96)
        : QuizPlexa(
            take: 'levels-${today?.dayKey ?? 'today'}',
            mood: QuizMood.inspect,
            height: 80,
          );

    final String failedTitle = _view == _LevelsView.week
        ? 'Couldn’t load this week’s levels'
        : 'Couldn’t load today’s levels';
    void retryPath() => ref.invalidate(contestPathProvider);

    Widget centre;
    if (pathLoading) {
      centre = _view == _LevelsView.week
          ? const PathSkeleton()
          : const TodaySkeleton();
    } else if (week == null) {
      centre = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LoadFailedCard(
          title: failedTitle,
          error: path.error,
          retrying: path.isLoading,
          onRetry: retryPath,
        ),
      );
    } else if (ready == null) {
      centre = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(kWeekNotReady, style: ContestType.meta),
      );
    } else {
      final List<Widget> above = <Widget>[
        if (path.hasError)
          LoadFailedCard(
            title: failedTitle,
            error: path.error,
            shownAt: _pathReadAt,
            retrying: path.isLoading,
            onRetry: retryPath,
          ),
        if (_view == _LevelsView.today) ...<Widget>[
          // The web's order: the missed day first, then Discover's way in.
          MissedDayNotice(path: ready),
          if (discoverShortcutShows(feedComments))
            DiscoverShortcut(view: feedComments!),
          if (bankEnded) NoLessonNotice(band: quiz?.band ?? entry.level),
        ],
      ];
      centre = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (above.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final (int i, Widget w) in above.indexed) ...<Widget>[
                    if (i > 0) const SizedBox(height: 12),
                    w,
                  ],
                ],
              ),
            ),
          Expanded(
            child: _view == _LevelsView.week
                ? PathView(
                    key: const ValueKey<String>('levels-week'),
                    path: ready,
                    lesson: lesson,
                    streak: entry.streak,
                  )
                : TodayLevels(
                    key: const ValueKey<String>('levels-today'),
                    path: ready,
                    lesson: lesson,
                    streak: entry.streak,
                  ),
          ),
          if (allDone)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: DayDoneCard(
                today: today!,
                count: dayDone,
                streak: entry.streak,
                xpToday: meter?.today?.earned,
                onSeeLearners: learnersShown
                    ? () => _reveal(_learnersAnchor.currentContext)
                    : null,
              ),
            ),
        ],
      );
    }

    const SizedBox gap = SizedBox(height: 12);
    return RefreshIndicator(
      color: LandingColors.lavenderInk,
      backgroundColor: LandingColors.white,
      notificationPredicate: levelsRefreshPredicate,
      onRefresh: () => _refresh(ref),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          // The levels column is a viewport tall, the lane scrolling inside
          // it (the web's 100dvh less the header, the page's 16px top and
          // the dock — the shell's body is already without the last two).
          final double viewport = box.hasBoundedHeight ? box.maxHeight : 700;
          final double sectionHeight = math.max(460, viewport - 16);
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 16, bottom: 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _runningWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(
                      height: sectionHeight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: _Headline(
                              allDone: allDone,
                              line: allDone
                                  ? dayDoneLine(
                                      today!,
                                      dayDone,
                                      streak: entry.streak,
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 33.5),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: LandingSegmented<_LevelsView>(
                                label: kViewsLabel,
                                width: 270,
                                firstWidth: 131,
                                selected: _view,
                                onSelect: (_LevelsView v) {
                                  if (v == _view) return;
                                  ref
                                      .read(contestOpenNodeProvider.notifier)
                                      .close();
                                  setState(() => _view = v);
                                },
                                tabs: const <LandingTab<_LevelsView>>[
                                  LandingTab<_LevelsView>(
                                    _LevelsView.today,
                                    kTodayTab,
                                  ),
                                  LandingTab<_LevelsView>(
                                    _LevelsView.week,
                                    kWeekTab,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 1.5),
                          Expanded(child: centre),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
                      child: Semantics(
                        container: true,
                        label: 'Your round',
                        explicitChildNodes: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            StatsBar.panel(
                              streak: entry.streak,
                              total: entry.total,
                              rank: entry.rank,
                              levelsToday: levelsToday,
                            ),
                            if (cardShows) ...<Widget>[
                              gap,
                              ConsistencyCard(path: week, art: art),
                            ],
                            if (ready?.weekReward != null) ...<Widget>[
                              gap,
                              WeekTrophyCard(
                                reward: ready!.weekReward,
                                days: ready.days,
                              ),
                            ],
                            if (entry.scoringPaused) ...<Widget>[
                              gap,
                              const PausedCard(),
                            ] else if (entry.freeDaysLeft > 0) ...<Widget>[
                              gap,
                              FreeDaysCard(daysLeft: entry.freeDaysLeft),
                            ],
                            // The placement nudge used to sit on the join
                            // card. Nothing once the learner is placed.
                            const PlacementLevelHint(
                              padding: EdgeInsets.only(top: 12),
                            ),
                            if (momentInAside) ...<Widget>[
                              gap,
                              Center(
                                child: PlexaMoment(
                                  _clipFor(moment),
                                  width: 180,
                                ),
                              ),
                            ],
                            // The week's featured learners — after today's
                            // lesson only, which the server decides.
                            KeyedSubtree(
                              key: _learnersAnchor,
                              child: const LearnersOfTheWeek(
                                aside: true,
                                padding: EdgeInsets.only(top: 12),
                              ),
                            ),
                            gap,
                            PrizeCard(contest: contest),
                            gap,
                            MiniBoard(
                              rewardTopN: contest.rewardTopN,
                              onViewAll: () =>
                                  _reveal(_boardAnchor.currentContext),
                            ),
                            gap,
                            DailyQuests(
                              quests: ready == null
                                  ? const <Quest>[]
                                  : questsFor(ready.today, lesson),
                              emptyNote: ready == null ? waiting : null,
                              loading: pathLoading,
                            ),
                            gap,
                            WeekTasksCard(
                              days: ready?.days ?? const <PathDay>[],
                              claims: ready?.claims ?? const <PostClaim>[],
                              emptyNote: ready == null ? waiting : null,
                              loading: pathLoading,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 48, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          KeyedSubtree(
                            key: _boardAnchor,
                            child: ContestBoardView(
                              entrants: overview.entrants,
                              rewardTopN: contest.rewardTopN,
                              rewardMonths: contest.rewardMonths,
                            ),
                          ),
                          const NameOnBoardCard(
                            padding: EdgeInsets.only(top: 32),
                          ),
                          const ShoutoutCard(padding: EdgeInsets.only(top: 32)),
                          const HallOfFame(padding: EdgeInsets.only(top: 32)),
                          const SizedBox(height: 32),
                          const RulesRow(),
                          const SizedBox(height: 32),
                          const GuidesRow(),
                          const SizedBox(height: 32),
                          RoadmapLine(lastDayKey: contest.lastDayKey),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// "Just 15 minutes every day." — or, once every level today is done, "All
/// done for today." over the day's line.
class _Headline extends StatelessWidget {
  const _Headline({required this.allDone, this.line});

  final bool allDone;
  final String? line;

  @override
  Widget build(BuildContext context) {
    final String? l = line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            allDone ? kAllDoneHeadline : kLevelsHeadline,
            style: LandingType.display(
              35.5,
              weight: FontWeight.w700,
              lineHeight: 37,
              em: -0.03,
            ),
          ),
        ),
        if (allDone && l != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            l,
            key: const ValueKey<String>('all-done-line'),
            style: LandingType.mono(13, color: LandingColors.ink62),
          ),
        ],
      ],
    );
  }
}
