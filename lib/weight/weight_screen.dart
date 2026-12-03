import 'package:flutter/material.dart';

import '../core/clock.dart';
import '../core/format.dart';
import 'weight_chart.dart';
import 'weight_hero.dart';
import 'weight_store.dart';

class WeightScreen extends StatefulWidget {
  const WeightScreen({super.key, required this.store});
  final WeightStore store;

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  int _range = 30;

  DateTime get _today {
    final n = nowTr();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.store, builder: _build);

  Widget _build(BuildContext context, Widget? _) {
    final theme = Theme.of(context);
    final kg = widget.store.latest() ?? startKg;
    final avg = widget.store.avg7(_today);
    final b = bmi(kg);
    final all = widget.store.all();
    final history = widget.store.entries();
    final days = [for (var i = _range - 1; i >= 0; i--) DateTime(_today.year, _today.month, _today.day - i)];

    Widget stat(String label, String value) => Expanded(
          child: Column(children: [
            Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ]),
        );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          WeightHero(store: widget.store),
          const SizedBox(height: 16),
          Row(children: [
            stat('VKİ · ${bmiClass(b)}', b.toStringAsFixed(1)),
            stat('7 günlük ort.', avg == null ? '—' : kgText(avg)),
            stat('Hedef (normal)', '${kgText(normalMaxKg)} kg'),
          ]),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: Text('Grafik', style: theme.textTheme.titleMedium)),
            SegmentedButton<int>(
              segments: const [ButtonSegment(value: 30, label: Text('30 gün')), ButtonSegment(value: 90, label: Text('90 gün'))],
              selected: {_range},
              onSelectionChanged: (s) => setState(() => _range = s.first),
            ),
          ]),
          const SizedBox(height: 12),
          WeightChart(
            days: days,
            daily: [for (final d in days) all[dateKey(d)]],
            avg: [for (final d in days) all[dateKey(d)] == null ? null : widget.store.avg7(d)],
          ),
          const SizedBox(height: 8),
          Text('Nokta: günlük tartı · Çizgi: 7 günlük ortalama',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 24),
          Text('Günlük kayıt', style: theme.textTheme.titleMedium),
          if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('Henüz kayıt yok. İlk tartını gir!', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
            ),
          for (var i = history.length - 1; i >= 0; i--) _HistoryRow(entry: history[i], prev: i == 0 ? startKg : history[i - 1].value),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.prev});
  final MapEntry<String, double> entry;
  final double prev;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diff = entry.value - prev;
    final up = diff > 0;
    final color = diff == 0 ? theme.colorScheme.onSurfaceVariant : (up ? const Color(0xFFDC2626) : const Color(0xFF059669));
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(longDate(DateTime.parse(entry.key))),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(diff == 0 ? '±0' : '${up ? '+' : '−'}${kgText(diff.abs())}',
            style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        const SizedBox(width: 16),
        Text('${kgText(entry.value)} kg',
            style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }
}
