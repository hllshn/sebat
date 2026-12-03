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
}
