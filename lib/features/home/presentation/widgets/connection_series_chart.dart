import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/connection_summary.dart';

/// The connection series, spaced by TIME — the roadmap card's graph (the
/// LandingRoadmap board, the web's `ConnectionSeriesChart`).
///
/// A 400 × 132 drawing at the card's full width, keeping its shape: a sky
/// line over a sky wash that fades to nothing, a small sky dot on every
/// reading and a larger white one on the latest. Points are placed by when
/// they were measured, with straight segments between real readings; nothing
/// with fewer than two. One accessible name for the whole chart.
class ConnectionSeriesChart extends StatelessWidget {
  const ConnectionSeriesChart({required this.readings, super.key});

  /// Any order; the readings the user typed.
  final List<ConnectionReading> readings;

  @override
  Widget build(BuildContext context) {
    final List<({DateTime at, double value})> points = connectionSeries(
      readings,
    );
    if (points.length < 2) return const SizedBox.shrink();
    return Semantics(
      container: true,
      image: true,
      label: connectionSeriesLabel(points),
      child: ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: _width / _height,
          child: CustomPaint(painter: _SeriesPainter(points)),
        ),
      ),
    );
  }
}

/// The web's drawing box and padding.
const double _width = 400;
const double _height = 132;
const double _padX = 14;
const double _padY = 20;

/// The readings as dated points, oldest first. A reading whose date does not
/// parse is dropped, as the server drops it.
List<({DateTime at, double value})> connectionSeries(
  List<ConnectionReading> readings,
) =>
    <({DateTime at, double value})>[
      for (final ConnectionReading r in readings)
        if (DateTime.tryParse(r.measuredAt) case final DateTime at)
          (at: at, value: r.count.toDouble()),
    ]..sort(
      (({DateTime at, double value}) a, ({DateTime at, double value}) b) =>
          a.at.compareTo(b.at),
    );

/// "Connections over time: 3,900 to 4,103" — the first and the latest.
String connectionSeriesLabel(List<({DateTime at, double value})> points) {
  final NumberFormat grouped = NumberFormat.decimalPattern('en_US');
  return 'Connections over time: ${grouped.format(points.first.value.round())} '
      'to ${grouped.format(points.last.value.round())}';
}

/// The web's `seriesPoints`, in the 400 × 132 box: x by time (evenly when
/// every reading shares one instant), y by count (the middle when every
/// count is the same).
List<Offset> _place(List<({DateTime at, double value})> series) {
  final int t0 = series.first.at.millisecondsSinceEpoch;
  final int t1 = series.last.at.millisecondsSinceEpoch;
  final int span = (t1 - t0).abs() < 1 ? 0 : t1 - t0;
  double lo = series.first.value;
  double hi = series.first.value;
  for (final ({DateTime at, double value}) p in series) {
    if (p.value < lo) lo = p.value;
    if (p.value > hi) hi = p.value;
  }
  final double range = (hi - lo).abs() < 1 ? 0 : hi - lo;
  const double innerW = _width - _padX * 2;
  const double innerH = _height - _padY * 2;
  return <Offset>[
    for (int i = 0; i < series.length; i++)
      Offset(
        span == 0
            ? _padX + innerW * (i / (series.length - 1))
            : _padX +
                  innerW * ((series[i].at.millisecondsSinceEpoch - t0) / span),
        range == 0
            ? _height / 2
            : _padY + innerH * (1 - (series[i].value - lo) / range),
      ),
  ];
}

class _SeriesPainter extends CustomPainter {
  _SeriesPainter(this.series);

  final List<({DateTime at, double value})> series;

  @override
  void paint(Canvas canvas, Size size) {
    final double k = size.width / _width;
    final List<Offset> pts = <Offset>[
      for (final Offset p in _place(series)) p * k,
    ];
    final double bottom = _height * k;

    final Path line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final Offset p in pts.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final Path fill = Path.from(line)
      ..lineTo(pts.last.dx, bottom)
      ..lineTo(pts.first.dx, bottom)
      ..close();

    // The wash runs over the fill's own box, top to bottom (SVG's
    // objectBoundingBox), from 22% sky to none.
    final Rect box = fill.getBounds();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            LandingColors.sky.withValues(alpha: 0.22),
            LandingColors.sky.withValues(alpha: 0),
          ],
        ).createShader(box),
    );
    // 2px whatever the scale (`vector-effect: non-scaling-stroke`).
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = LandingColors.sky,
    );
    for (int i = 0; i < pts.length; i++) {
      final bool latest = i == pts.length - 1;
      canvas.drawCircle(
        pts[i],
        (latest ? 5 : 3) * k,
        Paint()..color = latest ? LandingColors.white : LandingColors.sky,
      );
    }
  }

  @override
  bool shouldRepaint(_SeriesPainter old) => old.series != series;
}
