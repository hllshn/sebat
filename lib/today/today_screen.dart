import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../backup/backup.dart';
import '../books/book_store.dart';
import '../core/clock.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../prayer/day_times.dart';
import '../prayer/prayer_repo.dart';
import '../program/day_type.dart';
import '../program/done_store.dart';
import '../program/models.dart';
import '../program/schedule.dart';
import '../review/review.dart';
import '../score/score.dart';
import '../score/score_card.dart';
import '../water/water.dart';
import '../weight/weight_hero.dart';
import '../weight/weight_store.dart';
import '../widget/widget_plan.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.prefs,
    required this.repo,
    required this.done,
    required this.weights,
    required this.books,
    required this.water,
    required this.onBadges,
    required this.onOpenMeal,
    this.initialDay,
  });

  final SharedPreferences prefs;
  final PrayerRepo repo;
  final WeightStore weights;
  final BookStore books;
  final WaterStore water;

  /// Yeni rozet varsa kutlar (HomeShell'de tek yerden).
  final Future<void> Function() onBadges;
  final DoneStore done;
  final void Function(Meal) onOpenMeal;
  final DateTime? initialDay;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late DateTime _day;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    final n = nowTr();
    _day = widget.initialDay ?? DateTime(n.year, n.month, n.day);
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
    widget.repo.sync().then((ok) {
      if (ok && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  late final _score = Score(widget.prefs);

  /// İşaretle/geri al; puan, mükemmel gün bonusu ve yeni rozetler için kutlama gösterir.
  Future<void> _toggle(List<Item> items, Item item) async {
    await widget.done.toggle(_day, item.id);
    final done = widget.done.doneOn(_day);
    final nowDone = done.contains(item.id);
    nowDone ? HapticFeedback.lightImpact() : HapticFeedback.selectionClick();
    final perfect = items.every((i) => done.contains(i.id));
    final newPerfect = await _score.markPerfect(_day, perfect);
    if (!mounted) return;
    setState(() {});
    final m = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (nowDone) {
      m.showSnackBar(SnackBar(
        duration: const Duration(milliseconds: 1200),
        content: Text('+${pointsFor(item.id)} puan · ${item.title}'),
      ));
    }
    if (newPerfect) {
      await showCelebration(context, Icons.workspace_premium, 'Mükemmel gün!',
          'Bugünün bütün maddelerini bitirdin. +$perfectBonus bonus puan.');
    }
    await widget.onBadges();
  }

  void _openWeek() => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ReviewPage.week(_day,
            prefs: widget.prefs, books: widget.books, weights: widget.weights, extra: weeklyExtras(widget.prefs, widget.weights)),
      ));

  Future<void> _pickRamadan() async {
    final cur = ramadanStartOf(widget.prefs);
    final picked = await showDatePicker(
      context: context,
      initialDate: cur,
      firstDate: DateTime(2026),
      lastDate: DateTime(2035),
      helpText: 'Ramazan\'ın ilk günü (ilk oruç)',
    );
    if (picked == null) return;
    await setRamadanStart(widget.prefs, picked);
    await saveWidgetPlan(widget.prefs, widget.repo);
    setState(() {});
  }

  /// Sağa/sola kaydırınca gün değişir; liste kısa bir solma ile yenilenir.
  Widget _daySwitcher(Widget list) => GestureDetector(
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v.abs() > 300) _shift(v < 0 ? 1 : -1);
        },
        child: AnimatedSwitcher(
          duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 220),
          child: KeyedSubtree(key: ValueKey(dateKey(_day)), child: list),
        ),
      );

  void _shift(int days) => setState(() => _day = DateTime(_day.year, _day.month, _day.day + days));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = nowTr();
    final isToday = dateKey(now) == dateKey(_day);
    final times = widget.repo.forDay(_day);
    final ramadanStart = ramadanStartOf(widget.prefs);
    final type = dayTypeFor(_day, times.hijri, ramadanStart: ramadanStart);
    final items = buildDay(_day, times, type);
    final current = isToday ? currentIndex(items, now) : null;
    final done = widget.done.doneOn(_day);
    final hasAles = items.any((i) => i.kind == SlotKind.ales);
    final doneCount = items.where((i) => done.contains(i.id)).length;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Önceki gün',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _shift(-1),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(longDate(_day), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                      Text(
                        [type.label, if (hasAles) 'ALES: ${alesSubject(_day.weekday)}', if (times.hijri != null) times.hijri!]
                            .join(' · '),
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sonraki gün',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _shift(1),
                ),
              ],
            ),
          ),
          Expanded(
            child: _daySwitcher(ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
              children: [
                if (isToday)
                  _NextCard(
                    items: items,
                    tomorrowItems: () {
                      final d = _day.add(const Duration(days: 1));
                      final t = widget.repo.forDay(d);
                      return buildDay(d, t, dayTypeFor(d, t.hijri, ramadanStart: ramadanStart));
                    }(),
                    times: times,
                    tomorrow: widget.repo.forDay(_day.add(const Duration(days: 1))),
                  )
                else
                  TextButton.icon(
                    onPressed: () {
                      final n = nowTr();
                      setState(() => _day = DateTime(n.year, n.month, n.day));
                    },
                    icon: const Icon(Icons.today),
                    label: const Text('Bugüne dön'),
                  ),
                WeightSummary(store: widget.weights),
                _RamadanChip(start: ramadanStart, day: _day, onPick: _pickRamadan),
                ScoreCard(score: _score, day: _day, weights: widget.weights, books: widget.books, prefs: widget.prefs),
                WaterCard(store: widget.water, day: _day, weights: widget.weights),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                  child: Row(children: [
                    Text('Program', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(value: items.isEmpty ? 0 : doneCount / items.length, minHeight: 8),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('$doneCount/${items.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
                for (var i = 0; i < items.length; i++)
                  _ItemRow(
                    item: items[i],
                    past: current != null && i < current,
                    current: current == i,
                    done: done.contains(items[i].id),
                    onTap: () => _toggle(items, items[i]),
                    action: items[i].meal != null
                        ? (Icons.restaurant_menu, 'Tarifler', () => widget.onOpenMeal(items[i].meal!))
                        : items[i].id == 'degerlendirme'
                            ? (Icons.insights, 'Haftanın özeti', _openWeek)
                            : null,
                  ),
                const SizedBox(height: 16),
                BackupTile(prefs: widget.prefs),
              ],
            )),
          ),
        ],
      ),
    );
  }
}

