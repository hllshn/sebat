import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/clock.dart';
import '../prayer/prayer_repo.dart';
import '../program/day_type.dart';
import '../program/schedule.dart';

/// Ana ekran widget'ı programı hesaplayamaz; önümüzdeki 7 günün maddelerini
/// [epoch ms, başlık, süre dk] listesi olarak yazar, Kotlin tarafı "widgetPlan" anahtarından okur.
Future<void> saveWidgetPlan(SharedPreferences prefs, PrayerRepo repo) {
  final now = nowTr();
  final start = ramadanStartOf(prefs);
  final plan = [
    for (var i = 0; i < 7; i++)
      for (final item in () {
        final d = DateTime(now.year, now.month, now.day + i);
        final t = repo.forDay(d);
        return buildDay(d, t, dayTypeFor(d, t.hijri, ramadanStart: start));
      }())
        [item.start.millisecondsSinceEpoch, item.title, item.duration?.inMinutes ?? 0],
  ];
  return prefs.setString('widgetPlan', jsonEncode(plan));
}
