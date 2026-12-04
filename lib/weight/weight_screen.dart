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

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.store, builder: _build);

  Widget _build(BuildContext context, Widget? _) {
    final theme = Theme.of(context);
    final kg = widget.store.latest() ?? startKg;
    final avg = widget.store.avg7(todayTr());
    final b = bmi(kg);
    final history = widget.store.entries();
    final from = dateKey(todayTr().subtract(Duration(days: _range - 1)));
    final shown = _range == 0 ? history : history.where((e) => e.key.compareTo(from) >= 0).toList();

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
              segments: const [
                ButtonSegment(value: 30, label: Text('30 gün')),
                ButtonSegment(value: 90, label: Text('90 gün')),
                ButtonSegment(value: 0, label: Text('Tümü')),
              ],
              selected: {_range},
              onSelectionChanged: (s) => setState(() => _range = s.first),
            ),
          ]),
          const SizedBox(height: 12),
          TrendChart(
            points: [for (final e in shown) (DateTime.parse(e.key), e.value)],
            ref: startKg,
            refLabel: 'Başlangıç',
            unit: 'kg',
            lowerIsBetter: true,
          ),
          const SizedBox(height: 8),
          Text('Soldan sağa: eskiden yeniye · Aşağı inmesi iyi\nYeşil çizgi: verdin · Kırmızı çizgi: aldın · Kesikli: başlangıç kilon',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: Text('Tüm tartılar · ${history.length}', style: theme.textTheme.titleMedium)),
            TextButton.icon(
              onPressed: () => showWeightEntry(context, widget.store),
              icon: const Icon(Icons.history),
              label: const Text('Geçmiş tartı ekle'),
            ),
          ]),
          if (history.isNotEmpty)
            Text('Düzenlemek için kayda dokun, silmek için sola kaydır.',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('Henüz kayıt yok. İlk tartını gir!', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
            ),
          for (var i = history.length - 1; i >= 0; i--) Dismissible(
              key: ValueKey(history[i].key),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 16),
                color: theme.colorScheme.errorContainer,
                child: Icon(Icons.delete, color: theme.colorScheme.onErrorContainer),
              ),
              confirmDismiss: (_) => showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Tartı silinsin mi?'),
                  content: Text('${fullDate(DateTime.parse(history[i].key))} · ${kgText(history[i].value)} kg'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
                    FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sil')),
                  ],
                ),
              ),
              onDismissed: (_) => widget.store.remove(history[i].key),
              child: _HistoryRow(
                entry: history[i],
                prev: i == 0 ? startKg : history[i - 1].value,
                onTap: () => showWeightEntry(context, widget.store, edit: DateTime.parse(history[i].key)),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.prev, required this.onTap});
  final MapEntry<String, double> entry;
  final double prev;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diff = entry.value - prev;
    final up = diff > 0;
    final color = diff == 0 ? theme.colorScheme.onSurfaceVariant : (up ? const Color(0xFFDC2626) : const Color(0xFF059669));
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      title: Text(fullDate(DateTime.parse(entry.key))),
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
