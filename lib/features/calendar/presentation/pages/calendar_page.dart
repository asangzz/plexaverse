import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/calendar_controller.dart';
import '../../application/reschedule_controller.dart';
import '../../domain/calendar_month.dart';
import '../../domain/calendar_post.dart';
import '../widgets/calendar_kit.dart';
import '../widgets/calendar_month_grid.dart';
import '../widgets/calendar_pending_strip.dart';
import '../widgets/day_detail_sheet.dart';
import '../widgets/schedule_time_sheet.dart';
import '../../../../core/time/account_clock.dart';

/// **Calendar** — the web's `/calendar`, on the Landing kit.
///
/// The web's order: the title with "N scheduled · M pending", Today and the
/// month pager, the month grid, and the pending posts (the web's rail; on a
/// phone its "N pending" pill).
///
/// ## The one structural departure: no drag-and-drop
///
/// The web moves a post between days with `@dnd-kit`. On a phone its
/// press-and-hold competes with the scroll the grid and the strip both need,
/// and the web itself ships a touch fallback for it. So this screen makes the
/// fallback the main path and names it:
///
///   1. Tap a pending card, **or** "Move to another day" on a scheduled post
///      in the day sheet. The grid goes into **pick-a-day** mode, scrolls
///      into view and says so.
///   2. Tap a day. The time sheet opens on a suggested free hour.
///   3. Confirm. `PATCH /posts/{id}` sets `scheduledFor` and `status`.
///
/// Tapping a day outside pick-a-day mode opens that day's sheet, exactly as
/// the web's `onSelectDay` does.
///
/// ## Screen-local state stays in the widget
///
/// The month being viewed, the selected day and the post being moved are
/// ephemeral UI state and live here as [ValueNotifier]s — they feed only the
/// pager and the 42-cell grid, so a day tap rebuilds those and not the page.
/// Only the posts go through a controller.
class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  final ValueNotifier<DateTime> _viewMonth = ValueNotifier<DateTime>(
    _currentMonth(),
  );
  final ValueNotifier<DateTime?> _selectedDay = ValueNotifier<DateTime?>(null);

  /// The post waiting for a day. Non-null puts the grid into pick-a-day mode.
  ///
  /// A selection with no destination yet: nothing has been sent, and leaving
  /// the page cancels it. The reschedule it leads to outlives this screen on
  /// [RescheduleController].
  final ValueNotifier<CalendarPost?> _moving = ValueNotifier<CalendarPost?>(
    null,
  );

  /// The grid reads all three. Built once and held, because
  /// `Listenable.merge` returns a new object per call.
  late final Listenable _gridInputs = Listenable.merge(<Listenable>[
    _viewMonth,
    _selectedDay,
    _moving,
  ]);

  /// Where pick-a-day mode scrolls to, so the days being asked for are on
  /// screen when a pending card below the grid arms it.
  final GlobalKey _gridKey = GlobalKey();

  static DateTime _currentMonth() {
    final DateTime now = AccountClock.nowWall();
    return DateTime(now.year, now.month);
  }

  void _stepMonth(int delta) {
    final DateTime month = _viewMonth.value;
    _viewMonth.value = DateTime(month.year, month.month + delta);
  }

  void _pick(CalendarPost post) {
    _moving.value = post;
    // After the frame that lays the "Pick a day" notice out, so the scroll
    // lands on the notice and the grid together.
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      final BuildContext? grid = _gridKey.currentContext;
      if (!mounted || grid == null) return;
      Scrollable.ensureVisible(
        grid,
        duration: calendarMotion(context, const Duration(milliseconds: 300)),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _viewMonth.dispose();
    _selectedDay.dispose();
    _moving.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(calendarControllerProvider);
    await ref.read(calendarControllerProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<CalendarBuckets> buckets = ref.watch(
      calendarControllerProvider,
    );

    return LandingScaffold(
      bottomSafe: true,
      header: LandingBackHeader(onBack: () => calendarBack(context)),
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.inkCardTop,
        onRefresh: _refresh,
        child: buckets.when(
          loading: () => const _CalendarSkeleton(),
          error: (Object error, StackTrace _) => _CalendarError(
            onRetry: () => ref.invalidate(calendarControllerProvider),
          ),
          data: _body,
        ),
      ),
    );
  }

  Widget _body(CalendarBuckets buckets) {
    final Map<String, List<CalendarPost>> byDay = groupByDay(buckets.scheduled);
    // The in-flight state AND the last failure of a move onto a new day. On
    // the controller so neither dies with this screen.
    final AsyncValue<void> reschedule = ref.watch(rescheduleControllerProvider);

    return _CalendarList(
      children: <Widget>[
        _gutter(
          CalendarPageTitle(
            kicker:
                '${buckets.scheduled.length} scheduled · '
                '${buckets.pending.length} pending',
            title: 'Calendar',
          ),
        ),
        const SizedBox(height: 24),
        _gutter(
          ValueListenableBuilder<DateTime>(
            valueListenable: _viewMonth,
            builder: (BuildContext context, DateTime month, Widget? _) =>
                _MonthControls(
                  viewMonth: month,
                  // `_stepMonth`, not arithmetic on the `month` this builder
                  // was handed: that one is a frame old, so two taps inside
                  // one frame would both step off it and lose one.
                  onPrevious: () => _stepMonth(-1),
                  onNext: () => _stepMonth(1),
                  onToday: () => _viewMonth.value = _currentMonth(),
                ),
          ),
        ),

        if (reschedule.error case final Object err) ...<Widget>[
          const SizedBox(height: 16),
          _gutter(
            CalendarNotice(
              dot: LandingColors.red,
              title: 'Could not reschedule',
              body: calendarErrorWords(err),
              live: true,
              action: GhostButton(
                label: 'Dismiss',
                onPressed: () => ref
                    .read(rescheduleControllerProvider.notifier)
                    .acknowledge(),
              ),
            ),
          ),
        ],

        if (reschedule.isLoading) ...<Widget>[
          const SizedBox(height: 16),
          _gutter(
            const CalendarNotice(
              dot: LandingColors.periwinkle,
              title: 'Scheduling…',
              live: true,
            ),
          ),
        ],

        // The pick-a-day notice and the grid scroll into view together.
        KeyedSubtree(
          key: _gridKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // The gap rides inside the builder so it goes with the notice.
              ValueListenableBuilder<CalendarPost?>(
                valueListenable: _moving,
                builder:
                    (BuildContext context, CalendarPost? moving, Widget? _) =>
                        moving == null
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(
                              LandingSize.gutter,
                              16,
                              LandingSize.gutter,
                              0,
                            ),
                            child: CalendarNotice(
                              dot: LandingColors.lavender,
                              title: 'Pick a day for this post',
                              body: truncate(moving.displayText, 110),
                              live: true,
                              action: GhostButton(
                                label: 'Cancel',
                                onPressed: () => _moving.value = null,
                              ),
                            ),
                          ),
              ),
              const SizedBox(height: 20),
              _gutter(
                ListenableBuilder(
                  listenable: _gridInputs,
                  builder: (BuildContext context, Widget? _) =>
                      CalendarMonthGrid(
                        viewMonth: _viewMonth.value,
                        byDay: byDay,
                        selectedDay: _selectedDay.value,
                        pickMode: _moving.value != null,
                        onSelectDay: (DateTime day) =>
                            _onSelectDay(day, buckets, byDay),
                      ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 40),
        _gutter(_PendingHeading(count: buckets.pending.length)),
        const SizedBox(height: 16),
        CalendarPendingStrip(pending: buckets.pending, onPick: _pick),
      ],
    );
  }

  Future<void> _onSelectDay(
    DateTime day,
    CalendarBuckets buckets,
    Map<String, List<CalendarPost>> byDay,
  ) async {
    final CalendarPost? moving = _moving.value;

    // Pick-a-day mode: this tap chooses the destination.
    if (moving != null) {
      _moving.value = null;
      await _scheduleOnto(day: day, post: moving, byDay: byDay);
      return;
    }

    _selectedDay.value = day;

    final DaySheetRequest? request = await DayDetailSheet.show(
      context,
      day: day,
      scheduled: byDay[dayKey(day)] ?? const <CalendarPost>[],
      pending: buckets.pending,
    );
    // Past this point every write lands on a notifier this State owns, and
    // writing to a disposed one throws.
    if (!mounted) return;
    _selectedDay.value = null;
    if (request == null) return;

    switch (request.intent) {
      case DaySheetIntent.scheduleHere:
        await _scheduleOnto(day: day, post: request.post, byDay: byDay);
      case DaySheetIntent.moveElsewhere:
        // The destination is not known yet — hand the grid over.
        _pick(request.post);
    }
  }

  Future<void> _scheduleOnto({
    required DateTime day,
    required CalendarPost post,
    required Map<String, List<CalendarPost>> byDay,
  }) async {
    final List<DateTime> occupied = <DateTime>[
      for (final CalendarPost p in byDay[dayKey(day)] ?? const <CalendarPost>[])
        if (p.calendarDate != null) AccountClock.wall(p.calendarDate!),
    ];

    final DateTime? when = await ScheduleTimeSheet.show(
      context,
      day: day,
      post: post,
      occupied: occupied,
    );
    if (when == null || !mounted) return;

    // The in-flight flag, the failure and the log line live on the
    // controller, which outlives this screen.
    final bool ok = await ref
        .read(rescheduleControllerProvider.notifier)
        .run(postId: post.id, when: when);
    if (ok && mounted) {
      showLandingToast(
        context,
        'Scheduled for '
        '${DateFormat('EEEE, MMMM d').format(AccountClock.wall(when))} '
        'at ${DateFormat.jm().format(AccountClock.wall(when))}.',
      );
    }
  }
}

Widget _gutter(Widget child) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: LandingSize.gutter),
  child: child,
);

