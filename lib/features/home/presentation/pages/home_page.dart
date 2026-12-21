import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/zave_destinations.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../missions/application/journey_controller.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/connections_controller.dart';
import '../../application/home_controllers.dart';
import '../../domain/levels_finished.dart';
import '../../domain/roadmap_level.dart';
import '../../domain/roadmap_planets.dart';
import '../../domain/roadmap_progress.dart';
import '../widgets/connection_checkpoint.dart';
import '../widgets/persona_chip.dart';
import '../widgets/planet_days_sheet.dart';
import '../widgets/roadmap_path.dart';
import '../widgets/roadmap_states.dart';
import '../../../../core/ui/tour_anchor.dart';

/// **The roadmap** — the web's `/roadmap`, "LinkedIn Personal Branding
/// Roadmap", drawn to the LandingRoadmap board at a phone's width.
///
/// Still called `HomePage` because it was home until the contest took that
/// place (web, 11 Nov 2026); the router decides where it is mounted, and
/// renaming the class would only move that decision into a diff.
///
/// A dock page: it draws under the shell's header and above its dock, so it
/// has no header of its own. The board draws a back circle and "Roadmap" at
/// the top; the live web draws the roadmap under its shell header with
/// neither, and so does this.
///
/// One column, as the web's phone draws it: today's phase and day, the days
/// from yesterday to two days ahead on the planets they fall on, "Open
/// planner", the weekly connections check-in, and the persona pill. There is
/// one mode. A user on journey 2 or later is simply at their own roadmap day.
///
/// **It hands out no daily missions** (web, 12 Nov 2026). The day's comment,
/// connection and post moved to the levels' daily path, so a day row opens
/// nothing. Each row behind today, and today, says how much of that day's
/// levels was finished instead (25 Nov 2026).
///
/// **The card asks for connections only** (web, 25 Nov 2026). The follower
/// card left; `FollowerCheckpoint` is kept, unrendered, until the owner
/// decides to delete it.
///
/// Day 1000 is a finish line. When the journey is finished this screen still
/// renders normally, and offers the journey-complete screen once per app
/// session on top of it — see [_JourneyFinishLine].
///
/// There is deliberately **no stat grid and no recent-posts list**: the web
/// removed an eight-query dashboard fetch here whose result was never drawn.
/// What this screen reads is the roadmap, the levels finished per day, the
/// preferences, the connections check-in and the persona pill's counts.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Material for the card's text field and the pull-to-refresh; the
    // shell's Scaffold sits above it in the app, but not in every test.
    return const Material(
      color: LandingColors.black,
      child: _JourneyFinishLine(child: _HomeBody()),
    );
  }
}

/// The page's padding and gap on a phone (the web's `AppPage` and the
/// roadmap's 14px grid).
const EdgeInsets _pagePadding = EdgeInsets.fromLTRB(16, 14, 16, 56);
const double _gap = 14;

/// Owns the preferences' loading and error states.
class _HomeBody extends ConsumerWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<UserPreferences> prefs = ref.watch(
      preferencesControllerProvider,
    );

    // A value that is being refreshed is still a value. `when` treats any
    // loading as "nothing to show", so every preferences invalidation used to
    // blank the whole screen to a skeleton and rebuild the path under it.
    if (prefs.hasValue) return const _JourneyBody();

    return prefs.when(
      loading: () => const _Padded(RoadmapSkeleton()),
      error: (Object _, StackTrace _) => _Padded(
        RoadmapLoadError(
          retrying: prefs.isLoading,
          onRetry: () => ref.invalidate(preferencesControllerProvider),
        ),
      ),
      data: (UserPreferences _) => const _JourneyBody(),
    );
  }
}

/// A state alone on the page, at the page's padding.
class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ListView(padding: _pagePadding, children: <Widget>[child]);
}

/// Offers the journey-complete screen once per app session when the journey
/// is finished.
///
/// The web's `/roadmap` redirects a finished user to `/journey-complete`
/// until they press "Keep going for now", which sets a session cookie. The app
/// does the same with [journeyCompletePromptProvider], and marks it as soon as
/// it pushes — back is also "not now", and a home that re-pushed after every
/// pop would be a screen nobody could leave.
///
/// A push, not a replacement of the body: home keeps rendering the journey
/// underneath, so dismissing the screen lands somewhere real.
///
/// `listenManual` with `fireImmediately`, because the finished state is
/// usually already in the cache when home mounts, and a plain listener only
/// fires on CHANGES. The push waits a frame — go_router will not accept one
/// mid-build.
class _JourneyFinishLine extends ConsumerStatefulWidget {
  const _JourneyFinishLine({required this.child});

  final Widget child;

  @override
  ConsumerState<_JourneyFinishLine> createState() => _JourneyFinishLineState();
}

