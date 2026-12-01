import 'dart:async';

import 'package:flutter/material.dart';

import '../core/clock.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../prayer/day_times.dart';
import '../prayer/prayer_repo.dart';
import '../program/day_type.dart';
import '../program/done_store.dart';
import '../program/models.dart';
import '../program/schedule.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.repo, required this.done, required this.onOpenMeal, this.initialDay});

  final PrayerRepo repo;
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

  void _shift(int days) => setState(() => _day = DateTime(_day.year, _day.month, _day.day + days));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = nowTr();
    final isToday = dateKey(now) == dateKey(_day);
    final times = widget.repo.forDay(_day);
    final type = dayTypeFor(_day, times.hijri);
    final items = buildDay(_day, times, type);
    final current = isToday ? currentIndex(items, now) : null;
    final done = widget.done.doneOn(_day);
    final hasAles = items.any((i) => i.kind == SlotKind.ales);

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
          if (isToday) _NextPrayerCard(times: times, tomorrow: widget.repo.forDay(_day.add(const Duration(days: 1))), now: now),
          if (!isToday)
            TextButton.icon(
              onPressed: () {
                final n = nowTr();
                setState(() => _day = DateTime(n.year, n.month, n.day));
              },
              icon: const Icon(Icons.today),
              label: const Text('Bugüne dön'),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
              itemCount: items.length,
              itemBuilder: (context, i) => _ItemRow(
                item: items[i],
                past: current != null && i < current,
                current: current == i,
                done: done.contains(items[i].id),
                onTap: () async {
                  await widget.done.toggle(_day, items[i].id);
                  setState(() {});
                },
                onMeal: items[i].meal == null ? null : () => widget.onOpenMeal(items[i].meal!),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({required this.times, required this.tomorrow, required this.now});
  final DayTimes times, tomorrow;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = [
      ('İmsak', times.imsak), ('Güneş', times.gunes), ('Öğle', times.ogle),
      ('İkindi', times.ikindi), ('Akşam', times.aksam), ('Yatsı', times.yatsi),
    ];
    final next = list.firstWhere((e) => e.$2.isAfter(now), orElse: () => ('İmsak', tomorrow.imsak));
    final left = next.$2.difference(now).inMinutes + 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Card(
        color: theme.colorScheme.primaryContainer,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.access_time, color: theme.colorScheme.onPrimaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Sıradaki: ${next.$1}  ${hm(next.$2)}',
                  style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onPrimaryContainer),
                ),
              ),
              Text(minutesText(left),
                  style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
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
    this.onMeal,
  });

  final Item item;
  final bool past, current, done;
  final VoidCallback onTap;
  final VoidCallback? onMeal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sub = item.duration == null ? null : minutesText(item.duration!.inMinutes);
    return Opacity(
      opacity: past && !current ? 0.6 : 1,
      child: Material(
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
                  SizedBox(
                    width: 56,
                    child: Text(hm(item.start),
                        style: theme.textTheme.titleMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontWeight: current ? FontWeight.w700 : FontWeight.w500)),
                  ),
                  Icon(_icon(item.kind), size: 22, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title,
                            style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                                decoration: done ? TextDecoration.lineThrough : null)),
                        if (sub != null)
                          Text(sub, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  if (onMeal != null)
                    IconButton(tooltip: 'Tarifler', icon: const Icon(Icons.restaurant_menu), onPressed: onMeal),
                  Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: done ? theme.colorScheme.primary : theme.colorScheme.outline,
                      semanticLabel: done ? 'Yapıldı' : 'Yapılmadı'),
                ],
              ),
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
