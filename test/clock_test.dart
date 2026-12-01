import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';

void main() {
  setUpAll(initClock);

  test('dateKey yyyy-MM-dd biçiminde', () {
    expect(dateKey(DateTime(2026, 12, 4)), '2026-12-04');
  });

  test('trAt İstanbul saatinde (+3) üretir', () {
    final t = trAt(DateTime(2026, 12, 4), 6, 15);
    expect(t.timeZoneOffset, const Duration(hours: 3));
    expect([t.year, t.month, t.day, t.hour, t.minute], [2026, 12, 4, 6, 15]);
  });
}