class _JourneyFinishLineState extends ConsumerState<_JourneyFinishLine> {
  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<UserPreferences>>(
      preferencesControllerProvider,
      (AsyncValue<UserPreferences>? _, AsyncValue<UserPreferences> next) {
        final UserPreferences? prefs = next.value;
        if (prefs == null || !prefs.journeyFinished) return;
        if (ref.read(journeyCompletePromptProvider)) return;
        // Marked before the push, not after: a second preferences emission
        // in the same frame must not queue a second screen.
        ref.read(journeyCompletePromptProvider.notifier).markHandled();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.push(ZaveRoutes.journeyComplete);
        });
      },
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Opens the planner.
///
/// A tab route SWITCHES; everything else pushes. Pushing unconditionally put
/// a second PlannerPage on the Plan branch's own stack — back went from the
/// planner to an identical planner. Asked of the tab table rather than
/// assumed, because which screens are shell branches is the router's
/// decision, not this screen's.
void _openPlanner(BuildContext context) {
  if (tabRoutes.contains(ZaveRoutes.planner)) {
    context.go(ZaveRoutes.planner);
  } else {
    context.push(ZaveRoutes.planner);
  }
}

/// The journey: the heading, the path, the planner, the check-in.
class _JourneyBody extends ConsumerStatefulWidget {
  const _JourneyBody();

  @override
  ConsumerState<_JourneyBody> createState() => _JourneyBodyState();
}

class _JourneyBodyState extends ConsumerState<_JourneyBody> {
  /// When the roadmap on screen was last read — what a failed re-read says
  /// the user is still looking at ("You’re seeing what you had at 3:05 pm").
  DateTime? _readAt;

  /// Today's row, and which way it is while out of view (null: in view, or
  /// not known) — the web's floating "Today" button.
  final GlobalKey _todayKey = GlobalKey();
  final ValueNotifier<AxisDirection?> _away = ValueNotifier<AxisDirection?>(
    null,
  );

  @override
  void dispose() {
    _away.dispose();
    super.dispose();
  }

  bool _measureQueued = false;

  /// A scroll moved the list: measure once its new layout is painted (in
  /// the notification itself the rows still stand where they were).
  bool _onScroll(ScrollNotification n) {
    if (_measureQueued) return false;
    _measureQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureQueued = false;
      if (mounted) _measure();
    });
    return false;
  }

  /// Where today's row is against the visible list.
  void _measure() {
    // Read off the element itself: a row scrolled out of the list's cache
    // is inactive, and asking it to find its render object throws.
    final RenderObject? row =
        (_todayKey.currentContext as Element?)?.renderObject;
    final RenderObject? list = context.findRenderObject();
    if (row is! RenderBox || list is! RenderBox || !row.attached) {
      _away.value = null;
      return;
    }
    final double top = row.localToGlobal(Offset.zero, ancestor: list).dy;
    final double bottom = top + row.size.height;
    _away.value = bottom <= 0
        ? AxisDirection.up
        : top >= list.size.height
        ? AxisDirection.down
        : null;
  }

  void _goToToday() {
    final BuildContext? c = _todayKey.currentContext;
    if (c == null) return;
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    Scrollable.ensureVisible(
      c,
      alignment: 0.5,
      duration: still ? Duration.zero : const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<RoadmapProgress>>(
      roadmapProgressControllerProvider,
      (AsyncValue<RoadmapProgress>? _, AsyncValue<RoadmapProgress> next) {
        if (next.hasValue && !next.hasError && !next.isLoading) {
          _readAt = DateTime.now();
        }
      },
      fireImmediately: true,
    );
  }

  void _retry() =>
      ref.read(roadmapProgressControllerProvider.notifier).refresh();

  Future<void> _refresh() async {
    _retry();
    ref
      ..invalidate(levelsFinishedProvider)
      ..invalidate(connectionSummaryProvider);
    await ref.read(roadmapProgressControllerProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<RoadmapProgress> progress = ref.watch(
      roadmapProgressControllerProvider,
    );
    final AsyncValue<List<RoadmapLevel>> levels = ref.watch(
      roadmapLevelsProvider,
    );
    // A failed read draws no figures, as the web's `useLevelsFinished` does,
    // and never holds the roadmap back: it is watched, not awaited.
    final AsyncValue<LevelsFinished> finished = ref.watch(
      levelsFinishedProvider,
    );
    final Map<int, LevelsFinishedDay> figures = finished.hasError
        ? const <int, LevelsFinishedDay>{}
        : finished.value?.byDay ?? const <int, LevelsFinishedDay>{};

    // A VALUE beats a refresh. A dependency rebuild keeps the previous data
    // (`hasValue` true while loading), so there is a day to draw the whole
    // time; the skeleton is only for when there genuinely is not one, and a
    // flash of it on every refresh would rebuild the path under the user.
    if (!levels.hasValue || !progress.hasValue) {
      if (levels.hasError || progress.hasError) {
        // Nothing to show and the read failed: say so, never a made-up day 1.
        return _Padded(
          RoadmapLoadError(retrying: progress.isLoading, onRetry: _retry),
        );
      }
      return const _Padded(RoadmapSkeleton());
    }

    final List<RoadmapLevel> days = levels.requireValue;
    final int today = progress.requireValue.currentDay;
    final RoadmapPhase phase = phaseForDay(today);
    final bool failedReread = progress.hasError || levels.hasError;

    final Widget list = RefreshIndicator(
      color: LandingColors.white,
      backgroundColor: LandingColors.inkCardTop,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // The page is short: keep every row built, so today's row can be
        // measured and scrolled back to wherever the list is.
        cacheExtent: 4000,
        padding: _pagePadding,
        children: <Widget>[
          // A failed re-read keeps the copy on screen and says from when
          // (LandingRoadmapStates "Couldn’t load, earlier copy kept").
          if (failedReread) ...<Widget>[
            RoadmapLoadError(
              keptAt: _readAt,
              retrying: progress.isLoading,
              onRetry: _retry,
            ),
            const SizedBox(height: _gap),
          ],
          _Heading(phase: phase, today: today),
          const SizedBox(height: _gap),
          RoadmapPath(
            levels: days,
            today: today,
            todayKey: _todayKey,
            figures: figures,
            figuresKnown: finished.hasValue && !finished.hasError,
            onOpenPlanet: (RoadmapPlanet planet) =>
                PlanetDaysSheet.show(context, planet),
          ),
          const SizedBox(height: _gap),
          // The phone board's way to the planner: a full-width ghost pill
          // under the path (its one white pill is the card's Save).
          TourAnchor(
            id: 'open-planner',
            child: GhostButton(
              label: 'Open planner',
              size: LandingButtonSize.lg,
              expand: true,
              onPressed: () => _openPlanner(context),
            ),
          ),
          const SizedBox(height: _gap),
          // The one check-in the roadmap asks for: connections, weekly, with
          // the line they draw — where the connect and invite levels show up.
          const TourAnchor(
            id: 'connections-checkpoint',
            child: ConnectionCheckpoint(),
          ),
          const SizedBox(height: _gap),
          // The persona pill, which the phone board does not draw: kept after
          // the board's last element, as the web keeps it.
          const PersonaChip(),
        ],
      ),
    );

    return Stack(
      children: <Widget>[
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: list,
        ),
        // Shown only while today's row is out of view.
        ValueListenableBuilder<AxisDirection?>(
          valueListenable: _away,
          builder: (BuildContext context, AxisDirection? away, Widget? _) =>
              away == null
              ? const SizedBox.shrink()
              : Positioned(
                  right: 16,
                  bottom: 24,
                  child: _JumpToToday(
                    up: away == AxisDirection.up,
                    onTap: _goToToday,
                  ),
                ),
        ),
      ],
    );
  }
}

