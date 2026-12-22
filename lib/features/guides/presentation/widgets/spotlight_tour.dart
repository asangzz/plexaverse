import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/page_tour_controller.dart';
import '../../domain/page_tours.dart';
import '../../../../core/ui/tour_anchor.dart';

/// How long a step waits for its anchor to be painted before it is skipped.
const Duration kTourAnchorTimeout = Duration(milliseconds: 1500);

/// The page tour on screen: the page dimmed, a white ring on the step's
/// target, and the kit's night card — "1 of 3 · <label>", Skip tour, the
/// title and line, a dot per step, Back and a white Next / Done. The web's
/// `SpotlightTour`.
///
/// A tap on the dim does nothing (it used to skip ahead on the web, which
/// lost the step a stray tap landed on); Esc or Skip tour closes. On a phone
/// the card docks at the bottom, or at the top when the target is in the
/// lower half; on a wide screen it sits beside the target.
class SpotlightTour extends ConsumerStatefulWidget {
  const SpotlightTour({super.key});

  @override
  ConsumerState<SpotlightTour> createState() => _SpotlightTourState();
}

class _SpotlightTourState extends ConsumerState<SpotlightTour> {
  final ValueNotifier<Rect?> _target = ValueNotifier<Rect?>(null);
  Timer? _poll;
  String? _locating;

  @override
  void dispose() {
    _poll?.cancel();
    _target.dispose();
    super.dispose();
  }

  /// Finds the step's anchor: re-measured every 150 ms while it stays on
  /// screen (the page scrolls, data lands); skipped after
  /// [kTourAnchorTimeout] if it is never painted.
  void _locate(ActiveTour active) {
    final String id = '${active.tour.key}#${active.index}';
    if (_locating == id) return;
    _locating = id;
    _poll?.cancel();
    final List<String> anchors = active.step.anchors;
    if (anchors.isEmpty) {
      _target.value = null;
      return;
    }
    const Duration every = Duration(milliseconds: 150);
    // Counted in ticks, not wall time, so the wait is the timer's own.
    final int giveUpAfter =
        kTourAnchorTimeout.inMilliseconds ~/ every.inMilliseconds;
    int tries = 0;
    bool scrolled = false;
    void tick(Timer? _) {
      if (!mounted) return;
      final TourAnchorHit? hit = TourAnchor.locate(anchors);
      if (hit == null) {
        if (_target.value == null && ++tries > giveUpAfter) {
          _poll?.cancel();
          ref.read(activeTourProvider.notifier).next();
        }
        return;
      }
      final double height = MediaQuery.sizeOf(context).height;
      if (!scrolled && (hit.rect.top < 0 || hit.rect.bottom > height)) {
        scrolled = true;
        unawaited(
          Scrollable.ensureVisible(
            hit.context,
            alignment: 0.5,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 300),
          ),
        );
      }
      if (_target.value != hit.rect) _target.value = hit.rect;
    }

