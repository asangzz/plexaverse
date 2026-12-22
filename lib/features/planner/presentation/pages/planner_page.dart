import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/tour_anchor.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../../settings/application/settings_controllers.dart';
import '../../../settings/domain/settings_entities.dart';
import '../../../plexa/presentation/widgets/plexa_moment.dart';
import '../../application/planner_controller.dart';
import '../../application/planner_extras_controllers.dart';
import '../../application/planner_month.dart';
import '../widgets/planner_extras_panels.dart' show showChatGptSheet;
import '../../domain/display_phase.dart';
import '../../domain/plan_slot.dart';
import '../../domain/planner_repository.dart';
import '../../domain/weekly_article.dart';
import '../month/month_cards.dart';
import '../month/month_model.dart';
import '../month/month_parts.dart';
import '../month/month_week_tabs.dart';
import '../sheets/article_sheet.dart';
import '../sheets/day_sheet.dart';
import '../sheets/planner_sheet_frame.dart';

/// The toast for a Publish now's [outcome] (the web's publishDay copy).
String publishToastFor(PublishOutcome outcome) => switch (outcome) {
  PublishDone() => 'Published to LinkedIn.',
  PublishHeld(:final String reason) => reason,
  PublishReconnect() =>
    'Publish failed — your LinkedIn connection has expired. '
        'Reconnect it under Accounts, then try again.',
  PublishNetworkError() => 'Publish failed — network error. Please try again.',
  PublishTimedOut() =>
    'Publishing is taking longer than expected. Check Posts before trying '
        'again.',
  PublishFailed(:final String? reason) =>
    reason == null
        ? 'Publish failed. Please try again.'
        : 'Publish failed — $reason',
};

/// **Planner** — the month at once (LandingPlanner; the web's
/// `PlannerClient.tsx` month view). A dock page: the shell draws the header
/// and the dock, so this draws neither and does not pad for the system bars.
///
/// The month's working days are one row of cards that scrolls sideways — a
/// post card per post day, the week's newsletter on Thursday, a video card on
/// an older week's video day — with the week tabs above it and their lavender
/// lens following the row. Each card approves, publishes, writes or opens its
/// day; the day and the article open as sheets.
class PlannerPage extends ConsumerStatefulWidget {
  const PlannerPage({
    this.focusDay,
    this.focusWeek,
    this.focusToken,
    super.key,
  });

  /// A day to open on arrival (slot index, 0 = Monday) — `/planner?day=N`,
  /// which the set-up levels link to. Null opens the month as usual.
  final int? focusDay;

  /// `&week=` — the planner week [focusDay] belongs to. Null = this week.
  final int? focusWeek;

  /// `&at=` — changes per tap, so linking the same day again reopens it.
  final String? focusToken;

