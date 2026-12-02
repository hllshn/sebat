import 'package:timezone/timezone.dart' as tz;

import '../prayer/day_times.dart';
import 'day_type.dart';
import 'models.dart';
import 'templates.dart';

String alesSubject(int weekday) => const [
      'Sayısal', 'Sözel', 'Soru çözümü', 'Sayısal', 'Sözel', 'Soru çözümü', 'Yabancı Dil',
    ][weekday - 1];

List<Item> buildDay(DateTime day, DayTimes t, DayType type) {
  final b = DayBuilder(day, t);
  fillTemplate(b, type);
  return b.items;
}

/// Başlamış son maddenin sırası; gün henüz başlamadıysa null.
int? currentIndex(List<Item> items, tz.TZDateTime now) {
  int? idx;
  for (var i = 0; i < items.length; i++) {
    if (!items[i].start.isAfter(now)) idx = i;
  }
  return idx;
}