    _target.value = null;
    _poll = Timer.periodic(every, tick);
    tick(null);
  }

  @override
  Widget build(BuildContext context) {
    final ActiveTour? active = ref.watch(activeTourProvider);
    if (active == null) return const SizedBox.shrink();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _locate(active);
    });
    final ActiveTourController tour = ref.read(activeTourProvider.notifier);
    final int total = active.tour.steps.length;

    // Its own Material: the tour is drawn in the root overlay, above every
    // Scaffold, and text with no Material above it takes Flutter's
    // yellow-underlined fallback style (22 Dec 2026).
    return Material(
      type: MaterialType.transparency,
      child: Focus(
        autofocus: true,
        onKeyEvent: (FocusNode node, KeyEvent e) {
          if (e is! KeyDownEvent) return KeyEventResult.ignored;
          if (e.logicalKey == LogicalKeyboardKey.escape) {
            tour.finish();
          } else if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
            tour.next();
          } else if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
            tour.back();
          } else {
            return KeyEventResult.ignored;
          }
          return KeyEventResult.handled;
        },
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label:
              '${active.tour.label} tour, step ${active.index + 1} of $total',
          child: ValueListenableBuilder<Rect?>(
            valueListenable: _target,
            builder: (BuildContext context, Rect? target, Widget? _) {
              return LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  final Size screen = box.biggest;
                  final Rect? hole = target?.inflate(8);
                  return Stack(
                    children: <Widget>[
                      // The click blocker: a tap on the dim does nothing.
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {},
                          child: ExcludeSemantics(
                            child: CustomPaint(painter: _Dim(hole)),
                          ),
                        ),
                      ),
                      if (hole != null)
                        Positioned.fromRect(
                          rect: hole,
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: LandingColors.white,
                                  width: 2,
                                ),
                                boxShadow: const <BoxShadow>[
                                  BoxShadow(
                                    color: Color(0x47B8B0FF),
                                    blurRadius: 40,
                                    spreadRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      // While an anchored step is still looking for its
                      // target the card waits, so a step that is then skipped
                      // never flashes up.
                      if (hole != null || active.step.anchors.isEmpty)
                        _place(
                          context,
                          screen,
                          hole,
                          _TourCard(active: active, tour: tour),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  /// Phone: docked at the bottom, or the top when the target is low. Wide:
  /// 360 wide, beside (below, else above) the target; centred with none.
  Widget _place(BuildContext context, Size screen, Rect? hole, Widget card) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    const double margin = 12;
    if (screen.width < 768) {
      final bool top = hole != null && hole.center.dy > screen.height / 2;
      return Positioned(
        left: margin,
        right: margin,
        top: top ? safe.top + margin : null,
        bottom: top ? null : safe.bottom + margin,
        child: card,
      );
    }
    const double width = 360;
    if (hole == null) {
      return Positioned.fill(
        child: Center(
          child: SizedBox(width: width, child: card),
        ),
      );
    }
    final double left = (hole.center.dx - width / 2).clamp(
      margin,
      screen.width - width - margin,
    );
    final bool below = hole.bottom + 16 + 220 < screen.height;
    return Positioned(
      left: left,
      width: width,
      top: below ? hole.bottom + 16 : null,
      bottom: below ? null : screen.height - hole.top + 16,
      child: card,
    );
  }
}

class _Dim extends CustomPainter {
  const _Dim(this.hole);

  final Rect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (hole != null) {
      path.addRRect(RRect.fromRectAndRadius(hole!, const Radius.circular(20)));
    }
    canvas.drawPath(path, Paint()..color = const Color(0xBD000000));
  }

  @override
  bool shouldRepaint(_Dim old) => old.hole != hole;
}

class _TourCard extends StatelessWidget {
  const _TourCard({required this.active, required this.tour});

  final ActiveTour active;
  final ActiveTourController tour;

  @override
  Widget build(BuildContext context) {
    final int total = active.tour.steps.length;
    final TourStep step = active.step;
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
      child: LandingPanel(
        key: ValueKey<String>('${active.tour.key}-${active.index}'),
        radius: 28,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${active.index + 1} of $total · ${active.tour.label}',
                      style: LandingType.mono(13, color: LandingColors.ink55),
                    ),
                  ),
                  if (!active.isLast)
                    Semantics(
                      button: true,
                      excludeSemantics: true,
                      label: 'Skip tour',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: tour.finish,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                'Skip tour',
                                style:
                                    LandingType.body(
                                      14,
                                      weight: FontWeight.w600,
                                      color: LandingColors.ink88,
                                    ).copyWith(
                                      decoration: TextDecoration.underline,
                                      decorationColor: const Color(0x4DFFFFFF),
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                step.title,
                style: LandingType.display(22, weight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              step.body,
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                for (int i = 0; i < total; i++)
                  Semantics(
                    button: true,
                    selected: i == active.index,
                    label: 'Go to step ${i + 1}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => tour.goTo(i),
                      child: SizedBox(
                        height: 44,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Center(
                            child: AnimatedContainer(
                              duration: reduce
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                              width: i == active.index ? 20 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: i == active.index
                                    ? LandingColors.white
                                    : const Color(0x4DFFFFFF),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                if (active.index > 0) ...<Widget>[
                  GhostButton(label: 'Back', onPressed: tour.back),
                  const SizedBox(width: 8),
                ],
                PrimaryButton(
                  label: active.isLast ? 'Done' : 'Next',
                  onPressed: tour.next,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
