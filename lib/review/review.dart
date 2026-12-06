import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../backup/backup.dart';
import '../books/book_store.dart';
import '../core/clock.dart';
import '../core/format.dart';
import '../score/score.dart';
import '../water/water.dart';
import '../weight/waist_card.dart';
import '../weight/weight_store.dart';

/// [from]–[to] (ikisi dahil) arasındaki özet; hepsi kayıtlı veriden hesaplanır.
class PeriodStats {
  PeriodStats(SharedPreferences p, this.from, this.to, {required BookStore books, required WeightStore weights}) {
    final a = dateKey(from), b = dateKey(to);
    bool inRange(String k) => k.compareTo(a) >= 0 && k.compareTo(b) <= 0;
    for (final k in p.getKeys()) {
      if (!k.startsWith('done:') || !inRange(k.substring(5))) continue;
      final ids = p.getStringList(k) ?? const [];
      if (ids.isNotEmpty) activeDays++;
      namaz += ids.where((i) => i.startsWith('namaz-')).length;
      spor += ids.where((i) => i == 'spor').length;
      ales += ids.where((i) => i == 'ales').length;
      reading += ids.where((i) => i == 'kuran' || i == 'risale' || i == 'kitap').length;
    }
    final score = Score(p);
    perfectDays = score.perfectDays.where(inRange).length;
    badges = score.badgeDates.entries.where((e) => inRange(e.value)).map((e) => e.key).toList();
    final kgNow = weights.latest() ?? startKg;
    for (final e in WaterStore(p).history().where((e) => inRange(e.key))) {
      waterGlasses += e.value;
      if (e.value >= waterTargetOn(p, DateTime.parse(e.key), kgNow)) waterGoalDays++;
    }
    booksFinished = [
      for (final bk in books.books)
        for (final f in [?bk.finishedOn, ...bk.pastFinishes])
          if (inRange(f)) bk.title,
    ];
    final w = weights.entries().where((e) => inRange(e.key)).toList();
    if (w.isNotEmpty) {
      kgEnd = w.last.value;
      kgChange = w.last.value - weights.previousBefore(from);
    }
  }

  final DateTime from, to;
  int namaz = 0, spor = 0, ales = 0, reading = 0, activeDays = 0, perfectDays = 0, waterGlasses = 0, waterGoalDays = 0;
  late final List<String> badges, booksFinished;
  double? kgEnd, kgChange;

  double get waterL => waterGlasses * glassMl / 1000;
}

/// Haftalık değerlendirme (geçen haftayla karşılaştırmalı) ve yıl özeti için aynı sayfa.
class ReviewPage extends StatelessWidget {
  const ReviewPage({
    super.key,
    required this.title,
    required this.from,
    required this.to,
    required this.prefs,
    required this.books,
    required this.weights,
    this.compareLabel,
    this.extra = const [],
  });

  /// Haftanın (Pazartesi–Pazar) değerlendirmesi.
  factory ReviewPage.week(DateTime day,
      {required SharedPreferences prefs, required BookStore books, required WeightStore weights, List<Widget> extra = const []}) {
    final mon = DateTime(day.year, day.month, day.day - (day.weekday - 1));
    return ReviewPage(
      title: 'Haftalık değerlendirme',
      from: mon,
      to: DateTime(mon.year, mon.month, mon.day + 6),
      prefs: prefs,
      books: books,
      weights: weights,
      compareLabel: 'geçen hafta',
      extra: extra,
    );
  }

  factory ReviewPage.year(int year, {required SharedPreferences prefs, required BookStore books, required WeightStore weights}) =>
      ReviewPage(
        title: '$year özeti',
        from: DateTime(year),
        to: DateTime(year, 12, 31),
        prefs: prefs,
        books: books,
        weights: weights,
        compareLabel: '${year - 1}',
      );

  final String title;
  final DateTime from, to;
  final SharedPreferences prefs;
  final BookStore books;
  final WeightStore weights;
  final String? compareLabel;