  @override
  ConsumerState<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends ConsumerState<PlannerPage> {
  static const double _gap = 10;

  PlannerMonth _month = PlannerMonth.of(DateTime.now());

  /// Whether the month on screen is the one the page opened on.
  PlannerMonth? _home;

  final ScrollController _row = ScrollController();
  final ValueNotifier<double> _lens = ValueNotifier<double>(0);
  int _activeWeek = 0;
  Timer? _settle;

  /// The card to bring to the left edge once the month's days are laid out.
  String? _landOn;
  bool _placed = false;

  /// The deep-linked day this page has already opened.
  String? _openedFocus;

  /// Per-card work in flight, keyed by `MonthDay.key`.
  final Set<String> _approving = <String>{};
  String? _publishing;
  String? _unapproving;

  /// "Approving 2 of 5…": `scope` is null for the month, else a week number.
  ({int? scope, int done, int total})? _bulk;

  /// The review's fixes, per post the server held.
  final Map<String, String> _held = <String, String>{};

  /// A status shown before the read catches up (an approve just made).
  final Map<String, SlotStatus> _overrides = <String, SlotStatus>{};

  @override
  void initState() {
    super.initState();
    _row.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant PlannerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusDay != oldWidget.focusDay ||
        widget.focusWeek != oldWidget.focusWeek ||
        widget.focusToken != oldWidget.focusToken) {
      _openedFocus = null;
      _placed = false;
      _landOn = null;
      if (_home != null) setState(() => _month = _home!);
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    _row.dispose();
    _lens.dispose();
    super.dispose();
  }

  double get _step => monthCardWidth(context) + _gap;

  // ─── The read ──────────────────────────────────────────────────────────────

  /// The month's read with the controller's live week laid over it, so a
  /// post written or given an image in a sheet shows on its card at once.
  PlannerMonthRead? _withLive(PlannerMonthRead? read) {
    if (read == null) return null;
    final WeekPlan? live = ref.watch(plannerControllerProvider).value?.plan;
    if (live == null ||
        live.season != read.season ||
        !read.plans.containsKey(live.weekNumber)) {
      return read;
    }
    return PlannerMonthRead(
      month: read.month,
      currentWeekNumber: read.currentWeekNumber,
      season: read.season,
      anchor: read.anchor,
      weeks: read.weeks,
      plans: <int, WeekPlan?>{...read.plans, live.weekNumber: live},
      articles: read.articles,
      readAt: read.readAt,
    );
  }

  Future<void> _refresh() async {
    _overrides.clear();
    ref.invalidate(plannerControllerProvider);
    ref.invalidate(articleControllerProvider);
    ref.invalidate(videoScriptsControllerProvider);
    ref.invalidate(plannerArticleBodyProvider);
    ref.invalidate(plannerMonthProvider(_month));
    await ref.read(plannerMonthProvider(_month).future);
  }

  void _reread() {
    ref.invalidate(plannerMonthProvider(_month));
    ref.invalidate(plannerControllerProvider);
  }

  // ─── The row and its lens ──────────────────────────────────────────────────

  List<int> _firsts = const <int>[];

  void _onScroll() {
    if (!_row.hasClients) return;
    final double step = _step;
    final double maxIndex = _row.position.maxScrollExtent / step;
    final double pos = lensPosition(
      _row.offset / step,
      weekAnchors(_firsts, maxIndex),
    );
    _lens.value = pos;
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 120), () {
      if (mounted && pos.round() != _activeWeek) {
        setState(() => _activeWeek = pos.round());
      }
    });
  }

  void _scrollTo(double left) {
    if (!_row.hasClients) return;
    final double target = left.clamp(0, _row.position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      _row.jumpTo(target);
    } else {
      _row.animateTo(
        target,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _stepBy(int dir, int count) {
    if (!_row.hasClients) return;
    final double step = _step;
    final int maxIndex = math.min(
      math.max(0, count - 1),
      (_row.position.maxScrollExtent / step).round(),
    );
    final int target = ((_row.offset / step).round() + dir).clamp(0, maxIndex);
    _scrollTo(target * step);
  }

  void _scrollToWeek(int position) {
    if (position < 0 || position >= _firsts.length) return;
    final double step = _step;
    final double maxIndex = _row.hasClients
        ? _row.position.maxScrollExtent / step
        : 0;
    _scrollTo(weekAnchors(_firsts, maxIndex)[position] * step);
  }

  /// Puts [index] at the left edge without animating, once laid out.
  void _place(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_row.hasClients) return;
      _row.jumpTo(
        (index * _step).clamp(0, _row.position.maxScrollExtent).toDouble(),
      );
      _onScroll();
    });
  }

  void _showMonth(PlannerMonth m, {String? landOn}) {
    setState(() {
      _month = m;
      _placed = false;
      _landOn = landOn;
      _activeWeek = 0;
      _lens.value = 0;
    });
  }

  // ─── Sheets ────────────────────────────────────────────────────────────────

  /// Points the planner's week at [week] so a sheet works on it.
  void _pointAt(int week, PlannerMonthRead read) {
    final PlannerWeek weeks = ref.read(plannerWeekProvider.notifier);
    if (week == read.currentWeekNumber) {
      weeks.showCurrent();
    } else {
      weeks.show(week, read.season);
    }
  }

  Future<void> _openDay(
    MonthDay day,
    PlannerMonthRead read, {
    bool? pendingGenerate,
  }) async {
    _pointAt(day.week.weekNumber, read);
    await showPlannerSheet<void>(
      context,
      builder: (BuildContext ctx) => DaySheet(
        weekNumber: day.week.weekNumber,
        season: read.season,
        slotIndex: day.slotIndex,
        date: day.date,
        pendingGenerate: pendingGenerate,
      ),
    );
    if (mounted) _reread();
  }

  /// "Write the post". A SLAY day (planned from the idea pool) is written in
  /// the chat Write, on that day — the web's `writeHref`; any other day is
  /// generated in its day sheet.
  Future<void> _write(MonthDay day, PlannerMonthRead read) async {
    if (day.slot?.isSlay ?? false) {
      await context.push<void>(
        ZaveRoutes.createForDay(
          day.week.weekNumber,
          day.slotIndex,
          season: read.season,
        ),
      );
      if (mounted) _reread();
      return;
    }
    await _openDay(day, read, pendingGenerate: false);
  }

  Future<void> _openArticle(MonthDay day, PlannerMonthRead read) async {
    _pointAt(day.week.weekNumber, read);
    await showPlannerSheet<void>(
      context,
      builder: (BuildContext ctx) => ArticleSheet(
        weekNumber: day.week.weekNumber,
        season: read.season,
        date: day.date,
      ),
    );
    if (mounted) _reread();
  }

  Future<void> _confirmRewrite(MonthDay day, PlannerMonthRead read) async {
    final bool ok = await showLandingConfirm(
      context,
      title: 'Rewrite this post?',
      description:
          'A fresh post will be written for this day. The existing draft '
          'will be replaced and cannot be recovered.',
      confirmLabel: 'Rewrite',
      cancelLabel: 'Cancel',
    );
    if (ok && mounted) await _openDay(day, read, pendingGenerate: true);
  }

  /// The linked day, opened once its month has loaded.
  void _openFocus(PlannerMonthRead read, List<MonthDay> days) {
    final int? slot = widget.focusDay;
    if (slot == null) return;
    final int week = widget.focusWeek ?? read.currentWeekNumber;
    final String key = '$week-$slot';
    if (_openedFocus == key) return;
    if (!read.weeks.any((MonthWeek w) => w.weekNumber == week)) {
      // The linked week is in another month: show that month first.
      final PlannerMonth there = initialMonth(
        DateTime.now(),
        week,
        read.anchor,
      );
      if (there != _month) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showMonth(there, landOn: key);
        });
        return;
      }
    }
    _openedFocus = key;
    final MonthDay? day = days.where((MonthDay d) => d.key == key).firstOrNull;
    final WeekPlan? plan = read.plans[week];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // One sheet at a time: a level tapped while another day's sheet is
      // open replaces it rather than stacking.
      Navigator.of(context).popUntil((Route<dynamic> r) => r.isFirst);
      if (day != null && day.kind == MonthDayKind.article) {
        _openArticle(day, read);
      } else if (plan != null && slot >= 0 && slot < plan.posts.length) {
        _openDay(
          day ??
              MonthDay(
                week: read.weeks.firstWhere(
                  (MonthWeek w) => w.weekNumber == week,
                ),
                slotIndex: slot,
                date: weekDatesFor(week, read.anchor)[slot],
                kind: MonthDayKind.post,
                slot: plan.posts[slot],
                plan: plan,
              ),
          read,
        );
      }
    });
  }

  // ─── Actions ───────────────────────────────────────────────────────────────

  bool _holdApplies(PlanSlot? slot) =>
      slot?.postId != null &&
      slot!.status != SlotStatus.approved &&
      slot.status != SlotStatus.published &&
      slot.review?.ok != true;

  String _heldMessage(WeekPlan plan, int slotIndex) {
    final List<String> fixes =
        plan.posts
            .elementAtOrNull(slotIndex)
            ?.review
            ?.errors
            .take(2)
            .toList() ??
        const <String>[];
    return fixes.isEmpty
        ? 'Held — fix it first.'
        : 'Held — fix it first: ${fixes.join(' ')}';
  }

  /// Approves one day. Quiet in a bulk run, which reports once at the end.
  Future<String> _approve(MonthDay day, {bool quiet = false}) async {
    final WeekPlan? plan = day.plan;
    final String? postId = day.slot?.postId;
    if (plan == null || postId == null) return 'error';
    setState(() {
      _approving.add(day.key);
      _overrides[day.key] = SlotStatus.approved;
    });
    String outcome = 'error';
    String message;
    try {
      final ApproveResult result = await ref
          .read(plannerMonthActionsProvider)
          .approve(plan, day.slotIndex);
      if (result.held) {
        message = _heldMessage(result.plan, day.slotIndex);
        _held[postId] = message;
        outcome = 'held';
      } else {
        _held.remove(postId);
        outcome = 'ok';
        if (result.scheduledFor != null) {
          message =
              'Approved — publishing ${_whenLabel(result.scheduledFor!)}.';
        } else if (result.postUpdated) {
          message =
              "Approved. That slot's time has passed, so publish it "
              'yourself when you are ready.';
        } else {
          message = 'Approved. Nothing is queued yet — this day has no post.';
        }
      }
    } on Object {
      message = 'Couldn’t approve that post. Try again.';
    }
    if (!mounted) return outcome;
    if (!quiet) showLandingToast(context, message);
    if (outcome != 'ok') _overrides.remove(day.key);
    setState(() => _approving.remove(day.key));
    ref.invalidate(plannerControllerProvider);
    try {
      ref.invalidate(plannerMonthProvider(_month));
      await ref.read(plannerMonthProvider(_month).future);
    } on Object {
      // The stale banner says so.
    }
    if (mounted) setState(() => _overrides.remove(day.key));
    return outcome;
  }

  Future<void> _approveMany(int? scope, List<MonthDay> list) async {
    if (_bulk != null || list.isEmpty) return;
    int ok = 0;
    int held = 0;
    int failed = 0;
    setState(() => _bulk = (scope: scope, done: 0, total: list.length));
    for (int i = 0; i < list.length; i++) {
      final String outcome = await _approve(list[i], quiet: true);
      if (outcome == 'ok') {
        ok++;
      } else if (outcome == 'held') {
        held++;
      } else {
        failed++;
      }
      if (!mounted) return;
      setState(() => _bulk = (scope: scope, done: i + 1, total: list.length));
    }
    setState(() => _bulk = null);
    final String time = timeLabel(_preferredTime);
    final List<String> parts = <String>[
      '$ok post${ok == 1 ? '' : 's'} approved.',
      if (held > 0)
        '$held held — fix ${held == 1 ? 'it' : 'them'} on '
            '${held == 1 ? 'its card' : 'their cards'} first.',
      if (failed > 0)
        '$failed couldn’t be approved — try ${failed == 1 ? 'it' : 'them'} '
            'on ${failed == 1 ? 'its card' : 'their cards'}.',
      if (held == 0 && failed == 0) 'Each goes out at $time on its day.',
    ];
    showLandingToast(context, parts.join(' '));
  }

  Future<void> _publish(MonthDay day) async {
    final WeekPlan? plan = day.plan;
    final String? postId = day.slot?.postId;
    if (plan == null || postId == null || _publishing != null) return;
    setState(() => _publishing = day.key);
    final PublishOutcome outcome = await ref
        .read(plannerMonthActionsProvider)
        .publish(plan, day.slotIndex, postId);
    if (!mounted) return;
    switch (outcome) {
      case PublishDone():
        _held.remove(postId);
      case PublishHeld(:final String reason):
        _held[postId] = reason;
      default:
        break;
    }
    setState(() => _publishing = null);
    showLandingToast(context, publishToastFor(outcome));
    _reread();
  }

  Future<void> _backToDraft(MonthDay day) async {
    final WeekPlan? plan = day.plan;
    final String? postId = day.slot?.postId;
    if (plan == null || postId == null || _unapproving != null) return;
    setState(() => _unapproving = day.key);
    String message;
    try {
      await ref
          .read(plannerMonthActionsProvider)
          .backToDraft(
            plan,
            day.slotIndex,
            postId,
            scheduledFor: slotMoment(day.date, _preferredTime),
          );
      message =
          'Back to draft. ${dayMonth(day.date)}’s post won’t go out until '
          'you approve it again.';
    } on Object {
      message = 'Couldn’t move the post back to draft. Try again.';
    }
    if (!mounted) return;
    setState(() => _unapproving = null);
    showLandingToast(context, message);
    _reread();
  }

  /// The newsletter card's Copy: the article's title and body.
  Future<bool> _copyArticle(MonthDay day, PlannerMonthRead read) async {
    try {
      final String body = await ref.read(
        plannerArticleBodyProvider(day.week.weekNumber, read.season).future,
      );
      if (body.trim().isEmpty) return false;
      final String? title = read.articles[day.week.weekNumber]?.article?.title;
      await Clipboard.setData(
        ClipboardData(
          text: title == null || title.isEmpty ? body : '$title\n\n$body',
        ),
      );
      return true;
    } on Object {
      return false;
    }
  }

  /// "today at 09:00" / "Mon at 09:00" / "12 Oct at 09:00".
  static String _whenLabel(DateTime when) {
    const List<String> days = <String>[
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final DateTime local = when.toLocal();
    final DateTime now = DateTime.now();
    final String time =
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return 'today at $time';
    }
    final Duration ahead = local.difference(
      DateTime(now.year, now.month, now.day),
    );
    if (ahead.inDays < 7) return '${days[local.weekday - 1]} at $time';
    return '${local.day} ${months[local.month - 1]} at $time';
  }

  String? get _preferredTime =>
      ref.read(preferencesControllerProvider).value?.preferredTime;

  MonthDay _withOverride(MonthDay d) {
    final SlotStatus? s = _overrides[d.key];
    final PlanSlot? slot = d.slot;
    if (s == null || slot == null) return d;
    return MonthDay(
      week: d.week,
      slotIndex: d.slotIndex,
      date: d.date,
      kind: d.kind,
      slot: slot.copyWith(status: s),
      plan: d.plan,
    );
  }

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PlannerMonthRead> month = ref.watch(
      plannerMonthProvider(_month),
    );
    final PlannerMonthRead? read = _withLive(month.value);
    _home ??= read == null ? null : PlannerMonth.of(DateTime.now());

    final Widget body;
    if (read == null) {
      body = month.hasError
          ? _StatePanel(
              title: 'Couldn’t load your plan.',
              action: GhostButton(
                label: 'Try again',
                onPressed: () => ref.invalidate(plannerMonthProvider(_month)),
              ),
              alert: true,
            )
          : _MonthSkeleton(month: _month);
    } else if (read.weeks.isEmpty) {
      body = _StatePanel(
        title: 'Your plan starts after ${_month.name}.',
        action: GhostButton(
          label: 'Back to this month',
          onPressed: () => _showMonth(PlannerMonth.of(DateTime.now())),
        ),
      );
    } else if (_needsFirstPlan(read)) {
      body = _FirstPlan(onRefresh: _refresh);
    } else {
      body = _monthView(read, stale: month.hasError);
    }

    // A Material, not a bare ColoredBox: the page's text needs one above it
    // wherever it is drawn (the shell's Scaffold gives one, a test harness
    // or any other host may not — no yellow-underlined fallback text).
    return Material(
      color: LandingColors.black,
      child: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.inkCardTop,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
          children: <Widget>[body],
        ),
      ),
    );
  }

  /// This week has no plan yet and the month on screen is this month (the
  /// web's `needsFirstPlan`): build it once, on arrival.
  bool _needsFirstPlan(PlannerMonthRead read) {
    final bool homeMonth =
        _home == null ||
        (read.month.year == _home!.year && read.month.month == _home!.month);
    final bool needs =
        homeMonth &&
        read.plans.containsKey(read.currentWeekNumber) &&
        read.plans[read.currentWeekNumber] == null;
    if (needs) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(firstPlanControllerProvider.notifier).ensure();
      });
    }
    return needs;
  }

  Widget _monthView(PlannerMonthRead read, {required bool stale}) {
    final DateTime now = DateTime.now();
    final UserPreferences? prefs = ref
        .watch(preferencesControllerProvider)
        .value;
    final String? preferredTime = prefs?.preferredTime;
    final Map<int, Set<SlotWork>> busy = ref.watch(plannerBusyProvider);
    final WeekPlan? live = ref.watch(plannerControllerProvider).value?.plan;

    // The month's days, with an approve just made shown before the re-read.
    final List<MonthDay> days = <MonthDay>[
      for (final MonthDay d in monthDays(read.weeks, read.plans, read.month))
        _withOverride(d),
    ];

    MonthStateResult stateOf(MonthDay d) {
      final bool liveWeek =
          live != null &&
          live.weekNumber == d.week.weekNumber &&
          live.season == read.season;
      final Set<SlotWork> work = liveWeek
          ? busy[d.slotIndex] ?? const <SlotWork>{}
          : const <SlotWork>{};
      final String? postId = d.slot?.postId;
      return monthDayState(
        d,
        currentWeekNumber: read.currentWeekNumber,
        preferredTime: preferredTime,
        now: now,
        working: work.contains(SlotWork.writing),
        imaging:
            work.contains(SlotWork.image) ||
            work.contains(SlotWork.poster) ||
            work.contains(SlotWork.photo),
        held:
            postId != null && _held.containsKey(postId) && _holdApplies(d.slot),
      );
    }

    final Map<String, MonthStateResult> results = <String, MonthStateResult>{
      for (final MonthDay d in days) d.key: stateOf(d),
    };
    final List<MonthDay> readyDays = <MonthDay>[
      for (final MonthDay d in days)
        if (d.kind == MonthDayKind.post && isReadyToApprove(results[d.key]!)) d,
    ];

    _firsts = <int>[
      for (final MonthWeek w in read.weeks)
        () {
          final int i = days.indexWhere(
            (MonthDay d) => d.week.weekNumber == w.weekNumber,
          );
          if (i >= 0) return i;
          return math.max(
            0,
            days.indexWhere((MonthDay d) => d.week.weekNumber > w.weekNumber),
          );
        }(),
    ];

    _openFocus(read, days);

    if (!_placed && days.isNotEmpty) {
      _placed = true;
      int initial = -1;
      if (_landOn != null) {
        initial = days.indexWhere((MonthDay d) => d.key == _landOn);
      }
      if (initial < 0 && widget.focusDay != null) {
        initial = days.indexWhere(
          (MonthDay d) =>
              d.key ==
              '${widget.focusWeek ?? read.currentWeekNumber}-${widget.focusDay}',
        );
      }
      if (initial < 0) {
        final DateTime today = midnight(now);
        initial = days.indexWhere((MonthDay d) => !d.date.isBefore(today));
        if (initial < 0) initial = days.length - 1;
      }
      _activeWeek = days[initial].week.position;
      _lens.value = _activeWeek.toDouble();
      _place(initial);
    }

    final String name = read.month.name;
    final AccountIdentity? me = ref.watch(accountSnapshotProvider).value?.user;
    final String line = (prefs?.profession ?? prefs?.headline ?? '').trim();
    final PostAuthor author = PostAuthor(
      name: me == null || me.name.isEmpty ? 'You' : me.name,
      imageUrl: me?.avatarUrl,
      line: line.isEmpty ? null : line,
    );
    final bool companyPage =
        prefs != null && prefs.isCompany && prefs.companyPageId != null;

    final List<MonthTab> tabs = <MonthTab>[
      for (final MonthWeek w in read.weeks)
        () {
          final (DateTime a, DateTime b) = clipToMonth(w, read.month);
          final List<MonthDay> posts = days
              .where(
                (MonthDay d) =>
                    d.week.weekNumber == w.weekNumber &&
                    d.kind == MonthDayKind.post,
              )
              .toList();
          final int done = posts
              .where((MonthDay d) => isApprovedOrOut(results[d.key]!.state))
              .length;
          return MonthTab(
            label: 'Week ${w.position + 1}',
            dates: rangeLabel(a, b),
            semanticLabel:
                'Week ${w.position + 1}, ${rangeWords(w.sunday, w.saturday)}: '
                '$done of ${posts.length} post${posts.length == 1 ? '' : 's'} '
                'approved',
            progress: posts.isEmpty ? 0 : done / posts.length,
          );
        }(),
    ];

    CardPlace placeOf(int i) => CardPlace(
      ordinal: i + 1,
      total: days.length,
      weekCount: read.weeks.length,
      prevLabel: i > 0 ? dayMonth(days[i - 1].date) : null,
      nextLabel: i < days.length - 1 ? dayMonth(days[i + 1].date) : null,
      onStep: (int dir) => _stepBy(dir, days.length),
    );

    ({List<NewsletterRow> rows, List<MonthDay> ready}) rowsOf(MonthDay day) {
      final List<MonthDay> all = weekDays(
        day.week,
        day.plan,
      ).where((MonthDay d) => d.kind != MonthDayKind.article).toList();
      final List<NewsletterRow> rows = <NewsletterRow>[
        for (final MonthDay d in all)
          () {
            final MonthStateResult r = results[d.key] ?? stateOf(d);
            final (String status, RowEmphasis emphasis) = weekRowStatus(r, d);
            final WeekRow row = WeekRow(
              day: d,
              role: rowRole(d),
              status: status,
              emphasis: emphasis,
            );
            if (read.month.contains(d.date)) return NewsletterRow(row);
            final bool after = d.date.isAfter(read.month.last);
            final PlannerMonth other = read.month.shift(after ? 1 : -1);
            final bool waits =
                d.kind == MonthDayKind.post &&
                (r.state == MonthState.ready ||
                    r.state == MonthState.held ||
                    r.state == MonthState.late);
            final RowOpen? open = waits
                ? RowOpen(
                    '${dayMonth(d.date)}’s post, ${stateWords(r.state)}: '
                    'open ${other.name}',
                    () => _showMonth(other, landOn: d.key),
                  )
                : null;
            if (after && !isApprovedOrOut(r.state)) {
              return NewsletterRow(
                row.withStatus('${other.name} plan', RowEmphasis.muted),
                open: open,
              );
            }
            return NewsletterRow(row, open: open);
          }(),
      ];
      final List<MonthDay> ready = <MonthDay>[
        for (final MonthDay d in all)
          if (d.kind == MonthDayKind.post &&
              read.month.contains(d.date) &&
              isReadyToApprove(results[d.key] ?? stateOf(d)))
            d,
      ];
      return (rows: rows, ready: ready);
    }

    Widget cardAt(int i) {
      final MonthDay day = days[i];
      final CardPlace place = placeOf(i);
      switch (day.kind) {
        case MonthDayKind.article:
          final ({List<NewsletterRow> rows, List<MonthDay> ready}) r = rowsOf(
            day,
          );
          final ArticleState? article = read.articles[day.week.weekNumber];
          final int words = article?.article == null
              ? 0
              : wordCount(
                  ref
                          .watch(
                            plannerArticleBodyProvider(
                              day.week.weekNumber,
                              read.season,
                            ),
                          )
                          .value ??
                      '',
                );
          final ({int? scope, int done, int total})? bulk = _bulk;
          return MonthNewsletterCard(
            key: ValueKey<String>(day.key),
            day: day,
            place: place,
            article: article,
            words: words,
            rows: r.rows,
            readyCount: r.ready.length,
            approvingWeek: bulk != null && bulk.scope == day.week.weekNumber
                ? (done: bulk.done, total: bulk.total)
                : null,
            noPlan:
                day.plan == null &&
                day.week.weekNumber < read.currentWeekNumber,
            now: now,
            onApproveWeek: () => _approveMany(day.week.weekNumber, r.ready),
            onRead: () => _openArticle(day, read),
            onCopy: () => _copyArticle(day, read),
          );
        case MonthDayKind.videoScript:
          return MonthVideoCard(
            key: ValueKey<String>(day.key),
            day: day,
            place: place,
            onOpenDetails: () => _openDay(day, read),
          );
        case MonthDayKind.post:
          final MonthStateResult result = results[day.key]!;
          final String? postId = day.slot?.postId;
          return MonthPostCard(
            key: ValueKey<String>(day.key),
            day: day,
            result: result,
            place: place,
            author: author,
            preferredTime: preferredTime,
            now: now,
            companyPage: companyPage,
            heldMessage:
                postId != null &&
                    _held[postId] != null &&
                    _holdApplies(day.slot)
                ? _held[postId]
                : null,
            approving: _approving.contains(day.key),
            publishing: _publishing == day.key,
            unapproving: _unapproving == day.key,
            onApprove: () => _approve(day),
            onPublish: () => _publish(day),
            onBackToDraft: () => _backToDraft(day),
            onWrite: () => _write(day, read),
            onRewrite: () => _confirmRewrite(day, read),
            onOpenDetails: () => _openDay(day, read),
            onEdit: (String id) => context.push(ZaveRoutes.post(id)),
            onAddImage:
                day.plan != null &&
                    day.week.weekNumber >= read.currentWeekNumber &&
                    result.state != MonthState.failed &&
                    result.state != MonthState.missed
                ? () => _openDay(day, read)
                : null,
          );
      }
    }

    final MonthWeek activeWeek =
        read.weeks[_activeWeek.clamp(0, read.weeks.length - 1)];
    final double cardWidth = monthCardWidth(context);
    final ({int? scope, int done, int total})? bulk = _bulk;
    final bool monthBulk = bulk != null && bulk.scope == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (stale) ...<Widget>[
          _Row(
            child: _StaleBanner(readAt: read.readAt, onRetry: _refresh),
          ),
          const SizedBox(height: 20),
        ],
        Semantics(
          header: true,
          label: 'Planner: $name · ${monthSummary(days)}',
          excludeSemantics: true,
          child: Text(
            '$name · ${monthSummary(days)}',
            textAlign: TextAlign.center,
            style: LandingType.mono(
              13,
              lineHeight: 18,
              color: LandingColors.ink50,
            ),
          ),
        ),
        const SizedBox(height: 20),
        _Row(
          child: MonthWeekTabs(
            tabs: tabs,
            active: _activeWeek.clamp(0, tabs.length - 1),
            lens: _lens,
            monthName: name,
            onSelect: (int i) {
              setState(() => _activeWeek = i);
              _scrollToWeek(i);
            },
          ),
        ),
        const SizedBox(height: 20),
        Semantics(
          label: '$name’s posts',
          container: true,
          child: SizedBox(
            height: monthCardHeight,
            child: ListView.separated(
              controller: _row,
              scrollDirection: Axis.horizontal,
              dragStartBehavior: DragStartBehavior.down,
              physics: _SnapPhysics(step: cardWidth + _gap),
              padding: const EdgeInsets.fromLTRB(16, 0, 48, 0),
              itemCount: days.length,
              separatorBuilder: (BuildContext _, int _) =>
                  const SizedBox(width: _gap),
              itemBuilder: (BuildContext _, int i) =>
                  SizedBox(width: cardWidth, child: cardAt(i)),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _Row(
          child: Wrap(
            spacing: 20,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                'Each goes out at ${timeLabel(preferredTime)} on its day.',
                style: LandingType.body(
                  13,
                  lineHeight: 17,
                  color: LandingColors.ink62,
                ),
              ),
              if (readyDays.isNotEmpty)
                PrimaryButton(
                  label: monthBulk
                      ? 'Approving ${math.min(bulk.done + 1, bulk.total)} of '
                            '${bulk.total}…'
                      : 'Approve all ${readyDays.length} ready '
                            'post${readyDays.length == 1 ? '' : 's'}',
                  busy: monthBulk,
                  onPressed: bulk != null
                      ? null
                      : () => _approveMany(null, readyDays),
                ),
            ],
          ),
        ),
        // ── The live extras, under the board's elements ──────────────────
        _ReconnectPanel(),
        const SizedBox(height: 20),
        _Row(
          child: _WeekTools(
            read: read,
            week: activeWeek,
            plan: read.plans[activeWeek.weekNumber],
          ),
        ),
        const SizedBox(height: 20),
        _Row(
          child: _OtherMonths(
            month: read.month,
            home: _home ?? PlannerMonth.of(now),
            hasEarlier: read.weeks.first.weekNumber > 1,
            onShow: _showMonth,
          ),
        ),
      ],
    );
  }
}

