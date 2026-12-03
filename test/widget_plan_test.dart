import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/prayer/prayer_repo.dart';
import 'package:sebat/widget/widget_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('widget planı 7 günlük, sıralı [ms, başlık, dk] listesi yazar', () async {
    initClock();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await saveWidgetPlan(prefs, PrayerRepo(prefs));
    final plan = jsonDecode(prefs.getString('widgetPlan')!) as List;
    expect(plan.length, greaterThan(100));
    final first = plan.first as List;
    expect(first[0], isA<int>());
    expect(first[1], isA<String>());
    expect(first[2], isA<int>());
    final ms = [for (final e in plan) (e as List)[0] as int];
    expect(ms, [...ms]..sort());
  });
}
