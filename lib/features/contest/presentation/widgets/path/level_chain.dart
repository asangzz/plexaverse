import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PathMetric, Tangent;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../../plexa/presentation/widgets/quiz_plexa.dart';
import '../../../application/contest_controllers.dart';
import '../../../application/contest_home_controllers.dart';
import '../../../application/skip_controllers.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import '../levels_page_words.dart';
import 'chain.dart';
import 'day_chest_tile.dart';
import 'level_glyphs.dart';
import 'node_card.dart';
import 'path_node.dart';

/// The level chain the Landing-style boards draw (LandingMain's Today,
/// LandingLevelsWeek's This week; the web's `LevelChain.tsx`): a 390px lane,
/// centred, of 52px discs joined by curves — solid behind the frontier,
/// dotted ahead — each with its label beside it, the white "Start" bubble
/// and Plexa beside the current level, the lesson chest after the lesson,
/// and on This week a divider over each day and the week trophy at the end.
///
/// ## It scrolls inside the page
///
/// Given a height, the lane scrolls on its own with a fade at its top and
/// foot (Today 8px / 48px; This week 36px / 48px), as the boards draw it;
/// a drag that runs past its end carries on into the page. This week opens
/// on today's divider; either view opens with the current level in sight.
/// Given no height (a test inside a scroll view), it is drawn at full
/// height and the page scrolls.
///
/// ## A level opens its card across the lane
///
/// A tap on a disc opens its card under it (`contestOpenNodeProvider` —
/// one card at a time); a tap anywhere else closes it. A Sunday level whose
/// day has passed opens no card, and pressing it closes any other.
/// The levels page's pull to refresh: the page's own scroll (depth 0), and
/// the level chain's lane scrolling inside it (depth 1), so a pull down
/// with the lane at its top refreshes the page as it does anywhere else on
/// it. A drag that starts with the page scrolled down moves the page first,
/// and that move cancels the pull, as a pull on the page alone does.
bool levelsRefreshPredicate(ScrollNotification n) =>
    n.depth == 0 || (n.depth == 1 && n.metrics.axis == Axis.vertical);

class LevelChain extends ConsumerStatefulWidget {
  const LevelChain({
    required this.days,
    required this.week,
    required this.label,
    this.listLabel,
    this.lesson,
    this.weekReward,
    this.streak,
    super.key,
  });

  /// Today alone (Today), or every day of the week (This week).
  final List<PathDay> days;

  /// This week: dividers, the week's winding and the trophy.
  final bool week;

  /// The lane, to a screen reader: "Today’s levels", "This week’s levels".
  final String label;

  /// Today view: the list's name ("Today’s levels, in order").
  final String? listLabel;

  /// Today's lesson as the quiz read has it, for the current part's ring.
  final LessonProgress? lesson;

  /// The week's bonus (This week only): the trophy at the lane's end.
  final WeekReward? weekReward;

  /// The learner's days in a row, for what a skip costs.
  final int? streak;

  @override
  ConsumerState<LevelChain> createState() => _LevelChainState();
}

class _LevelChainState extends ConsumerState<LevelChain> {
  final ScrollController _scroll = ScrollController();
  final Object _cardRegion = Object();
  final GlobalKey _cardKey = GlobalKey(debugLabel: 'level-card');
  final GlobalKey _currentKey = GlobalKey(debugLabel: 'level-current');

  bool _placed = false;
  bool _followed = false;
  String? _lastCurrent;
  String? _shownCard;
  bool _bounded = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double get _fadeTop => widget.week ? 36 : 8;
  static const double _fadeFoot = 48;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _toggle(PathNode node) {
    // A Sunday level whose day has passed opens nothing; any card closes.
    if (isDayPassed(node)) return _close();
    ref.read(contestOpenNodeProvider.notifier).toggle(node.id);
  }

  void _close() => ref.read(contestOpenNodeProvider.notifier).close();

  Future<void> _skip(PathNode node) async {
    final SkipOutcome? outcome = await ref
        .read(contestSkipActionsProvider.notifier)
        .skip(node.id);
    if (outcome == null || !mounted) return;
    _close();
  }

