import 'package:flutter/material.dart';

import '../core/clock.dart';
import '../core/theme.dart';
import 'weight_chart.dart';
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

  Future<void> _enter() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EntrySheet(store: widget.store, day: _today),
    );
    if (saved == true) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kg = widget.store.latest() ?? startKg;
    final avg = widget.store.avg7(_today);
    final lost = startKg - kg;
    final b = bmi(kg);
    final all = widget.store.all();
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
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(color: amberSurface(context), borderRadius: BorderRadius.circular(20)),
            child: Column(children: [
              Text(all.isEmpty ? 'Başlangıç kilosu' : 'Son kilo', style: theme.textTheme.titleMedium),
              Semantics(
                label: '${kg.toStringAsFixed(1)} kilogram',
                excludeSemantics: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(kg.toStringAsFixed(1),
                        style: theme.textTheme.displayLarge?.copyWith(fontSize: 72, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    Text('kg', style: theme.textTheme.headlineSmall),
                  ],
                ),
              ),
              Text(
                lost >= 0 ? 'Başlangıçtan −${lost.toStringAsFixed(1)} kg' : 'Başlangıçtan +${(-lost).toStringAsFixed(1)} kg',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Row(children: [
            stat('VKİ · ${bmiClass(b)}', b.toStringAsFixed(1)),
            stat('7 günlük ort.', avg == null ? '—' : avg.toStringAsFixed(1)),
            stat('Hedef (normal)', '${normalMaxKg.toStringAsFixed(1)} kg'),
          ]),
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _enter,
            icon: const Icon(Icons.add),
            label: const Text('Bugünkü kiloyu gir', style: TextStyle(fontSize: 18)),
          ),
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
        ],
      ),
    );
  }
}

class _EntrySheet extends StatefulWidget {
  const _EntrySheet({required this.store, required this.day});
  final WeightStore store;
  final DateTime day;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final kg = parseKg(_ctrl.text);
    if (kg == null) {
      setState(() => _error = '30 ile 300 arasında bir kilo yazın, ör. 104,8');
      return;
    }
    await widget.store.put(widget.day, kg);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Bugünkü kilo', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              key: const Key('kgField'),
              controller: _ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
              decoration: InputDecoration(labelText: 'Kilo (kg)', errorText: _error, border: const OutlineInputBorder()),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: _save,
              child: const Text('Kaydet'),
            ),
          ],
        ),
      );
}
