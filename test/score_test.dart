import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/books/book_store.dart';
import 'package:sebat/score/score.dart';
import 'package:sebat/water/water.dart';
import 'package:sebat/weight/weight_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('madde puanları', () {
    expect(pointsFor('namaz-sabah'), 10);
    expect(pointsFor('spor'), 20);
    expect(pointsFor('ales'), 15);
    expect(pointsFor('risale'), 10);
    expect(pointsFor('ogun1'), 5);
    expect(pointsFor('aile-1800'), 3);
  });

  test('toplam, mükemmel gün bonusu, seviye, seri ve rozetler', () async {
    SharedPreferences.setMockInitialValues({
      'done:2026-12-01': ['namaz-sabah', 'namaz-ogle', 'namaz-ikindi', 'namaz-aksam', 'namaz-yatsi'],
      'done:2026-12-02': ['spor'],
      'done:2026-12-03': ['kuran'],
    });
    final prefs = await SharedPreferences.getInstance();
    final s = Score(prefs);
    expect(s.total, 50 + 20 + 10);
    expect(await s.markPerfect(DateTime(2026, 12, 3), true), isTrue);
    expect(await s.markPerfect(DateTime(2026, 12, 3), true), isFalse); // ikinci kez kutlama yok
    expect(s.dayPoints(DateTime(2026, 12, 3)), 10 + perfectBonus);
    expect(s.total, 80 + perfectBonus);
    expect(s.level, 1);
    expect(s.streak(DateTime(2026, 12, 3)), 3);
    expect(s.streak(DateTime(2026, 12, 4)), 3);
    await s.markPerfect(DateTime(2026, 12, 3), false);
    expect(s.total, 80);

    final w = WeightStore(prefs);
    await w.put(DateTime(2026, 12, 3), 104);
    final earned = {for (final b in s.badges(DateTime(2026, 12, 3), weights: w)) if (b.earned) b.title};
    expect(earned, containsAll(['İlk adım', 'Beş vakit', '3 gün seri', 'İlk kilo']));
    expect(earned, isNot(contains('Mükemmel gün')));
  });

  test('rozet tarihi saklanır, seri bozulsa da rozet kalır; aynı gün geri alınırsa silinir', () async {
    SharedPreferences.setMockInitialValues({
      'done:2026-12-01': ['kuran'], 'done:2026-12-02': ['kuran'], 'done:2026-12-03': ['kuran'],
    });
    final prefs = await SharedPreferences.getInstance();
    final s = Score(prefs);
    Achievement seri(DateTime d) => s.badges(d).firstWhere((b) => b.title == '3 gün seri');
    expect(seri(DateTime(2026, 12, 3)).earnedOn, '2026-12-03');
    expect(seri(DateTime(2026, 12, 10)).earned, isTrue); // seri bitti, rozet duruyor
    expect(seri(DateTime(2026, 12, 10)).earnedOn, '2026-12-03');

    await prefs.setStringList('done:2026-12-10', ['spor']);
    expect(s.badges(DateTime(2026, 12, 10)).firstWhere((b) => b.title == 'İlk adım').earnedOn, '2026-12-03');
    final sporcu = s.badges(DateTime(2026, 12, 10)).firstWhere((b) => b.title == 'Sporcu');
    expect(sporcu.earned, isFalse);
  });

  test('kitap başlama ve önceki bitirme tarihleri JSON ile korunur', () {
    final b = Book(id: 'x', title: 'T', author: '', risale: false, startedOn: '2026-11-01', finishedOn: '2026-12-01')
      ..pastFinishes.add('2025-05-05');
    final r = Book.fromJson(b.toJson());
    expect((r.startedOn, r.finishedOn), ('2026-11-01', '2026-12-01'));
    expect(r.pastFinishes, ['2025-05-05']);
    expect(Book.fromJson({'id': 'y', 'title': 'Eski'}).pastFinishes, isEmpty);
  });

  test('su hedefi: boy ve kiloya göre, keto payı dahil', () {
    expect(waterGlasses(105.5), 17); // ~3,3 L
    expect(waterGlasses(103.6), 17);
    expect(waterGlasses(60), 13); // 60×35+500 = 2600 ml; // alt sınırın altında gerçek kilo
    expect(waterGlasses(90) < waterGlasses(105.5), isTrue);
  });

  test('okuma hızı ve tahmini bitiş son 30 günün kaydından', () {
    final b = Book(id: 'x', title: 'T', author: '', risale: false, page: 120, total: 300,
        log: {'2026-10-01': 10, '2026-11-26': 60, '2026-12-06': 120});
    final today = DateTime(2026, 12, 6);
    expect(b.pagesPerDay(today), 6); // 60 → 120, 10 günde; 2 ay önceki kayıt sayılmaz
    expect(b.eta(today), DateTime(2026, 12, 36)); // 180 sayfa / 6 = 30 gün
    expect(Book(id: 'y', title: 'T', author: '', risale: false, log: {'2026-12-06': 5}).pagesPerDay(today), isNull);
    expect(Book.fromJson(b.toJson()).log, b.log);
  });
}
