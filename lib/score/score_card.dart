import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../books/book_store.dart';
import '../core/clock.dart';
import '../core/format.dart';
import '../review/review.dart';
import '../core/theme.dart';
import '../weight/weight_store.dart';
import 'score.dart';

const _gold = kGold;

Future<void> showCelebration(BuildContext context, IconData icon, String title, String text) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: MediaQuery.of(c).disableAnimations ? Duration.zero : const Duration(milliseconds: 900),
          builder: (_, v, child) => CustomPaint(
            painter: _Burst(v),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Transform.scale(scale: 0.3 + 0.7 * Curves.elasticOut.transform((v * 1.5).clamp(0, 1)), child: child),
            ),
          ),
          child: CircleAvatar(
            radius: 40,
            backgroundColor: _gold,
            child: Icon(icon, size: 44, color: Colors.white),
          ),
        ),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(text, textAlign: TextAlign.center),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Elhamdülillah'))],
      ),
    );

/// Kutlamada rozetin etrafından bir kez dağılan altın baklavalar (logodaki merkez taş).
class _Burst extends CustomPainter {
  _Burst(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0 || t == 1) return;
    final c = size.center(Offset.zero);
    final p = Paint()..color = kGold.withValues(alpha: 1 - t);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final o = c + Offset(math.cos(a), math.sin(a)) * (44 + 26 * Curves.easeOut.transform(t));
      final r = i.isEven ? 6.0 : 4.0;
      canvas.drawPath(
          Path()
            ..moveTo(o.dx, o.dy - r)
            ..lineTo(o.dx + r, o.dy)
            ..lineTo(o.dx, o.dy + r)
            ..lineTo(o.dx - r, o.dy)
            ..close(),
          p);
    }
  }

  @override
  bool shouldRepaint(_Burst old) => old.t != t;
}

/// Seviye, bugünkü ve toplam puan, seri; dokununca rozetler.
class ScoreCard extends StatelessWidget {
  const ScoreCard(
      {super.key, required this.score, required this.day, required this.weights, required this.books, required this.prefs});
  final SharedPreferences prefs;
  final Score score;
  final DateTime day;
  final WeightStore weights;
  final BookStore books;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badges = score.badges(nowTr(), weights: weights, books: books);
    final earned = badges.where((b) => b.earned).length;
    final streak = score.streak(nowTr());
    return Card(
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(4, 8, 4, 4),
      color: theme.colorScheme.surfaceContainerHigh,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _BadgesSheet(score: score, badges: badges, books: books, weights: weights, prefs: prefs),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(children: [
            Row(children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: _gold,
                child: Text('${score.level}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Seviye ${score.level} · ${score.levelName}',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  CountText(score.total.toDouble(),
                      format: (v) => 'Bugün +${score.dayPoints(day)} · Toplam ${v.round()} puan',
                      style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                ]),
              ),
              if (streak > 0) ...[
                const Icon(Icons.local_fire_department, color: kStreak),
                Text('$streak', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(width: 10),
              ],
              const Icon(Icons.emoji_events, color: _gold),
              Text('$earned', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ]),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: score.levelProgress, minHeight: 8, color: _gold),
            ),
          ]),
        ),
      ),
    );
  }
}

class _BadgesSheet extends StatelessWidget {
  const _BadgesSheet(
      {required this.score, required this.badges, required this.books, required this.weights, required this.prefs});
  final Score score;
  final List<Achievement> badges;
  final BookStore books;
  final WeightStore weights;
  final SharedPreferences prefs;

  /// Tarih (yyyy-aa-gg), simge, metin; en yeni önce.
  List<(String, IconData, String)> _history() => [
        for (final b in badges)
          if (b.earnedOn != null) (b.earnedOn!, b.icon, 'Rozet: ${b.title}'),
        for (final b in books.books) ...[
          if (b.startedOn != null) (b.startedOn!, Icons.play_circle_outline, '${b.title} · başladın'),
          if (b.finishedOn != null) (b.finishedOn!, Icons.menu_book, '${b.title} · bitirdin'),
          for (final p in b.pastFinishes) (p, Icons.menu_book, '${b.title} · bitirdin'),
        ],
        for (final d in score.perfectDays) (d, Icons.workspace_premium, 'Mükemmel gün'),
      ]..sort((a, b) => b.$1.compareTo(a.$1));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final toNext = pointsPerLevel - score.total % pointsPerLevel;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, ctrl) => ListView(
        controller: ctrl,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text('Başarılar', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          Text('${score.total} puan · Seviye ${score.level + 1} için $toNext puan',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text('Namaz 10 · Spor 20 · ALES 15 · Okuma 10 · Öğün 5 · Diğer 3 · Mükemmel gün +$perfectBonus',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.78,
            mainAxisSpacing: 12,
            crossAxisSpacing: 8,
            children: [
              for (final b in badges)
                Semantics(
                  label: '${b.title}, ${b.earned ? 'kazanıldı ${fullDate(DateTime.parse(b.earnedOn!))}' : 'henüz kazanılmadı'}: ${b.desc}',
                  excludeSemantics: true,
                  child: Column(children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: b.earned ? _gold : theme.colorScheme.surfaceContainerHighest,
                      child: Icon(b.icon, size: 30, color: b.earned ? Colors.white : theme.colorScheme.outline),
                    ),
                    const SizedBox(height: 6),
                    Text(b.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: b.earned ? null : theme.colorScheme.onSurfaceVariant)),
                    Text(b.earnedOn != null ? shortDate(DateTime.parse(b.earnedOn!)) : b.desc,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: b.earned ? _gold : theme.colorScheme.onSurfaceVariant,
                            fontWeight: b.earned ? FontWeight.w700 : null)),
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ReviewPage.year(nowTr().year, prefs: prefs, books: books, weights: weights))),
            icon: const Icon(Icons.auto_graph),
            label: Text('${nowTr().year} özeti'),
          ),
          const SizedBox(height: 24),
          Text('Geçmiş', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          for (final (date, icon, text) in _history())
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(icon, color: _gold),
              title: Text(text),
              trailing: Text(fullDate(DateTime.parse(date)).split(', ').last,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
            ),
        ],
      ),
    );
  }
}
