import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/notify/notifier.dart';
import 'package:sebat/prayer/day_times.dart';
import 'package:sebat/program/day_type.dart';
import 'package:sebat/program/models.dart';
import 'package:sebat/program/schedule.dart';

void main() {
  initClock();
  final now = trAt(DateTime(2026, 12, 4), 13, 5);
  late List<List<Item>> week;
  setUpAll(() {
    final all = parseDiyanet(File('test/fixtures/diyanet_kayseri.json').readAsStringSync());
    week = [
      for (var i = 0; i < 7; i++)
        () {
          final d = DateTime(2026, 12, 4 + i);
          final t = all.firstWhere((e) => dateKey(e.imsak) == dateKey(d));
          return buildDay(d, t, dayTypeFor(d, t.hijri));
        }(),
    ];
  });

  test('geçmiş madde planlanmaz', () {
    final plan = planNotifications(week, now);
    expect(plan.where((p) => !p.at.isAfter(now)), isEmpty);
    expect(plan.any((p) => p.title == 'Kuran' && dateKey(p.at) == '2026-12-04'), isFalse);
    expect(plan.any((p) => p.title == '1. öğün' && dateKey(p.at) == '2026-12-04'), isTrue);
  });

  test('iki kez planlamak aynı kimlikleri verir, kimlikler tekil', () {
    final a = planNotifications(week, now).map((p) => p.id).toList();
    final b = planNotifications(week, now).map((p) => p.id).toList();
    expect(a, b);
    expect(a.toSet().length, a.length);
    expect(a.every((id) => id >= 0 && id < (1 << 31)), isTrue);
  });

  test('her gün sabah tartılma hatırlatması, toplam 400 altında', () {
    final plan = planNotifications(week, trAt(DateTime(2026, 12, 4), 0, 0));
    final weigh = plan.where((p) => p.title == 'Tartılma zamanı').toList();
    expect(weigh.length, 7);
    expect(hmOf(weigh.first.at), '06:20');
    expect(plan.length, lessThan(400));
  });

  test('gövde süre ya da öğün bilgisini taşır', () {
    final plan = planNotifications(week, trAt(DateTime(2026, 12, 4), 0, 0));
    expect(plan.firstWhere((p) => p.title == 'Kuran').body, '30 dk');
    expect(plan.firstWhere((p) => p.title == '1. öğün').body, contains('Mutfak'));
  });
}

String hmOf(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
