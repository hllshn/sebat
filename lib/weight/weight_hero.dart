import 'package:flutter/material.dart';

import '../core/clock.dart';
import '../core/format.dart';
import '../core/theme.dart';
import 'weight_store.dart';

/// Kiloyu sorar (varsayılan bugün, geçmiş bir gün de seçilebilir); kaydedince o günden
/// önceki tartıyla karşılaştırıp uyarır ya da kutlar.
/// [edit] verilirse o günün kaydı düzenlenir.
Future<void> showWeightEntry(BuildContext context, WeightStore store, {DateTime? edit}) async {
  final saved = await showModalBottomSheet<(DateTime, double)>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _EntrySheet(store: store, day: todayTr(), initial: edit),
  );
  if (saved == null || !context.mounted) return;
  final (day, kg) = saved;
  final diff = kg - store.previousBefore(day);
  if (diff > 0) {
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, size: 40, color: Color(0xFFDC2626)),
        title: Text('Kilo aldın: +${kgText(diff)} kg'),
        content: const Text('Önceki tartıdan fazla. Bugün tuzu, suyu ve öğün dışı atıştırmayı gözden geçir; '
            'tek günlük dalgalanma olabilir, 7 günlük ortalamaya bak.'),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Anladım'))],
      ),
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(diff == 0 ? 'Kaydedildi, kilo sabit.' : 'Harika! −${kgText(-diff)} kg. Devam!'),
    ));
  }
}

/// Uygulamanın her yerinde en üstte duran büyük kilo kartı.
class WeightHero extends StatelessWidget {
  const WeightHero({super.key, required this.store});
  final WeightStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: _build);

  Widget _build(BuildContext context, Widget? _) {
    final theme = Theme.of(context);
    final today = todayTr();
    final entries = store.entries();
    final kg = entries.isEmpty ? startKg : entries.last.value;
    final last = entries.isEmpty ? null : entries.last;
    final lastDiff = last == null ? null : last.value - store.previousBefore(DateTime.parse(last.key));
    final enteredToday = last?.key == dateKey(today);
    final lost = startKg - kg;
    final progress = (lost / (startKg - normalMaxKg)).clamp(0.0, 1.0);
    final streak = store.streak(today);
    final window = inWeighWindow(nowTr());
    const onHero = Colors.white;
    final dim = Colors.white.withValues(alpha: 0.8);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF065F46), Color(0xFF047857), Color(0xFF0F766E)],
        ),
        boxShadow: [BoxShadow(color: kEmerald.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(entries.isEmpty ? 'Başlangıç kilosu' : 'Şu anki kilom', style: theme.textTheme.titleMedium?.copyWith(color: dim)),
            const Spacer(),
            if (streak > 0)
              _Pill(
                icon: Icons.local_fire_department,
                text: '$streak gün seri',
                color: const Color(0xFFF59E0B),
              ),
          ]),
          Semantics(
            label: '${kgText(kg)} kilogram',
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(kgText(kg),
                    style: theme.textTheme.displayLarge
                        ?.copyWith(fontSize: 68, fontWeight: FontWeight.w800, color: onHero, height: 1.1)),
                const SizedBox(width: 6),
                Text('kg', style: theme.textTheme.headlineSmall?.copyWith(color: dim)),
                const Spacer(),
                if (lastDiff != null && lastDiff != 0)
                  _Pill(
                    icon: lastDiff > 0 ? Icons.trending_up : Icons.trending_down,
                    text: '${lastDiff > 0 ? '+' : '−'}${kgText(lastDiff.abs())}',
                    color: lastDiff > 0 ? const Color(0xFFDC2626) : const Color(0xFF10B981),
                  ),
              ],
            ),
          ),
          Text(
            lost == 0
                ? 'Hadi başlayalım, ilk tartını gir!'
                : lost > 0
                    ? 'Başlangıçtan −${kgText(lost)} kg'
                    : 'Başlangıçtan +${kgText(-lost)} kg',
            style: theme.textTheme.titleMedium?.copyWith(color: onHero, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white24,
              color: const Color(0xFFFBBF24),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Hedefe %${(progress * 100).round()} · ${kgText(normalMaxKg)} kg\'a ${kgText((kg - normalMaxKg).clamp(0, 999))} kg kaldı',
            style: theme.textTheme.bodyMedium?.copyWith(color: dim),
          ),
          if (lastDiff != null && lastDiff > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: const Color(0x33DC2626), borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFFECACA)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Son tartıda +${kgText(lastDiff)} kg aldın. Bugün dikkat!',
                      style: const TextStyle(color: onHero, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: enteredToday ? Colors.white24 : const Color(0xFFFBBF24),
                foregroundColor: enteredToday ? onHero : const Color(0xFF1F2937),
              ),
              onPressed: () => showWeightEntry(context, store),
              icon: Icon(enteredToday ? Icons.check_circle : Icons.monitor_weight),
              label: Text(
                enteredToday
                    ? 'Bugün tartıldın · düzelt'
                    : window
                        ? 'Tartı vakti! Bugünkü kiloyu gir'
                        : 'Bugünkü kiloyu gir (10:00–11:00)',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text, required this.color});
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: Colors.white),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _EntrySheet extends StatefulWidget {
  const _EntrySheet({required this.store, required this.day, this.initial});

  final WeightStore store;
  final DateTime day;
  final DateTime? initial;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  late DateTime _day = widget.initial ?? widget.day;
  late final _ctrl = TextEditingController(
      text: widget.initial == null ? '' : kgText(widget.store.all()[dateKey(widget.initial!)] ?? 0).replaceAll('.', ','));
  String? _error;

  bool get _isToday => dateKey(_day) == dateKey(widget.day);

  Future<void> _pickDay() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: widget.day,
      helpText: 'Tartı tarihi',
    );
    if (d != null) setState(() => _day = d);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final kg = parseKg(_ctrl.text);
    if (kg == null) {
      setState(() => _error = '30 ile 300 arasında bir kilo yazın, ör. 104,85');
      return;
    }
    final old = widget.initial;
    // Düzenlerken tarih değiştiyse kayıt yeni güne taşınır.
    if (old != null && dateKey(old) != dateKey(_day)) await widget.store.remove(dateKey(old));
    await widget.store.put(_day, kg);
    if (mounted) Navigator.pop(context, (_day, kg));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.initial != null ? 'Tartıyı düzenle' : _isToday ? 'Bugünkü kilo' : 'Geçmiş tartı', style: Theme.of(context).textTheme.titleLarge),
            Text('10:00–11:00 arası, aç karnına, aynı tartıyla.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                key: const Key('weighDay'),
                avatar: const Icon(Icons.event, size: 18),
                label: Text(fullDate(_day)),
                tooltip: 'Tartı tarihini değiştir',
                onPressed: _pickDay,
              ),
            ),
            if (widget.store.all()[dateKey(_day)] case final old?)
              Text('Bu günün kaydı ${kgText(old)} kg; kaydedersen değişir.',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            TextField(
              key: const Key('kgField'),
              controller: _ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                labelText: 'Kilo (kg)',
                hintText: '104,85',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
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
