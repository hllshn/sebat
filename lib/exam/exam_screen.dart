import 'package:flutter/material.dart';

import '../core/clock.dart';
import '../core/format.dart';
import '../weight/weight_chart.dart';
import 'exam_store.dart';

/// ALES ve YDS: hedef net, deneme netleri tarihleriyle, hedefe kalan.
class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key, required this.store});
  final ExamStore store;

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  Exam _exam = Exam.ales;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.store, builder: _build);

  Widget _build(BuildContext context, Widget? _) {
    final theme = Theme.of(context);
    final store = widget.store;
    final e = _exam;
    final target = store.target(e);
    final list = store.attempts(e);
    final last = list.lastOrNull;
    final best = list.isEmpty ? null : list.map((a) => a.total).reduce((a, b) => a > b ? a : b);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text('Sınavlar', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          SegmentedButton<Exam>(
            segments: [for (final x in Exam.values) ButtonSegment(value: x, label: Text(x.label))],
            selected: {e},
            onSelectionChanged: (s) => setState(() => _exam = s.first),
          ),
          const SizedBox(height: 16),
          _Hero(exam: e, target: target, last: last, best: best, onTarget: () => _editTarget(target)),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('addAttempt'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _addAttempt,
            icon: const Icon(Icons.add_chart),
            label: Text('${e.label} denemesi ekle'),
          ),
          if (list.length >= 2) ...[
            const SizedBox(height: 24),
            Text('Gidişat', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            TrendChart(
              points: [for (final a in list) (DateTime.parse(a.date), a.total)],
              ref: target,
              refLabel: 'Hedef',
              unit: 'net',
              lowerIsBetter: false,
            ),
          ],
          const SizedBox(height: 24),
          Text('Denemeler · ${list.length}', style: theme.textTheme.titleMedium),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('Henüz deneme yok. İlk denemenin netlerini gir!',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
            )
          else
            Text('Silmek için kaydı sola kaydır.',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          for (var i = list.length - 1; i >= 0; i--)
            Dismissible(
              key: ValueKey('${list[i].date}|${list[i].nets}|$i'),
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
                  title: const Text('Deneme silinsin mi?'),
                  content: Text('${fullDate(DateTime.parse(list[i].date))} · ${numText(list[i].total)} net'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
                    FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sil')),
                  ],
                ),
              ),
              onDismissed: (_) => store.removeAt(e, i),
              child: _AttemptRow(exam: e, attempt: list[i], prev: i == 0 ? null : list[i - 1]),
            ),
        ],
      ),
    );
  }

  Future<void> _editTarget(double? current) async {
    final e = _exam;
    final ctrl = TextEditingController(text: current == null ? '' : numText(current));
    final v = await showDialog<double>(
      context: context,
      builder: (c) {
        String? error;
        return StatefulBuilder(
          builder: (c, set) {
            void save() {
              final n = parseNet(ctrl.text, e.maxNet.toInt());
              if (n == null || n == 0) return set(() => error = '1 ile ${e.maxNet.toInt()} arasında bir net yaz');
              Navigator.pop(c, n);
            }

            return AlertDialog(
              title: Text('${e.label} hedef net'),
              content: TextField(
                key: const Key('targetField'),
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: e == Exam.ales ? 'Toplam net (sayısal + sözel)' : 'Net',
                  helperText: 'En fazla ${e.maxNet.toInt()}',
                  errorText: error,
                ),
                onSubmitted: (_) => save(),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c), child: const Text('Vazgeç')),
                FilledButton(onPressed: save, child: const Text('Kaydet')),
              ],
            );
          },
        );
      },
    );
    // ctrl dispose edilmez: diyalog kapanış animasyonunda hâlâ kullanılıyor; küçük, GC toplar.
    if (v != null) await widget.store.setTarget(e, v);
  }

  Future<void> _addAttempt() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _AttemptSheet(exam: _exam, store: widget.store),
      );
}

/// YDS puanı: her doğru 1,25 puan (net × 1,25).
String _ydsScore(double net) => (net * 1.25).toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');

