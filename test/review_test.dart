import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/books/book_store.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/review/review.dart';
import 'package:sebat/water/water.dart';
import 'package:sebat/weight/weight_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(initClock);

  test('dönem özeti: aralıktaki işaretler, su, kilo, biten kitap ve rozetler', () async {
    SharedPreferences.setMockInitialValues({
      'done:2026-11-29': ['spor'], // önceki hafta (Pazar)
      'done:2026-11-30': ['namaz-sabah', 'namaz-ogle', 'kuran', 'spor'],
      'done:2026-12-06': ['ales', 'risale'],
      'perfectDays': ['2026-12-01', '2026-11-20'],
      'water:2026-12-01': 30, // Salı (spor): hedef 17+2
      'water:2026-12-02': 5,
      'weights': '{"2026-11-28": 105.0, "2026-12-02": 104.0, "2026-12-05": 103.6}',
      'badgeDates': '{"İlk adım": "2026-12-03", "Sporcu": "2026-10-01"}',
      'books': '[{"id":"a","title":"Satranç","finishedOn":"2026-12-04"},{"id":"b","title":"Eski","finishedOn":"2026-01-01","pastFinishes":["2026-12-05"]}]',
    });
    final p = await SharedPreferences.getInstance();
    final s = PeriodStats(p, DateTime(2026, 11, 30), DateTime(2026, 12, 6), books: BookStore(p), weights: WeightStore(p));
    expect((s.namaz, s.spor, s.ales, s.reading, s.activeDays, s.perfectDays), (2, 1, 1, 2, 2, 1));
    expect((s.waterGlasses, s.waterGoalDays), (35, 1));
    expect(s.kgEnd, 103.6);
    expect(s.kgChange, closeTo(-1.4, 1e-9)); // haftadan önceki son tartı 105.0
    expect(s.booksFinished, ['Satranç', 'Eski']);
    expect(s.badges, ['İlk adım']);
  });

  test('spor günü su hedefi +2', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    expect(waterTargetOn(p, DateTime(2026, 12, 1), 103.6), waterGlasses(103.6) + 2); // Salı
    expect(waterTargetOn(p, DateTime(2026, 12, 2), 103.6), waterGlasses(103.6)); // Çarşamba
  });
}