/// The page's scroll: always scrollable, so pull to refresh works on a short
/// month too.
class _CalendarList extends StatelessWidget {
  const _CalendarList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(0, 24, 0, 40),
    children: children,
  );
}

/// Today and the month pager, in the web's order: "Today", then
/// ‹ Month Year ›, in one glass pill.
class _MonthControls extends StatelessWidget {
  const _MonthControls({
    required this.viewMonth,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime viewMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final String label = DateFormat('MMMM y').format(viewMonth);
    return Row(
      children: <Widget>[
        GhostButton(label: 'Today', onPressed: onToday),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: LandingSize.hitLarge,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: LandingColors.glass,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: LandingColors.glassLine),
            ),
            child: Row(
              children: <Widget>[
                LandingIconButton(
                  glyph: LandingIcons.chevronLeft,
                  label: 'Previous month',
                  tone: LandingIconButtonTone.ghost,
                  onPressed: onPrevious,
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: LandingType.body(16, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                LandingIconButton(
                  glyph: LandingIcons.chevronRight,
                  label: 'Next month',
                  tone: LandingIconButtonTone.ghost,
                  onPressed: onNext,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Pending posts" — the web's rail, and its phone pill's "N pending".
class _PendingHeading extends StatelessWidget {
  const _PendingHeading({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: <Widget>[
      Expanded(
        child: Semantics(
          header: true,
          child: Text('Pending posts', style: LandingType.h3),
        ),
      ),
      Text(
        '$count pending',
        style: LandingType.mono(13, color: LandingColors.ink50),
      ),
    ],
  );
}

/// The loading state — the real layout's silhouette, named once.
class _CalendarSkeleton extends StatelessWidget {
  const _CalendarSkeleton();

  @override
  Widget build(BuildContext context) => _CalendarList(
    children: <Widget>[
      _gutter(const CalendarPageTitle(title: 'Calendar')),
      const SizedBox(height: 24),
      _gutter(
        LandingSkeletonGroup(
          label: 'Loading your calendar',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Row(
                children: <Widget>[
                  LandingSkeleton(width: 92, height: 44, radius: 999),
                  SizedBox(width: 8),
                  Expanded(child: LandingSkeleton(height: 52, radius: 999)),
                ],
              ),
              const SizedBox(height: 20),
              LandingSkeleton(
                height: MediaQuery.sizeOf(context).width,
                radius: 24,
              ),
              const SizedBox(height: 40),
              const LandingSkeleton(width: 160, height: 22),
              const SizedBox(height: 16),
              const LandingSkeleton(height: 120, radius: 24),
            ],
          ),
        ),
      ),
    ],
  );
}

class _CalendarError extends StatelessWidget {
  const _CalendarError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _CalendarList(
    children: <Widget>[
      _gutter(const CalendarPageTitle(title: 'Calendar')),
      const SizedBox(height: 24),
      _gutter(
        Semantics(
          liveRegion: true,
          child: CalendarEmpty(
            dot: LandingColors.red,
            label: 'Could not load',
            title: 'The calendar did not load.',
            body: 'Check your connection, then try again.',
            action: GhostButton(
              label: 'Try again',
              icon: LandingIcons.retry,
              onPressed: onRetry,
            ),
          ),
        ),
      ),
    ],
  );
}
