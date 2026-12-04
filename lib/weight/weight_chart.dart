import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';

const _good = kGood, _bad = kBad;

/// Soldan sağa eskiden yeniye. Kayıtlar çizgiyle birleşir; iyi yöne giden parça yeşil, kötü yöne giden kırmızı.
/// Kesikli çizgi referans (kiloda başlangıç, sınavda hedef); son değer noktanın üstünde yazar.
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.ref,
    required this.refLabel,
    required this.unit,
    required this.lowerIsBetter,
  });

  /// Tarihe göre artan sıralı.
  final List<(DateTime, double)> points;
  final double? ref;
  final String refLabel, unit;
  final bool lowerIsBetter;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final summary = points.isEmpty
        ? 'Bu aralıkta kayıt yok'
        : 'Grafik: ${shortDate(points.first.$1)} ${numText(points.first.$2)} $unit, '
            '${shortDate(points.last.$1)} ${numText(points.last.$2)} $unit';
    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: SizedBox(
        height: 220,
        child: points.isEmpty
            ? Center(child: Text(summary, style: TextStyle(color: s.onSurfaceVariant)))
            : CustomPaint(size: Size.infinite, painter: _Painter(this, s.onSurface, s.onSurfaceVariant, s.outlineVariant)),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.c, this.ink, this.label, this.grid);
  final TrendChart c;
  final Color ink, label, grid;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = c.points;
    final vals = [for (final p in pts) p.$2, if (c.ref != null) c.ref!];
    var lo = vals.reduce((a, b) => a < b ? a : b).floorToDouble() - 1;
    var hi = vals.reduce((a, b) => a > b ? a : b).ceilToDouble() + 1;
    if (hi - lo < 4) hi = lo + 4;
    const left = 52.0, right = 12.0, bottom = 22.0, top = 24.0;
    final w = size.width - left - right, h = size.height - bottom - top;
    final first = pts.first.$1, span = pts.last.$1.difference(first).inHours;
    double x(DateTime d) => left + (span == 0 ? w / 2 : w * d.difference(first).inHours / span);
    double y(double v) => top + h * (1 - (v - lo) / (hi - lo));

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var k = 0; k <= 2; k++) {
      final v = lo + (hi - lo) * k / 2;
      canvas.drawLine(Offset(left, y(v)), Offset(left + w, y(v)), gridPaint);
      _text(canvas, '${numText(v.roundToDouble())} ${c.unit}', Offset(0, y(v) - 8), left - 6, TextAlign.right, label);
    }
    _text(canvas, shortDate(first), Offset(left, size.height - 16), 70, TextAlign.left, label);
    if (span > 0) _text(canvas, shortDate(pts.last.$1), Offset(left + w - 70, size.height - 16), 70, TextAlign.right, label);

    if (c.ref != null) {
      final ry = y(c.ref!);
      for (var px = left; px < left + w; px += 10) {
        canvas.drawLine(Offset(px, ry), Offset(px + 5, ry), Paint()
          ..color = label
          ..strokeWidth = 1.5);
      }
      _text(canvas, '${c.refLabel} ${numText(c.ref!)}', Offset(left + 4, ry - 18), 160, TextAlign.left, label);
    }

    for (var i = 1; i < pts.length; i++) {
      final d = pts[i].$2 - pts[i - 1].$2;
      final better = c.lowerIsBetter ? d < 0 : d > 0;
      canvas.drawLine(
        Offset(x(pts[i - 1].$1), y(pts[i - 1].$2)),
        Offset(x(pts[i].$1), y(pts[i].$2)),
        Paint()
          ..color = d == 0 ? label : (better ? _good : _bad)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final p in pts) {
      canvas.drawCircle(Offset(x(p.$1), y(p.$2)), 4, Paint()..color = ink);
    }
    final last = pts.last;
    _text(canvas, numText(last.$2), Offset(x(last.$1) - 60, y(last.$2) - 22), 70, TextAlign.right, ink, bold: true);
  }

  void _text(Canvas canvas, String s, Offset at, double width, TextAlign align, Color color, {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: 'Nunito', color: color, fontSize: 12, fontWeight: bold ? FontWeight.w800 : null)),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout(minWidth: width, maxWidth: width);
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(_Painter old) => true;
}
