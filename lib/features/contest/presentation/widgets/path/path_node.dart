import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import '../levels_page_words.dart';
import 'chain.dart';
import 'level_glyphs.dart';

/// How a disc is drawn (the web's `lookOf`).
enum DiscLook {
  current,
  done,
  locked,
  open,
  pending,
  rejected,
  revoked,
  skipped,
  none,
}

/// The look for [node]: the current level first, then its state.
DiscLook lookOf(PathNode node, {required bool current}) {
  if (current) return DiscLook.current;
  if (isFinished(node.state)) return DiscLook.done;
  return switch (node.state) {
    PathNodeState.pending => DiscLook.pending,
    PathNodeState.rejected => DiscLook.rejected,
    PathNodeState.revoked => DiscLook.revoked,
    PathNodeState.skipped => DiscLook.skipped,
    PathNodeState.unavailable => DiscLook.none,
    PathNodeState.today => DiscLook.open,
    _ => DiscLook.locked,
  };
}

const Color _wrong = Color(0xFFFF9592);
const Color _icon36 = Color(0x5CFFFFFF);
const Color _doneFill = Color(0x14FFFFFF);
const Color _doneLine = Color(0xBFFFFFFF);

/// One disc's border, fill and icon colour (the web's `DISC`).
({Color? line, double width, bool dashed, Color fill, Color icon}) _discOf(
  DiscLook look,
) => switch (look) {
  DiscLook.current => (
    line: null,
    width: 0,
    dashed: false,
    fill: LandingColors.black,
    icon: LandingColors.lavenderInk,
  ),
  DiscLook.done => (
    line: _doneLine,
    width: 1.5,
    dashed: false,
    fill: _doneFill,
    icon: LandingColors.white,
  ),
  DiscLook.locked => (
    line: LandingColors.glassLine,
    width: 1,
    dashed: false,
    fill: LandingColors.glass,
    icon: _icon36,
  ),
  DiscLook.open => (
    line: const Color(0x99B8B0FF),
    width: 1.5,
    dashed: false,
    fill: LandingColors.glass,
    icon: LandingColors.ink88,
  ),
  DiscLook.pending => (
    line: const Color(0xD9FFD166),
    width: 1.5,
    dashed: false,
    fill: LandingColors.glass,
    icon: LandingColors.xp,
  ),
  DiscLook.rejected => (
    line: const Color(0xE6FF9592),
    width: 1.5,
    dashed: false,
    fill: LandingColors.glass,
    icon: _wrong,
  ),
  DiscLook.revoked => (
    line: const Color(0x80FF9592),
    width: 1,
    dashed: false,
    fill: LandingColors.glass,
    icon: _icon36,
  ),
  DiscLook.skipped => (
    line: const Color(0xBFB8B0FF),
    width: 1.5,
    dashed: true,
    fill: LandingColors.glass,
    icon: LandingColors.ink62,
  ),
  DiscLook.none => (
    line: const Color(0x4DFFFFFF),
    width: 1,
    dashed: true,
    fill: LandingColors.glass,
    icon: _icon36,
  ),
};

/// One level on the chain: the 52px disc the Landing-style boards draw, its
/// label beside it (on the side the chain swings away from), the white
/// "Start" bubble over the current one and its lavender ring. The web's
/// `LevelChain.tsx` `ChainNode`.
///
/// ## What the look says
///
/// Current: the lavender disc with its glow. Done: a white ring and a check.
/// Open: a lavender ring. Locked: glass. Waiting for review: an amber ring and
/// dot; sent back: red. Skipped (still open today): a dashed lavender ring and
/// a lavender dot. Colour is never the only signal — the kicker says the state
/// in words, and the disc's name says it to a screen reader.
///
/// ## Nothing moves on its own
///
/// No pulse and no idle bob: infinite ambient animations were the root cause
/// of the jank fixed in July 2026, and a path of forty discs is the last
/// place to bring one back.
class PathNodeButton extends StatelessWidget {
  const PathNodeButton({
    required this.node,
    required this.level,
    required this.onPressed,
    this.day,
    this.week = false,
    this.future = false,
    this.current = false,
    this.progress = 0,
    this.expanded = false,
    this.side = LabelSide.right,
    this.labelWidth = ChainLane.labelCapLevel,
    this.tapRegion,
    super.key,
  });