  void _open(PathNode node) {
    final String? route = contestLevelRoute(node);
    if (route == null) return;
    _close();
    // The Planner is a tab of the shell, not a page over the path.
    if (isContestTabRoute(route)) return context.go(route);
    unawaited(context.push(route));
  }

  /// Opening the view: This week opens on today (its divider under the
  /// fade); either view brings the current level in when it is below.
  void _placeOnce(ChainLayout layout, double view) {
    if (_placed) return;
    _placed = true;
    double top = 0;
    final double? header = layout.todayHeaderTop;
    if (widget.week && header != null) top = math.max(0, header - 58);
    final PlacedEntry? current = layout.current;
    if (current != null && view > 0 && current.cy + 90 > top + view) {
      top = math.max(0, current.cy - 140);
    }
    if (top <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final ScrollPosition p = _scroll.position;
      _scroll.jumpTo(top.clamp(p.minScrollExtent, p.maxScrollExtent));
    });
  }

  /// The current level moved (a skip, a finished level): brought into
  /// view, as far as it takes.
  void _followCurrent(ChainLayout layout, String? current) {
    final bool first = !_followed;
    if (!first && current == _lastCurrent) return;
    _followed = true;
    _lastCurrent = current;
    if (current == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final Duration d = _still
          ? Duration.zero
          : const Duration(milliseconds: 450);
      if (!_bounded) {
        final BuildContext? row = _currentKey.currentContext;
        if (row == null) return;
        unawaited(
          Scrollable.ensureVisible(
            row,
            alignment: 0.5,
            duration: d,
            curve: Curves.easeOutCubic,
          ),
        );
        return;
      }
      // The inner lane placed itself on opening ([_placeOnce]).
      if (first || !_scroll.hasClients) return;
      final PlacedEntry? p = layout.current;
      if (p == null) return;
      final ScrollPosition pos = _scroll.position;
      final double top = p.cy - ChainLane.disc / 2 - (widget.week ? 40 : 8);
      final double bottom = p.cy + ChainLane.disc / 2 + _fadeFoot;
      double? to;
      if (top < pos.pixels) {
        to = top;
      } else if (bottom > pos.pixels + pos.viewportDimension) {
        to = bottom - pos.viewportDimension;
      }
      if (to == null) return;
      final double target = to.clamp(pos.minScrollExtent, pos.maxScrollExtent);
      if (d == Duration.zero) return _scroll.jumpTo(target);
      unawaited(
        _scroll.animateTo(target, duration: d, curve: Curves.easeOutCubic),
      );
    });
  }

  /// An opened card is brought into view, as far as it takes.
  void _showCard(String? openId) {
    if (openId == _shownCard) return;
    _shownCard = openId;
    if (openId == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? card = _cardKey.currentContext;
      if (!mounted || card == null) return;
      unawaited(
        Scrollable.ensureVisible(
          card,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: _still ? Duration.zero : const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  /// A drag that runs past the lane's end carries on into the page, as a
  /// scroll inside a web page does. What the page cannot take — a pull down
  /// with the lane and the page both at the top — goes on up, so the page's
  /// pull to refresh ([levelsRefreshPredicate]) still starts from the lane.
  bool _chainOverscroll(OverscrollNotification n) {
    if (n.depth != 0) return false;
    final ScrollableState? outer = Scrollable.maybeOf(context);
    if (outer == null) return false;
    final ScrollPosition p = outer.position;
    final double to = (p.pixels + n.overscroll).clamp(
      p.minScrollExtent,
      p.maxScrollExtent,
    );
    if (to == p.pixels) return false;
    p.jumpTo(to);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final List<PathDay> days = widget.days;
    final String? current = currentNodeId(days);
    final String? openId = ref.watch(contestOpenNodeProvider);
    final SkipBusy skip = ref.watch(contestSkipActionsProvider);
    final bool cooling = ref.watch(skipCooldownProvider);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double width = c.hasBoundedWidth
            ? math.min(ChainLane.width, c.maxWidth)
            : ChainLane.width;
        final List<ChainGroup> groups = chainGroups(
          days,
          current: current,
          header: widget.week,
          chestOpen: isLessonDone,
        );
        final ChainLayout layout = layoutChain(
          groups,
          week: widget.week,
          width: width,
          trophy: widget.week && days.isNotEmpty
              ? ChainTrophy(widget.weekReward)
              : null,
        );
        _bounded = c.hasBoundedHeight;
        _followCurrent(layout, current);
        _showCard(openId);

        final Widget lane = Align(
          alignment: Alignment.topCenter,
          child: _lane(
            layout: layout,
            width: width,
            openId: openId,
            skip: skip,
            cooling: cooling,
          ),
        );
        final Widget named = Semantics(
          container: true,
          explicitChildNodes: true,
          label: widget.week
              ? widget.label
              : (widget.listLabel ?? widget.label),
          child: lane,
        );
        if (!c.hasBoundedHeight) return named;

        _placeOnce(layout, c.maxHeight);
        final double h = c.maxHeight;
        return NotificationListener<OverscrollNotification>(
          onNotification: _chainOverscroll,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (Rect r) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const <Color>[
                Color(0x00000000),
                Color(0xFF000000),
                Color(0xFF000000),
                Color(0x00000000),
              ],
              stops: <double>[
                0,
                (_fadeTop / h).clamp(0, 0.5),
                (1 - _fadeFoot / h).clamp(0.5, 1),
                1,
              ],
            ).createShader(r),
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(
                context,
              ).copyWith(scrollbars: false, overscroll: false),
              child: SingleChildScrollView(
                controller: _scroll,
                physics: const ClampingScrollPhysics(),
                child: named,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _lane({
    required ChainLayout layout,
    required double width,
    required String? openId,
    required SkipBusy skip,
    required bool cooling,
  }) {
    final List<PathDay> days = widget.days;
    final int todayIndex = days.indexWhere((PathDay d) => d.isToday);
    final LessonProgress? lesson = widget.lesson;
    final List<Widget> discs = <Widget>[];
    Widget? card;

    for (final PlacedEntry p in layout.entries) {
      final ChainEntry e = p.entry;
      final Widget item;
      switch (e) {
        case ChainLevel(:final PathNode node, :final PathDay day):
          final int dayIndex = days.indexOf(day);
          final bool passed = isDayPassed(node);
          final bool open = openId == node.id;
          item = PathNodeButton(
            key: e.current ? _currentKey : ValueKey<String>('level-${node.id}'),
            node: node,
            level: e.level,
            day: day,
            week: widget.week,
            future: todayIndex >= 0 && dayIndex > todayIndex,
            current: e.current,
            progress: e.current && lesson != null
                ? partProgress(
                    node,
                    answered: lesson.answered,
                    total: lesson.total,
                    answeredIndexes: lesson.answeredIndexes,
                  )
                : 0,
            expanded: open,
            side: p.side,
            labelWidth: labelMaxWidth(p, width),
            onPressed: () => _toggle(node),
            // A passed level is outside the card's region: a press on it
            // closes the card, as a press anywhere else does.
            tapRegion: passed ? null : _cardRegion,
          );
          if (open && !passed) {
            card = Padding(
              padding: EdgeInsets.only(
                left: 16,
                top: p.cy + ChainLane.disc / 2 + 14,
              ),
              child: SizedBox(
                width: math.min(358, width - 32),
                child: TapRegion(
                  groupId: _cardRegion,
                  onTapOutside: (_) => _close(),
                  child: Padding(
                    key: _cardKey,
                    // Room under the card so it clears the lane's fade.
                    padding: const EdgeInsets.only(bottom: _fadeFoot),
                    child: NodeCard(
                      node: node,
                      dayName: chainDayName(day),
                      level: e.level,
                      streak: widget.streak,
                      onOpen: () => _open(node),
                      onSkip: () => _skip(node),
                      onClose: _close,
                      skipping: skip.busyNodeId == node.id,
                      skipError: skip.errorFor(node.id),
                      skipHidden: cooling,
                    ),
                  ),
                ),
              ),
            );
          }
        case ChainChest(:final bool open):
          item = ExcludeSemantics(
            child: ChainTile(
              key: ValueKey<String>(e.key),
              glyph: LevelGlyphs.chest,
              lit: open,
              side: p.side,
              labelWidth: labelMaxWidth(p, width, cap: ChainLane.labelCapTile),
              kicker: const <InlineSpan>[TextSpan(text: 'Lesson chest')],
              name: open ? 'Opened with the lesson' : 'Opens with the lesson',
            ),
          );
        case ChainDayChest(:final PathNode node):
          item = DayChestTile(
            key: ValueKey<String>(e.key),
            node: node,
            side: p.side,
            labelWidth: labelMaxWidth(p, width, cap: ChainLane.labelCapTile),
          );
        case ChainTrophy(:final WeekReward? reward):
          final WeekTrophy t = weekTrophy(reward);
          item = Semantics(
            key: const ValueKey<String>('week-trophy'),
            label: trophySpoken(reward),
            excludeSemantics: true,
            child: ChainTile(
              glyph: LevelGlyphs.trophy,
              lit: t.open,
              missed: t.missed,
              side: p.side,
              labelWidth: labelMaxWidth(p, width, cap: ChainLane.labelCapTile),
              kicker: <InlineSpan>[
                TextSpan(
                  text: t.label,
                  style: t.open
                      ? const TextStyle(color: LandingColors.xp)
                      : null,
                ),
              ],
              name: trophyName(reward),
            ),
          );
      }
      discs.add(
        Positioned(
          left: p.cx - ChainLane.disc / 2,
          top: p.cy - ChainLane.disc / 2,
          width: ChainLane.disc,
          height: ChainLane.disc,
          child: item,
        ),
      );
    }

    final PlexaPlace? plexa = layout.plexa;
    return SizedBox(
      width: width,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          SizedBox(width: width, height: layout.height),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _Connectors(layout.solid, layout.dotted),
              ),
            ),
          ),
          if (plexa != null)
            Positioned(
              left: plexa.left,
              top: plexa.top,
              width: plexa.width,
              height: plexa.height,
              child: QuizPlexaStill(QuizMood.inspect, height: plexa.height),
            ),
          for (final PlacedHeader h in layout.headers)
            Positioned(
              left: 16,
              right: 16,
              top: h.top,
              height: ChainLane.headerHeight,
              child: _DayDivider(h.day),
            ),
          ...discs,
          ?card,
        ],
      ),
    );
  }
}