/// A row of the page: 16 in from each side.
class _Row extends StatelessWidget {
  const _Row({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: child,
  );
}

/// Snaps the row a card at a time.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({required this.step, super.parent});

  final double step;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapPhysics(step: step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    double page = position.pixels / step;
    if (velocity < -toleranceFor(position).velocity) {
      page -= 0.5;
    } else if (velocity > toleranceFor(position).velocity) {
      page += 0.5;
    }
    final double target = (page.roundToDouble() * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < toleranceFor(position).distance) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// "Couldn't load the latest." — the month stays, as of its last good read.
class _StaleBanner extends StatelessWidget {
  const _StaleBanner({required this.readAt, required this.onRetry});

  final DateTime readAt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final int h = readAt.hour % 12 == 0 ? 12 : readAt.hour % 12;
    final String at =
        '$h:${readAt.minute.toString().padLeft(2, '0')} '
        '${readAt.hour < 12 ? 'am' : 'pm'}';
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Row(
          children: <Widget>[
            const ExcludeSemantics(
              child: LandingIcon(
                MonthGlyphs.info,
                size: 18,
                color: LandingColors.xp,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Couldn’t load the latest. This is your month as of $at.',
                style: LandingType.body(
                  13.5,
                  height: 1.45,
                  color: LandingColors.ink88,
                ),
              ),
            ),
            const SizedBox(width: 12),
            GhostButton(
              label: 'Try again',
              icon: MonthGlyphs.refresh,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// "LinkedIn is disconnected" — the board's night card, its white pill.
class _ReconnectPanel extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<LinkedinAccount>? accounts = ref
        .watch(linkedinAccountsControllerProvider)
        .value;
    if (accounts == null) return const SizedBox.shrink();
    final LinkedinAccount? broken = accounts
        .where((LinkedinAccount a) => !a.isHealthy)
        .firstOrNull;
    final bool noHealthy = !accounts.any((LinkedinAccount a) => a.isHealthy);
    if (!noHealthy && broken == null) return const SizedBox.shrink();
    final String body = broken != null
        ? noHealthy
              ? '${broken.profileName}: approved posts can’t go out until '
                    'you reconnect.'
              : '${broken.profileName}: posts set to go out through it can’t '
                    'until you reconnect.'
        : 'Approved posts can’t go out until you connect one.';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Semantics(
        liveRegion: true,
        child: LandingPanel(
          tone: PanelTone.night,
          radius: 32,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                broken != null
                    ? 'LinkedIn is disconnected'
                    : 'LinkedIn isn’t connected',
                style: LandingType.body(
                  16,
                  weight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: LandingType.body(
                  13.5,
                  height: 1.45,
                  color: LandingColors.ink55,
                ),
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: broken != null
                    ? 'Reconnect LinkedIn'
                    : 'Connect LinkedIn',
                icon: MonthGlyphs.link,
                expand: true,
                onPressed: () => context.push(ZaveRoutes.accounts),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The active week's tools: its phase, topic (Change, on this week), what
/// is written and out. The app's live extras in place of the web's set-up
/// stepper and ChatGPT hand-off, which the app does not have.
class _WeekTools extends ConsumerWidget {
  const _WeekTools({
    required this.read,
    required this.week,
    required this.plan,
  });

  final PlannerMonthRead read;
  final MonthWeek week;
  final WeekPlan? plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WeekPlan? p = plan;
    final String? phase = displayPhase(p?.phase);
    final bool thisWeek = week.weekNumber == read.currentWeekNumber;
    final TextStyle muted = LandingType.body(
      13.5,
      height: 1.45,
      color: LandingColors.ink62,
    );

    return Semantics(
      container: true,
      label: 'Week ${week.position + 1}’s tools',
      child: Container(
        padding: const EdgeInsets.only(top: 20),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: LandingColors.hairline)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (phase != null) ...<Widget>[
              Text(
                phase.toUpperCase(),
                style: LandingType.mono(
                  12,
                  em: 0.08,
                  color: LandingColors.ink50,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              'Week ${week.weekNumber}',
              style: LandingType.body(16, weight: FontWeight.w700, height: 1.3),
            ),
            if (p == null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                week.weekNumber >= read.currentWeekNumber
                    ? 'Not written yet. The week is written on Saturday, '
                          'together with its article.'
                    : 'This week had no plan.',
                style: muted,
              ),
            ] else ...<Widget>[
              if (p.topic != null) ...<Widget>[
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        p.topic!,
                        style: LandingType.body(
                          15,
                          height: 1.45,
                          color: LandingColors.ink88,
                        ),
                      ),
                    ),
                    // Changing re-plans only the days not written yet, and
                    // only this week: a past week's days have gone out.
                    if (thisWeek) ...<Widget>[
                      const SizedBox(width: 12),
                      GhostButton(
                        label: 'Change',
                        semanticLabel: 'Change this week’s topic',
                        onPressed: () => _changeTopic(context, ref, p.topic!),
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Text(_stats(p), style: muted),
              const SizedBox(height: 12),
              // The web's week tools: "Set up your week" (this week and
              // later — a past week's days have gone out) and the optional
              // ChatGPT panel. Both are page-tour anchors.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  if (week.weekNumber >= read.currentWeekNumber)
                    TourAnchor(
                      id: 'planner-setup',
                      child: GhostButton(
                        label: 'Set up your week',
                        icon: LandingIcons.sparkle,
                        onPressed: () => context.push(
                          ZaveRoutes.plannerSetupFor(week: week.weekNumber),
                        ),
                      ),
                    ),
                  if (thisWeek)
                    TourAnchor(
                      id: 'planner-chatgpt',
                      child: GhostButton(
                        label: 'Fill this week with ChatGPT (optional)',
                        onPressed: () => showChatGptSheet(context),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _stats(WeekPlan p) {
    final int live = p.liveSlotCount;
    final int written = p.posts
        .where((PlanSlot s) => s.isPublishable && s.hasPost)
        .length;
    final int awaiting = p.awaitingApproval.length;
    return <String>[
      'Published ${p.publishedCount} of $live this week',
      'Written $written of $live',
      if (awaiting > 0) 'Awaiting you $awaiting',
    ].join(' · ');
  }

  Future<void> _changeTopic(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final String? next = await LandingSheet.show<String>(
      context,
      builder: (BuildContext ctx) => _TopicSheet(current: current),
    );
    if (next == null || !context.mounted) return;
    ref.read(plannerWeekProvider.notifier).showCurrent();
    await ref.read(plannerControllerProvider.future);
    final String? failure = await ref
        .read(plannerControllerProvider.notifier)
        .changeTopic(next);
    if (!context.mounted) return;
    ref.invalidate(plannerMonthProvider);
    showLandingToast(
      context,
      failure ?? 'Re-planned. Days you have already written are unchanged.',
    );
  }
}

/// Typing a new topic for the week. The 120-character cap is the server's.
class _TopicSheet extends StatefulWidget {
  const _TopicSheet({required this.current});

  final String current;

  @override
  State<_TopicSheet> createState() => _TopicSheetState();
}

class _TopicSheetState extends State<_TopicSheet> {
  static const int _max = 120;
  late final TextEditingController _topic = TextEditingController(
    text: widget.current,
  );

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String value = _topic.text.trim();
    final bool ready =
        value.isNotEmpty && value != widget.current && value.length <= _max;
    return LandingSheet(
      title: "This week's topic",
      description:
          'The days you have not written yet will be re-planned around this. '
          'Anything already written, approved or published stays as it is.',
      footer: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: GhostButton(
                label: 'Cancel',
                expand: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PrimaryButton(
                label: 'Re-plan',
                expand: true,
                onPressed: ready
                    ? () => Navigator.of(context).pop(value)
                    : null,
              ),
            ),
          ],
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LandingField(
            label: "This week's topic",
            hideLabel: true,
            controller: _topic,
            placeholder: 'What this week is about',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: value.length > _max,
            child: Text(
              '${value.length} / $_max',
              style: LandingType.mono(
                12,
                color: value.length > _max
                    ? LandingColors.xp
                    : LandingColors.ink62,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Other months": the month before, this month (when away), the month after.
class _OtherMonths extends StatelessWidget {
  const _OtherMonths({
    required this.month,
    required this.home,
    required this.hasEarlier,
    required this.onShow,
  });

  final PlannerMonth month;
  final PlannerMonth home;
  final bool hasEarlier;
  final void Function(PlannerMonth m) onShow;

  @override
  Widget build(BuildContext context) {
    final PlannerMonth prev = month.shift(-1);
    final PlannerMonth next = month.shift(1);
    return Semantics(
      container: true,
      label: 'Other months',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          QuietButton(
            label: prev.name,
            icon: MonthGlyphs.chevronLeft,
            onPressed: hasEarlier ? () => onShow(prev) : null,
          ),
          if (month != home)
            QuietButton(label: 'This month', onPressed: () => onShow(home)),
          QuietButton(
            label: next.name,
            trailingIcon: MonthGlyphs.chevronRight,
            onPressed: () => onShow(next),
          ),
        ],
      ),
    );
  }
}

/// A centred state (an error, a month before the journey) as a kit card.
class _StatePanel extends StatelessWidget {
  const _StatePanel({
    required this.title,
    required this.action,
    this.alert = false,
  });

  final String title;
  final Widget action;
  final bool alert;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 80, 16, 0),
    child: Semantics(
      liveRegion: alert,
      child: LandingPanel(
        tone: PanelTone.ink,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          children: <Widget>[
            Text(
              title,
              textAlign: TextAlign.center,
              style: LandingType.display(
                22,
                weight: FontWeight.w800,
                height: 1.2,
                em: -0.02,
              ),
            ),
            const SizedBox(height: 16),
            action,
          ],
        ),
      ),
    ),
  );
}

/// A new user's first plan (the web's PlannerClient `needsFirstPlan`):
/// "Building your content plan…" while it is built, then "Generating your
/// plan…" with Refresh now until the read shows it, or "Couldn't build your
/// plan" with Try again.
class _FirstPlan extends ConsumerStatefulWidget {
  const _FirstPlan({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  ConsumerState<_FirstPlan> createState() => _FirstPlanState();
}

class _FirstPlanState extends ConsumerState<_FirstPlan> {
  /// "This page will update automatically": re-read every 10 s while the
  /// plan is on its way (the web's refetchInterval on a week with no plan).
  /// Gone with the widget once the month shows the plan.
  Timer? _poll;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  void _syncPoll(FirstPlanPhase phase) {
    if (phase == FirstPlanPhase.waiting) {
      _poll ??= Timer.periodic(const Duration(seconds: 10), (_) {
        if (mounted) unawaited(widget.onRefresh());
      });
    } else {
      _poll?.cancel();
      _poll = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Future<void> Function() onRefresh = widget.onRefresh;
    final FirstPlanState first = ref.watch(firstPlanControllerProvider);
    _syncPoll(first.phase);
    if (first.phase == FirstPlanPhase.failed) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 80, 16, 0),
        child: Semantics(
          liveRegion: true,
          child: LandingPanel(
            tone: PanelTone.ink,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Column(
              children: <Widget>[
                Text(
                  'Couldn’t build your plan',
                  textAlign: TextAlign.center,
                  style: LandingType.display(
                    22,
                    weight: FontWeight.w800,
                    height: 1.2,
                    em: -0.02,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  first.message ?? 'Something went wrong.',
                  textAlign: TextAlign.center,
                  style: LandingType.body(
                    15,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Try again',
                  onPressed: () => ref
                      .read(firstPlanControllerProvider.notifier)
                      .ensure(retry: true),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final bool building =
        first.phase == FirstPlanPhase.building ||
        first.phase == FirstPlanPhase.idle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: <Widget>[
              const PlexaMoment(PlexaMomentClip.thinking, width: 160),
              const SizedBox(height: 16),
              Text(
                building
                    ? 'Building your content plan…'
                    : 'Generating your plan…',
                textAlign: TextAlign.center,
                style: LandingType.display(
                  22,
                  weight: FontWeight.w800,
                  height: 1.2,
                  em: -0.02,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                building
                    ? 'Crafting your week’s content plan with AI. This takes '
                          'about 15–20 seconds.'
                    : 'Hang tight — your plan is on its way. This page will '
                          'update automatically.',
                textAlign: TextAlign.center,
                style: LandingType.body(
                  15,
                  height: 1.7,
                  color: LandingColors.ink62,
                ),
              ),
              if (!building) ...<Widget>[
                const SizedBox(height: 16),
                GhostButton(label: 'Refresh now', onPressed: onRefresh),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Loading {Month}…": the heading, the tabs and the first card.
class _MonthSkeleton extends StatelessWidget {
  const _MonthSkeleton({required this.month});

  final PlannerMonth month;

  @override
  Widget build(BuildContext context) => LandingSkeletonGroup(
    label: 'Loading ${month.name}…',
    child: Column(
      children: <Widget>[
        const LandingSkeleton(width: 320, height: 18),
        const SizedBox(height: 20),
        _Row(
          child: Row(
            children: <Widget>[
              for (int i = 0; i < 5; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 6),
                const Expanded(child: LandingSkeleton(height: 52, radius: 16)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: LandingSkeleton(
              width: monthCardWidth(context),
              height: monthCardHeight,
              radius: 32,
            ),
          ),
        ),
      ],
    ),
  );
}