class _Hero extends StatelessWidget {
  const _Hero({required this.exam, required this.target, required this.last, required this.best, required this.onTarget});
  final Exam exam;
  final double? target, best;
  final Attempt? last;
  final VoidCallback onTarget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const on = Colors.white;
    final dim = Colors.white.withValues(alpha: 0.8);
    final net = last?.total;
    final left = target == null || net == null ? null : target! - net;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF312E81), Color(0xFF4338CA), Color(0xFF6D28D9)],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(net == null ? 'Son deneme' : 'Son deneme · ${fullDate(DateTime.parse(last!.date)).split(', ').last}',
              style: theme.textTheme.titleMedium?.copyWith(color: dim)),
          const Spacer(),
          if (best != null)
            Text('En iyi ${numText(best!)}', style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w700)),
        ]),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(net == null ? '—' : numText(net),
              style: theme.textTheme.displayLarge?.copyWith(fontSize: 64, fontWeight: FontWeight.w800, color: on, height: 1.1)),
          const SizedBox(width: 6),
          Text('net', style: theme.textTheme.headlineSmall?.copyWith(color: dim)),
          if (exam == Exam.yds && net != null) ...[
            const Spacer(),
            Text('≈ ${_ydsScore(net)} puan', style: theme.textTheme.titleMedium?.copyWith(color: on, fontWeight: FontWeight.w700)),
          ],
        ]),
        if (exam == Exam.ales && last != null)
          Text('Sayısal ${numText(last!.nets[0])} · Sözel ${numText(last!.nets[1])}', style: TextStyle(color: dim)),
        const SizedBox(height: 10),
        if (target != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ((net ?? 0) / target!).clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: Colors.white24,
              color: const Color(0xFFFBBF24),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            left == null
                ? 'Hedef ${numText(target!)} net · ilk denemeni gir'
                : left <= 0
                    ? 'Hedef ${numText(target!)} net · hedefi geçtin! 🎉'
                    : 'Hedef ${numText(target!)} net · ${numText(left)} net kaldı',
            style: theme.textTheme.titleMedium?.copyWith(color: on, fontWeight: FontWeight.w700),
          ),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('setTarget'),
          style: OutlinedButton.styleFrom(foregroundColor: on, side: const BorderSide(color: Colors.white54)),
          onPressed: onTarget,
          icon: const Icon(Icons.flag),
          label: Text(target == null ? 'Hedef net gir' : 'Hedefi değiştir'),
        ),
      ]),
    );
  }
}

class _AttemptRow extends StatelessWidget {
  const _AttemptRow({required this.exam, required this.attempt, required this.prev});
  final Exam exam;
  final Attempt attempt;
  final Attempt? prev;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diff = prev == null ? null : attempt.total - prev!.total;
    final color = diff == null || diff == 0
        ? theme.colorScheme.onSurfaceVariant
        : (diff > 0 ? const Color(0xFF059669) : const Color(0xFFDC2626));
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(fullDate(DateTime.parse(attempt.date))),
      subtitle: Text(exam == Exam.ales
          ? 'Sayısal ${numText(attempt.nets[0])} · Sözel ${numText(attempt.nets[1])}'
          : '≈ ${_ydsScore(attempt.total)} puan'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (diff != null)
          Text(diff == 0 ? '±0' : '${diff > 0 ? '+' : '−'}${numText(diff.abs())}',
              style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        const SizedBox(width: 16),
        Text('${numText(attempt.total)} net',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _AttemptSheet extends StatefulWidget {
  const _AttemptSheet({required this.exam, required this.store});
  final Exam exam;
  final ExamStore store;

  @override
  State<_AttemptSheet> createState() => _AttemptSheetState();
}

class _AttemptSheetState extends State<_AttemptSheet> {
  late final _ctrls = [for (final _ in widget.exam.sections) TextEditingController()];
  late final _errors = List<String?>.filled(widget.exam.sections.length, null);
  DateTime _day = todayTr();

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final q = widget.exam.questionsPerSection;
    final nets = [for (final c in _ctrls) parseNet(c.text, q)];
    setState(() {
      for (var i = 0; i < nets.length; i++) {
        _errors[i] = nets[i] == null ? '0 ile $q arasında yaz, ör. 32,75' : null;
      }
    });
    if (nets.contains(null)) return;
    await widget.store.add(widget.exam, Attempt(dateKey(_day), nets.cast<double>()));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exam;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${e.label} denemesi', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: ActionChip(
            avatar: const Icon(Icons.event, size: 18),
            label: Text(fullDate(_day)),
            tooltip: 'Deneme tarihini değiştir',
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _day,
                firstDate: DateTime(2020),
                lastDate: todayTr(),
                helpText: 'Deneme tarihi',
              );
              if (d != null) setState(() => _day = d);
            },
          ),
        ),
        const SizedBox(height: 12),
        for (final (i, s) in e.sections.indexed) ...[
          TextField(
            key: Key('net$i'),
            controller: _ctrls[i],
            autofocus: i == 0,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              labelText: e.sections.length == 1 ? 'Net (en fazla ${e.questionsPerSection})' : '$s net (en fazla ${e.questionsPerSection})',
              errorText: _errors[i],
              border: const OutlineInputBorder(),
            ),
            textInputAction: i == e.sections.length - 1 ? TextInputAction.done : TextInputAction.next,
            onSubmitted: i == e.sections.length - 1 ? (_) => _save() : null,
          ),
          const SizedBox(height: 12),
        ],
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _save,
          child: const Text('Kaydet'),
        ),
      ]),
    );
  }
}