/// Uygulamaya girince görülen asıl şey: şu anki madde, sıradaki madde ve saniye saniye geri sayım.
class _NextCard extends StatefulWidget {
  const _NextCard({required this.items, required this.tomorrowItems, required this.times, required this.tomorrow});
  final List<Item> items, tomorrowItems;
  final DayTimes times, tomorrow;

  @override
  State<_NextCard> createState() => _NextCardState();
}

class _NextCardState extends State<_NextCard> {
  late final Timer _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  static String _clock(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = nowTr();
    final cur = currentIndex(widget.items, now);
    final nextIdx = widget.items.indexWhere((i) => i.start.isAfter(now));
    // Gün bittiyse yarının ilk maddesi (ör. sahur) sıradakidir.
    final next = nextIdx < 0 ? widget.tomorrowItems.firstOrNull : widget.items[nextIdx];
    final t = widget.times;
    final prayers = [
      ('İmsak', t.imsak), ('Güneş', t.gunes), ('Öğle', t.ogle),
      ('İkindi', t.ikindi), ('Akşam', t.aksam), ('Yatsı', t.yatsi),
    ];
    final prayer = prayers.firstWhere((e) => e.$2.isAfter(now), orElse: () => ('İmsak', widget.tomorrow.imsak));
    // Koyu temada parlak sarı yerine koyu kehribar zemin + açık yazı.
    final dark = theme.brightness == Brightness.dark;
    final fg = dark ? const Color(0xFFFEF3C7) : kInk;

    return HeroCard(
      margin: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      colors: dark ? const [Color(0xFF78350F), Color(0xFF4A3205)] : const [Color(0xFFFDE68A), kAmber],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cur != null)
            Text('Şimdi: ${widget.items[cur].title}${widget.items[cur].duration == null ? '' : ' · bitiş ${hm(widget.items[cur].end)}'}',
                style: theme.textTheme.bodyLarge?.copyWith(color: fg, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(nextIdx < 0 ? 'Yarın ilk' : 'Sıradaki',
              style: theme.textTheme.labelLarge?.copyWith(color: fg.withValues(alpha: 0.7), letterSpacing: 1)),
          if (next != null) ...[
            Row(children: [
              Icon(_ItemRow._icon(next.kind), color: fg, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(next.title,
                    style: theme.textTheme.headlineSmall?.copyWith(color: fg, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 8),
              Text(hm(next.start), style: theme.textTheme.titleLarge?.copyWith(color: fg, fontWeight: FontWeight.w700)),
            ]),
            Text(
              _clock(next.start.difference(now)),
              style: theme.textTheme.displayMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          Divider(color: fg.withValues(alpha: 0.2)),
          Row(children: [
            Icon(Icons.mosque_outlined, color: fg, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text('${prayer.$1} ${hm(prayer.$2)}',
                  style: theme.textTheme.titleMedium?.copyWith(color: fg, fontWeight: FontWeight.w600)),
            ),
            Text(minutesText(prayer.$2.difference(now).inMinutes + 1),
                style: theme.textTheme.titleMedium?.copyWith(color: fg, fontWeight: FontWeight.w700)),
          ]),
        ],
      ),
    );
  }
}

/// Ramazan başlangıcı: geri sayım ya da kaçıncı gün; dokununca tarih değiştirilir.
class _RamadanChip extends StatelessWidget {
  const _RamadanChip({required this.start, required this.day, required this.onPick});
  final DateTime start, day;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final diff = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    final text = diff < 0
        ? 'Ramazan\'a ${-diff} gün · ${longDate(start)} ${start.year}'
        : diff < 30
            ? 'Ramazan ${diff + 1}. gün'
            : 'Ramazan başlangıcı: ${longDate(start)} ${start.year}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
      child: ActionChip(
        avatar: const Icon(Icons.nightlight_round, size: 18),
        label: Text(text),
        tooltip: 'Ramazan başlangıç gününü değiştir',
        onPressed: onPick,
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.item,
    required this.past,
    required this.current,
    required this.done,
    required this.onTap,
    this.action,
  });

  final Item item;
  final bool past, current, done;
  final VoidCallback onTap;

  /// Satırın sağındaki ek düğme: öğünde tarifler, değerlendirmede haftanın özeti.
  final (IconData, String, VoidCallback)? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sub = item.duration == null ? null : 'bitiş ${hm(item.end)} · ${minutesText(item.duration!.inMinutes)}';
    // Geçmiş maddeler saydamlıkla değil ikincil renkle sönükleşir; kontrast korunur.
    final dim = past && !current ? theme.colorScheme.onSurfaceVariant : null;
    return Material(
        color: current ? amberSurface(context) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 32,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: current ? kGold : Colors.transparent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  SizedBox(
                    width: 52,
                    child: Text(hm(item.start),
                        style: theme.textTheme.titleMedium?.copyWith(
                            color: dim,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontWeight: current ? FontWeight.w700 : FontWeight.w500)),
                  ),
                  Icon(_icon(item.kind), size: 22, color: dim ?? theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title,
                            style: theme.textTheme.bodyLarge?.copyWith(
                                color: dim,
                                fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                                decoration: done ? TextDecoration.lineThrough : null)),
                        if (sub != null)
                          Text(sub, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  if (action case (final icon, final tip, final onPressed))
                    IconButton(tooltip: tip, icon: Icon(icon), onPressed: onPressed),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
                        key: ValueKey(done),
                        color: done ? theme.colorScheme.primary : theme.colorScheme.outline,
                        semanticLabel: done ? 'Yapıldı' : 'Yapılmadı'),
                  ),
                ],
              ),
            ),
          ),
        ),
    );
  }

  static IconData _icon(SlotKind k) => switch (k) {
        SlotKind.namaz => Icons.mosque_outlined,
        SlotKind.ogun => Icons.restaurant,
        SlotKind.kuran => Icons.menu_book,
        SlotKind.kitap => Icons.auto_stories_outlined,
        SlotKind.risale => Icons.library_books_outlined,
        SlotKind.ales => Icons.school_outlined,
        SlotKind.oyun => Icons.sports_esports_outlined,
        SlotKind.spor => Icons.fitness_center,
        SlotKind.uyku => Icons.bedtime_outlined,
        SlotKind.is_ => Icons.laptop_mac,
        SlotKind.aile => Icons.family_restroom,
        SlotKind.drForte => Icons.rocket_launch_outlined,
        SlotKind.diger => Icons.checklist,
      };
}