  /// Sayfanın sonuna eklenen kartlar (haftalıkta bel çevresi ve yedek).
  final List<Widget> extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = PeriodStats(prefs, from, to, books: books, weights: weights);
    final len = to.difference(from).inDays + 1;
    final prev = PeriodStats(prefs, from.subtract(Duration(days: len)), from.subtract(const Duration(days: 1)),
        books: books, weights: weights);
    final hasPrev = prev.activeDays > 0 || prev.waterGlasses > 0 || prev.kgEnd != null;

    Widget row(IconData icon, Color color, String label, String value, {num? now, num? before, bool lowerBetter = false}) {
      Widget? trend;
      if (hasPrev && now != null && before != null && now != before) {
        final good = (now < before) == lowerBetter;
        trend = Text('${now > before ? '↑' : '↓'} ${compareLabel ?? ''} ${numText(before.toDouble()).replaceFirst('-', '−')}',
            style: TextStyle(color: good ? const Color(0xFF059669) : theme.colorScheme.error, fontSize: 12));
      }
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.15), child: Icon(icon, color: color)),
        title: Text(label),
        subtitle: trend,
        trailing: Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
      );
    }

    final kg = s.kgChange;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Text('${longDate(from)} – ${fullDate(to)}', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          row(Icons.monitor_weight, const Color(0xFF065F46), 'Kilo',
              kg == null ? 'tartı yok' : '${kg > 0 ? '+' : kg < 0 ? '−' : '±'}${kgText(kg.abs())} kg',
              now: kg, before: prev.kgChange, lowerBetter: true),
          if (s.kgEnd != null)
            row(Icons.speed, const Color(0xFF7C3AED), 'Son tartı', '${kgText(s.kgEnd!)} kg · VKİ ${bmiText(s.kgEnd!)}'),
          row(Icons.water_drop, waterBlue, 'Su', '${numText((s.waterL * 10).round() / 10)} L',
              now: s.waterL, before: prev.waterL),
          row(Icons.flag, waterBlue, 'Su hedefi tutan gün', '${s.waterGoalDays}', now: s.waterGoalDays, before: prev.waterGoalDays),
          row(Icons.mosque, const Color(0xFF065F46), 'Namaz vakti', '${s.namaz}', now: s.namaz, before: prev.namaz),
          row(Icons.workspace_premium, const Color(0xFFF59E0B), 'Mükemmel gün', '${s.perfectDays}',
              now: s.perfectDays, before: prev.perfectDays),
          row(Icons.fitness_center, const Color(0xFFEA580C), 'Spor', '${s.spor}', now: s.spor, before: prev.spor),
          row(Icons.school, const Color(0xFF2563EB), 'ALES çalışması', '${s.ales}', now: s.ales, before: prev.ales),
          row(Icons.auto_stories, const Color(0xFF92400E), 'Okuma (Kuran, Risale, kitap)', '${s.reading}',
              now: s.reading, before: prev.reading),
          row(Icons.menu_book, const Color(0xFF92400E), 'Biten kitap', '${s.booksFinished.length}'),
          for (final t in s.booksFinished)
            Padding(padding: const EdgeInsets.only(left: 56), child: Text('• $t')),
          row(Icons.emoji_events, const Color(0xFFF59E0B), 'Kazanılan rozet', '${s.badges.length}'),
          if (s.badges.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 56, bottom: 8),
              child: Wrap(spacing: 6, runSpacing: 6, children: [for (final b in s.badges) Chip(label: Text(b))]),
            ),
          ...extra,
        ],
      ),
    );
  }
}

/// Haftalık değerlendirmenin sonunda bel ölçüsü ve yedek hatırlatması.
List<Widget> weeklyExtras(SharedPreferences prefs, WeightStore weights) =>
    [const SizedBox(height: 8), WaistCard(store: weights), BackupTile(prefs: prefs)];