/// The web's "Today" arrow (stroke 2.4).
const LandingGlyph _arrowDown = LandingGlyph(
  '<path d="M12 5v14M6 13l6 6 6-6"/>',
  stroke: 2.4,
);

/// The floating way back to today: a solid ghost pill (it floats over the
/// timeline's text) with an arrow toward the row and "Today".
class _JumpToToday extends StatelessWidget {
  const _JumpToToday({required this.up, required this.onTap});

  final bool up;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      semanticLabel: 'Go to today',
      builder: (BuildContext context, bool pressed) => Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: pressed ? const Color(0xFF1F1F1F) : const Color(0xFF141414),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: LandingColors.ghostLine),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0xE6000000),
              offset: Offset(0, 12),
              blurRadius: 40,
              spreadRadius: -12,
            ),
          ],
        ),
        // Named "Go to today" alone, as the web's aria-label.
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              RotatedBox(
                quarterTurns: up ? 2 : 0,
                child: const LandingIcon(_arrowDown, size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                'Today',
                style: LandingType.body(15, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today's phase and day — "Getting Seen", "Day 17 of 1000 — next checkpoint
/// 3,000 followers." — under the page's name, which only a screen reader
/// hears (the web's sr-only h1).
class _Heading extends StatelessWidget {
  const _Heading({required this.phase, required this.today});

  final RoadmapPhase phase;
  final int today;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned(
          left: 0,
          top: 0,
          width: 1,
          height: 1,
          child: Semantics(
            header: true,
            label: 'LinkedIn Personal Branding Roadmap',
            child: const SizedBox.expand(),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                phase.name,
                style: LandingType.display(36, em: -0.045, height: 1.02),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              // The journey's length ungrouped and the mark grouped, as the
              // web prints them.
              'Day $today of $roadmapTotalDays — next checkpoint '
              '${NumberFormat.decimalPattern('en_US').format(phase.followerTarget)}'
              ' followers.',
              style: LandingType.body(
                15,
                height: 1.7,
                color: LandingColors.ink62,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
