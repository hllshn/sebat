import 'package:flutter/material.dart';

import '../books/book_store.dart';
import '../core/clock.dart';
import '../weight/weight_store.dart';
import 'score.dart';

const _gold = Color(0xFFF59E0B);

Future<void> showCelebration(BuildContext context, IconData icon, String title, String text) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.3, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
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

/// Seviye, bugünkü ve toplam puan, seri; dokununca rozetler.
class ScoreCard extends StatelessWidget {
  const ScoreCard({super.key, required this.score, required this.day, required this.weights, required this.books});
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
        borderRadius: BorderRadius.circular(12),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _BadgesSheet(score: score, badges: badges),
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
                  Text('Bugün +${score.dayPoints(day)} · Toplam ${score.total} puan',
                      style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                ]),
              ),
              if (streak > 0) ...[
                const Icon(Icons.local_fire_department, color: Color(0xFFEA580C)),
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
  const _BadgesSheet({required this.score, required this.badges});
  final Score score;
  final List<Achievement> badges;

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
                  label: '${b.title}, ${b.earned ? 'kazanıldı' : 'henüz kazanılmadı'}: ${b.desc}',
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
                    Text(b.desc,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
