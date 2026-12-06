import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/notify/notifier.dart';

void main() {
  initClock();
  final week = [for (var i = 0; i < 7; i++) DateTime(2026, 12, 4 + i)];

  test('program maddeleri için bildirim yok, her gün sadece 10:00 tartı', () {
    final plan = planNotifications(week, trAt(DateTime(2026, 12, 4), 0, 0));
    expect(plan.length, 7);
    expect(plan.every((p) => p.title == 'Tartılma zamanı' && p.at.hour == 10 && p.at.minute == 0), isTrue);
  });

  test('saati geçmiş günün tartısı planlanmaz', () {
    final plan = planNotifications(week, trAt(DateTime(2026, 12, 4), 10, 30));
    expect(plan.length, 6);
    expect(plan.first.at.day, 5);
  });

  test('iki kez planlamak aynı kimlikleri verir, kimlikler tekil', () {
    final now = trAt(DateTime(2026, 12, 4), 0, 0);
    final a = planNotifications(week, now).map((p) => p.id).toList();
    expect(a, planNotifications(week, now).map((p) => p.id).toList());
    expect(a.toSet().length, a.length);
    expect(a.every((id) => id >= 0 && id < (1 << 31)), isTrue);
  });

  test('su hatırlatması: geride kalınca, gelecekteki saatlerde; oruçta iftardan sonra', () {
    initClock();
    final day = DateTime(2026, 12, 7);
    final plan = planWater(day, trAt(day, 11, 0), 2, 17);
    expect([for (final (p, _) in plan) p.at.hour], [10, 12, 14, 16, 18, 20, 22]);
    expect([for (final (p, due) in plan) if (due) p.at.hour], [12, 14, 16, 18, 20, 22]); // 10 geçti
    expect(plan[1].$1.body, contains('2/17'));
    // Yetişmişsen o saatin hatırlatması yok.
    expect([for (final (p, due) in planWater(day, trAt(day, 11, 0), 6, 17)) if (due) p.at.hour], [14, 16, 18, 20, 22]);
    final iftar = trAt(day, 17, 0);
    expect([for (final (p, _) in planWater(day, trAt(day, 9, 0), 0, 17, iftar: iftar)) p.at.hour], [19, 21]);
  });
}
