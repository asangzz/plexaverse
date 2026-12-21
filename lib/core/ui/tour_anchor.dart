import 'package:flutter/widgets.dart';

/// Marks what a page tour points at — the web's `data-tour="…"` attribute.
///
/// Several screens draw the same anchor twice (a preloaded dock branch keeps
/// its page built while another is on screen), so [TourAnchor.locate]
/// returns the first PAINTED one: attached, laid out, at least 4 px, inside
/// the screen's width and in a subtree whose tickers run (an offstage branch
/// has them off).
class TourAnchor extends StatefulWidget {
  const TourAnchor({required this.id, required this.child, super.key});

  final String id;
  final Widget child;

  static final Map<String, List<GlobalKey>> _live = <String, List<GlobalKey>>{};

  /// The first painted anchor of [ids], tried in order, or null.
  static TourAnchorHit? locate(List<String> ids) {
    for (final String id in ids) {
      for (final GlobalKey key in _live[id] ?? const <GlobalKey>[]) {
        final BuildContext? context = key.currentContext;
        if (context == null || !TickerMode.valuesOf(context).enabled) continue;
        final RenderObject? box = context.findRenderObject();
        if (box is! RenderBox || !box.attached || !box.hasSize) continue;
        if (box.size.width < 4 || box.size.height < 4) continue;
        final Offset at = box.localToGlobal(Offset.zero);
        final double screenWidth = MediaQuery.sizeOf(context).width;
        if (at.dx + box.size.width <= 0 || at.dx >= screenWidth) continue;
        return TourAnchorHit(context, at & box.size);
      }
    }
    return null;
  }

  @override
  State<TourAnchor> createState() => _TourAnchorState();
}

class TourAnchorHit {
  const TourAnchorHit(this.context, this.rect);

  final BuildContext context;
  final Rect rect;
}

class _TourAnchorState extends State<TourAnchor> {
  final GlobalKey _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    TourAnchor._live.putIfAbsent(widget.id, () => <GlobalKey>[]).add(_key);
  }

  @override
  void didUpdateWidget(TourAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      TourAnchor._live[oldWidget.id]?.remove(_key);
      TourAnchor._live.putIfAbsent(widget.id, () => <GlobalKey>[]).add(_key);
    }
  }

  @override
  void dispose() {
    TourAnchor._live[widget.id]?.remove(_key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: widget.child);
}
