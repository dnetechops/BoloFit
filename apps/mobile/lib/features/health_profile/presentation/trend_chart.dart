import 'package:material_ui/material_ui.dart';

/// A small line chart: dated points, optional shaded band (a lab's range),
/// optional second line on the same scale (blood pressure's diastolic).
/// No axes: the screen prints the numbers next to it.
class TrendChart extends StatelessWidget {
  const TrendChart({
    required this.points,
    this.points2 = const [],
    this.bandLow,
    this.bandHigh,
    this.height = 120,
    super.key,
  });

  final List<(DateTime, double)> points;
  final List<(DateTime, double)> points2;
  final double? bandLow;
  final double? bandHigh;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _TrendPainter(
          points: points,
          points2: points2,
          line2: scheme.tertiary,
          bandLow: bandLow,
          bandHigh: bandHigh,
          line: scheme.primary,
          band: scheme.primaryContainer.withValues(alpha: 0.5),
          grid: scheme.outlineVariant,
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.points2,
    required this.line2,
    required this.bandLow,
    required this.bandHigh,
    required this.line,
    required this.band,
    required this.grid,
  });

  final List<(DateTime, double)> points;
  final List<(DateTime, double)> points2;
  final Color line2;
  final double? bandLow;
  final double? bandHigh;
  final Color line;
  final Color band;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      Paint()..color = grid,
    );
    if (points.isEmpty) return;

    // Scale to the data. A range edge joins the scale only when it is near the
    // data, so a wide lab range (30–100) doesn't flatten the line.
    final data = [
      for (final p in [...points, ...points2]) p.$2,
    ];
    var lo = data.reduce((a, b) => a < b ? a : b);
    var hi = data.reduce((a, b) => a > b ? a : b);
    final span = (hi - lo) == 0 ? hi.abs() * 0.2 + 1 : hi - lo;
    for (final e in [?bandLow, ?bandHigh]) {
      if (e >= lo - span && e <= hi + span) {
        lo = e < lo ? e : lo;
        hi = e > hi ? e : hi;
      }
    }
    final pad = (hi - lo) == 0 ? (hi.abs() * 0.1 + 1) : (hi - lo) * 0.15;
    lo -= pad;
    hi += pad;

    final t0 = points.first.$1.millisecondsSinceEpoch.toDouble();
    final t1 = points.last.$1.millisecondsSinceEpoch.toDouble();
    const inset = 6.0;
    double x(DateTime t) => t1 == t0
        ? size.width / 2
        : inset +
              (t.millisecondsSinceEpoch - t0) /
                  (t1 - t0) *
                  (size.width - 2 * inset);
    double y(double v) =>
        inset + (hi - v) / (hi - lo) * (size.height - 2 * inset);

    if (bandLow != null || bandHigh != null) {
      final top = y(bandHigh ?? hi).clamp(0.0, size.height);
      final bottom = y(bandLow ?? lo).clamp(0.0, size.height);
      if (bottom > top) {
        canvas.drawRect(
          Rect.fromLTRB(0, top, size.width, bottom),
          Paint()..color = band,
        );
      }
    }

    void series(List<(DateTime, double)> pts, Color color) {
      if (pts.isEmpty) return;
      final path = Path();
      for (var i = 0; i < pts.length; i++) {
        final o = Offset(x(pts[i].$1), y(pts[i].$2));
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round,
      );
      final dot = Paint()..color = color;
      for (final p in pts) {
        canvas.drawCircle(Offset(x(p.$1), y(p.$2)), 3.5, dot);
      }
    }

    series(points2, line2);
    series(points, line);
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.points != points ||
      old.points2 != points2 ||
      old.bandLow != bandLow ||
      old.bandHigh != bandHigh;
}