  final PathNode node;

  /// The [TapRegion] group its presses belong to (the open card's), so a
  /// press on its disc, label or bubble is not a press outside the card.
  final Object? tapRegion;

  /// Its number in the day — Level 1, Level 2 …
  final int level;

  /// Its day: the week view's spoken names start with it.
  final PathDay? day;

  /// Drawn in the week view.
  final bool week;

  /// On a day after today.
  final bool future;

  final VoidCallback onPressed;

  /// The level the Start bubble sits on.
  final bool current;

  /// 0–1, drawn on the current lesson part's ring.
  final double progress;

  /// Its card is open.
  final bool expanded;

  /// Which side its label sits on.
  final LabelSide side;

  /// The label's widest.
  final double labelWidth;

  /// A Sunday level whose post day has passed: no card.
  bool get disabled => isDayPassed(node);

  /// "Wed, day 17: Level 2, Add Wednesday’s image, locked. Unlocks after
  /// Write Wednesday’s post".
  String get semanticsLabel => levelAriaLabel(
    node,
    level,
    day: day,
    current: current,
    future: future,
    week: week,
  );

  @override
  Widget build(BuildContext context) {
    final DiscLook look = lookOf(node, current: current);
    final ({Color? line, double width, bool dashed, Color fill, Color icon})
    disc = _discOf(look);
    final ({String level, String? xp, String? state}) k = kickerParts(
      node,
      level,
    );
    final bool earned = isFinished(node.state);
    final ChainLabelTone tone = switch (look) {
      DiscLook.current => ChainLabelTone.current,
      DiscLook.done => ChainLabelTone.done,
      DiscLook.open => ChainLabelTone.open,
      _ => ChainLabelTone.quiet,
    };

    final Widget face = Container(
      width: ChainLane.disc,
      height: ChainLane.disc,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Glass over black, so the connector never shows through a disc.
        color: look == DiscLook.current
            ? null
            : Color.alphaBlend(disc.fill, LandingColors.black),
        gradient: look == DiscLook.current ? LandingSurfaces.lavender : null,
        boxShadow: look == DiscLook.current
            ? LandingSurfaces.lavenderGlow
            : null,
      ),
      foregroundDecoration: disc.line == null || disc.dashed
          ? null
          : BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: disc.line!, width: disc.width),
            ),
      child: LandingIcon(
        look == DiscLook.done ? LevelGlyphs.check : levelGlyph(node),
        size: 22,
        color: disc.icon,
      ),
    );

    final bool off = disabled;
    // Every part a learner can see is part of the button, as on the web
    // (the label and the bubble sit inside `LevelChain.tsx`'s <button>): the
    // disc, the Start bubble and the label each take the press. A passed
    // level opens no card, but pressing it still closes any other.
    Widget press(Widget child) {
      final Widget detector = GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: child,
      );
      final Object? group = tapRegion;
      return group == null
          ? detector
          : TapRegion(groupId: group, child: detector);
    }

    return _SpillSemantics(
      properties: SemanticsProperties(
        button: true,
        enabled: !off,
        expanded: off ? null : expanded,
        label: semanticsLabel,
        onTap: off ? null : onPressed,
      ),
      child: _SpillStack(
        children: <Widget>[
          if (current)
            Positioned(
              left: -8,
              top: -8,
              child: IgnorePointer(
                child: CustomPaint(
                  size: const Size(68, 68),
                  painter: _CurrentRing(
                    node.kind == PathNodeKind.lesson ? progress : 0,
                  ),
                ),
              ),
            ),
          press(
            SizedBox(
              width: ChainLane.disc,
              height: ChainLane.disc,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  face,
                  if (disc.dashed && disc.line != null)
                    CustomPaint(
                      size: const Size(ChainLane.disc, ChainLane.disc),
                      painter: _DashedCircle(disc.line!, disc.width),
                    ),
                  if (node.state == PathNodeState.skipped)
                    const Positioned(
                      right: -4,
                      top: -4,
                      child: _Badge(LandingColors.lavender),
                    ),
                  if (node.state == PathNodeState.pending)
                    const Positioned(
                      right: -4,
                      top: -4,
                      child: _Badge(LandingColors.xp),
                    ),
                ],
              ),
            ),
          ),
          if (current)
            Positioned(
              left: -100,
              right: -100,
              bottom: ChainLane.disc + 10,
              child: Center(
                child: press(_StartBubble(node.started ? 'Continue' : 'Start')),
              ),
            ),
          _placeLabel(
            side: side,
            child: press(
              ChainLabel(
                width: labelWidth,
                side: side,
                tone: tone,
                name: levelName(node),
                kicker: <InlineSpan>[
                  TextSpan(text: k.level),
                  if (k.xp case final String xp) ...<InlineSpan>[
                    const TextSpan(text: ' · '),
                    TextSpan(
                      text: xp,
                      style: earned
                          ? const TextStyle(color: LandingColors.xp)
                          : null,
                    ),
                  ],
                  if (k.state case final String s) TextSpan(text: ' · $s'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hit-tests its children wherever they are drawn, not only inside its own
/// box: a level's label and Start bubble are drawn outside its 52px disc
/// (`Clip.none`), and a plain box drops a press there before its children
/// see it. Its own empty area still takes nothing.
mixin _HitsWhereDrawn on RenderBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (hitTestChildren(result, position: position) ||
        (size.contains(position) && hitTestSelf(position))) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }
}

/// [Semantics] whose children take presses outside its box.
class _SpillSemantics extends Semantics {
  const _SpillSemantics({required super.properties, super.child})
    : super.fromProperties(excludeSemantics: true);

  @override
  RenderSemanticsAnnotations createRenderObject(BuildContext context) =>
      _RenderSpillSemantics(
        properties: properties,
        container: container,
        explicitChildNodes: explicitChildNodes,
        excludeSemantics: excludeSemantics,
        blockUserActions: blockUserActions,
        localeForSubtree: localeForSubtree,
        textDirection: Directionality.maybeOf(context),
      );
}

class _RenderSpillSemantics extends RenderSemanticsAnnotations
    with _HitsWhereDrawn {
  _RenderSpillSemantics({
    required super.properties,
    super.container,
    super.explicitChildNodes,
    super.excludeSemantics,
    super.blockUserActions,
    super.localeForSubtree,
    super.textDirection,
  });
}

/// A [Stack] drawn with `Clip.none` whose children take presses wherever
/// they are drawn.
class _SpillStack extends Stack {
  const _SpillStack({super.children}) : super(clipBehavior: Clip.none);

  @override
  RenderStack createRenderObject(BuildContext context) => _RenderSpillStack(
    alignment: alignment,
    textDirection: textDirection ?? Directionality.maybeOf(context),
    fit: fit,
    clipBehavior: clipBehavior,
  );
}

class _RenderSpillStack extends RenderStack with _HitsWhereDrawn {
  _RenderSpillStack({
    super.alignment,
    super.textDirection,
    super.fit,
    super.clipBehavior,
  });
}

/// A label placed beside a 52px tile or disc, centred on it vertically.
Widget _placeLabel({required LabelSide side, required Widget child}) =>
    side == LabelSide.right
    ? Positioned(
        left: ChainLane.labelOffset,
        top: -100,
        bottom: -100,
        child: Align(alignment: Alignment.centerLeft, child: child),
      )
    : Positioned(
        right: ChainLane.labelOffset,
        top: -100,
        bottom: -100,
        child: Align(alignment: Alignment.centerRight, child: child),
      );

/// How loudly a label speaks: the current level, a done one, an open one,
/// or the rest.
enum ChainLabelTone { current, done, open, quiet }

/// A level's label: the mono kicker over the name (the web's `Label`).
/// Decorative — the disc's own name says it all to a screen reader.
class ChainLabel extends StatelessWidget {
  const ChainLabel({
    required this.width,
    required this.side,
    required this.kicker,
    required this.name,
    this.tone = ChainLabelTone.quiet,
    super.key,
  });

  /// A tile's label (the lesson chest, the week trophy): done or quiet.
  const ChainLabel.tile({
    required this.width,
    required this.side,
    required this.kicker,
    required this.name,
    required bool lit,
    super.key,
  }) : tone = lit ? ChainLabelTone.done : ChainLabelTone.quiet;

  final double width;
  final LabelSide side;
  final List<InlineSpan> kicker;
  final String name;
  final ChainLabelTone tone;

  @override
  Widget build(BuildContext context) {
    final TextAlign align = side == LabelSide.right
        ? TextAlign.left
        : TextAlign.right;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: side == LabelSide.right
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
          children: <Widget>[
            Text.rich(
              TextSpan(children: kicker),
              textAlign: align,
              style: LandingType.mono(
                12,
                lineHeight: 16,
                color: tone == ChainLabelTone.current
                    ? LandingColors.lavender
                    : LandingColors.ink50,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              name,
              textAlign: align,
              style: LandingType.body(
                14,
                lineHeight: 18,
                weight: switch (tone) {
                  ChainLabelTone.current ||
                  ChainLabelTone.open => FontWeight.w600,
                  _ => FontWeight.w500,
                },
                color: switch (tone) {
                  ChainLabelTone.current => LandingColors.white,
                  ChainLabelTone.open => LandingColors.ink88,
                  ChainLabelTone.done => LandingColors.ink62,
                  ChainLabelTone.quiet => LandingColors.ink50,
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A square glass tile on the chain: the lesson chest and the week trophy
/// (the web's `Tile`), with its label.
class ChainTile extends StatelessWidget {
  const ChainTile({
    required this.glyph,
    required this.lit,
    required this.side,
    required this.labelWidth,
    required this.kicker,
    required this.name,
    this.missed = false,
    super.key,
  });

  final LandingGlyph glyph;
  final bool lit;
  final bool missed;
  final LabelSide side;
  final double labelWidth;
  final List<InlineSpan> kicker;
  final String name;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ChainLane.disc,
      height: ChainLane.disc,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Container(
            width: ChainLane.disc,
            height: ChainLane.disc,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                lit ? _doneFill : LandingColors.glass,
                LandingColors.black,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: lit ? _doneLine : LandingColors.glassLine,
                width: lit ? 1.5 : 1,
              ),
            ),
            child: LandingIcon(
              glyph,
              size: 22,
              color: lit
                  ? LandingColors.xp
                  : missed
                  ? _icon36
                  : LandingColors.ink62,
            ),
          ),
          _placeLabel(
            side: side,
            child: ChainLabel.tile(
              width: labelWidth,
              side: side,
              lit: lit,
              kicker: kicker,
              name: name,
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 14,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: LandingColors.black, width: 2),
    ),
  );
}

/// The white "Start" bubble over the current disc, with its tail.
class _StartBubble extends StatelessWidget {
  const _StartBubble(this.word);

  final String word;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LandingColors.white,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              word,
              maxLines: 1,
              softWrap: false,
              style: LandingType.body(
                14,
                weight: FontWeight.w700,
                height: 1,
                color: LandingColors.lavenderInk,
              ),
            ),
          ),
          CustomPaint(size: const Size(10, 6), painter: _Tail()),
        ],
      ),
    );
  }
}

class _Tail extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close(),
      Paint()..color = LandingColors.white,
    );
  }

  @override
  bool shouldRepaint(_Tail oldDelegate) => false;
}

/// The lavender ring round the current disc — with the lesson part's
/// progress drawn on it once it has begun.
class _CurrentRing extends CustomPainter {
  const _CurrentRing(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final double p = progress.clamp(0, 1).toDouble();
    final Offset c = size.center(Offset.zero);
    const double r = 33;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = LandingColors.lavender.withValues(alpha: p > 0 ? 0.35 : 1),
    );
    if (p > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * p,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..color = LandingColors.lavender,
      );
    }
  }

  @override
  bool shouldRepaint(_CurrentRing oldDelegate) =>
      oldDelegate.progress != progress;
}

/// A dashed ring (skipped, and nothing to do today).
class _DashedCircle extends CustomPainter {
  const _DashedCircle(this.color, this.width);

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.width / 2 - width / 2;
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    const int dashes = 24;
    const double sweep = 2 * math.pi / dashes;
    for (int i = 0; i < dashes; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        i * sweep,
        sweep * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCircle oldDelegate) =>
      oldDelegate.color != color || oldDelegate.width != width;
}
