import 'package:flutter/material.dart';

import '../core/format.dart';

/// Günlük kayıtlar nokta, 7 günlük ortalama çizgi.
class WeightChart extends StatelessWidget {
  const WeightChart({super.key, required this.days, required this.daily, required this.avg});

  final List<DateTime> days;
  final List<double?> daily, avg;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final has = daily.any((v) => v != null);
    final summary = has
        ? 'Kilo grafiği, ${shortDate(days.first)} ile ${shortDate(days.last)} arası'
        : 'Bu aralıkta kilo kaydı yok';
    return Semantics(
      label: summary,
      child: SizedBox(
        height: 200,
        child: has
            ? CustomPaint(
                size: Size.infinite,
                painter: _Painter(days, daily, avg, s.primary, const Color(0xFFF59E0B), s.onSurfaceVariant, s.outlineVariant),
              )
            : Center(child: Text(summary, style: TextStyle(color: s.onSurfaceVariant))),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.days, this.daily, this.avg, this.dot, this.line, this.label, this.grid);
  final List<DateTime> days;
  final List<double?> daily, avg;
  final Color dot, line, label, grid;

  @override
  void paint(Canvas canvas, Size size) {
    final vals = [...daily, ...avg].whereType<double>();
    var lo = vals.reduce((a, b) => a < b ? a : b).floorToDouble() - 1;
    var hi = vals.reduce((a, b) => a > b ? a : b).ceilToDouble() + 1;
    if (hi - lo < 4) hi = lo + 4;
    const left = 40.0, bottom = 22.0, top = 8.0;
    final w = size.width - left - 8, h = size.height - bottom - top;
    double x(int i) => left + (days.length == 1 ? w / 2 : w * i / (days.length - 1));
    double y(double v) => top + h * (1 - (v - lo) / (hi - lo));

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var k = 0; k <= 2; k++) {
      final v = lo + (hi - lo) * k / 2;
      canvas.drawLine(Offset(left, y(v)), Offset(left + w, y(v)), gridPaint);
      _text(canvas, v.toStringAsFixed(0), Offset(0, y(v) - 8), 36, TextAlign.right);
    }
    _text(canvas, shortDate(days.first), Offset(left, size.height - 16), 60, TextAlign.left);
    _text(canvas, shortDate(days.last), Offset(left + w - 60, size.height - 16), 60, TextAlign.right);

    final path = Path();
    var started = false;
    for (var i = 0; i < avg.length; i++) {
      final v = avg[i];
      if (v == null) continue;
      started ? path.lineTo(x(i), y(v)) : path.moveTo(x(i), y(v));
      started = true;
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    final dotPaint = Paint()..color = dot;
    for (var i = 0; i < daily.length; i++) {
      if (daily[i] != null) canvas.drawCircle(Offset(x(i), y(daily[i]!)), 3.5, dotPaint);
    }
  }

  void _text(Canvas c, String s, Offset at, double width, TextAlign align) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(color: label, fontSize: 12)),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout(minWidth: width, maxWidth: width);
    tp.paint(c, at);
  }

  @override
  bool shouldRepaint(_Painter old) => true;
}
