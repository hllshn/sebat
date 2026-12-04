import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/prayer/day_times.dart';
import 'package:sebat/program/day_type.dart';
import 'package:sebat/program/schedule.dart';

void main() {
  setUpAll(initClock);
  test('bir yıl boyunca hiçbir madde süreli bir maddenin içine düşmez', () {
    final clashes = <String>[];
    for (var i = 0; i < 365; i++) {
      final d = DateTime(2026, 12, 4 + i);
      final t = calculateTimes(d);
      final items = buildDay(d, t, dayTypeFor(d, t.hijri));
      for (var a = 0; a < items.length; a++) {
        for (var b = a + 1; b < items.length; b++) {
          if (items[a].duration != null && items[b].start.isBefore(items[a].end)) {
            clashes.add('${dateKey(d)} ${items[a]} ⟂ ${items[b]}');
          }
        }
      }
    }
    expect(clashes, isEmpty);
  });

  test('ikindi İş bloğunu böler, İş (devam) namazdan 15 dk sonra sürer', () {
    final d = DateTime(2026, 12, 4);
    final t = calculateTimes(d);
    final items = buildDay(d, t, dayTypeFor(d, t.hijri));
    final ikindi = items.firstWhere((i) => i.id == 'namaz-ikindi');
    final devam = items.firstWhere((i) => i.title == 'İş (devam)');
    expect(devam.start, ikindi.start.add(const Duration(minutes: 15)));
  });
}