/// A day's divider in the week view: hairlines either side of "Wed · Day
/// 17 · Today", lavender for today.
class _DayDivider extends StatelessWidget {
  const _DayDivider(this.day);

  final PathDay day;

  @override
  Widget build(BuildContext context) {
    const Widget rule = Expanded(
      child: SizedBox(
        height: 1,
        child: ColoredBox(color: LandingColors.hairline),
      ),
    );
    return Semantics(
      header: true,
      label: dividerSpoken(day),
      excludeSemantics: true,
      child: Row(
        children: <Widget>[
          rule,
          const SizedBox(width: 12),
          Text(
            dividerText(day),
            style: LandingType.mono(
              13,
              weight: FontWeight.w500,
              lineHeight: 20,
              color: day.isToday ? LandingColors.lavender : LandingColors.ink55,
            ),
          ),
          const SizedBox(width: 12),
          rule,
        ],
      ),
    );
  }
}

/// The curves between a day's discs: solid behind the frontier, dotted
/// ahead of it.
class _Connectors extends CustomPainter {
  const _Connectors(this.solid, this.dotted);

  final List<ChainCurve> solid;
  final List<ChainCurve> dotted;

  static Path _curve(ChainCurve c) {
    final double ym = (c.from.dy + c.to.dy) / 2;
    return Path()
      ..moveTo(c.from.dx, c.from.dy)
      ..cubicTo(c.from.dx, ym, c.to.dx, ym, c.to.dx, c.to.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x80FFFFFF);
    for (final ChainCurve c in solid) {
      canvas.drawPath(_curve(c), line);
    }
    // Dots every 8px along the curve: a round cap on a near-zero dash.
    final Paint dot = Paint()..color = const Color(0x29FFFFFF);
    for (final ChainCurve c in dotted) {
      for (final PathMetric m in _curve(c).computeMetrics()) {
        for (double d = 0; d <= m.length; d += 8) {
          final Tangent? t = m.getTangentForOffset(d);
          if (t != null) canvas.drawCircle(t.position, 1, dot);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Connectors old) =>
      old.solid != solid || old.dotted != dotted;
}
