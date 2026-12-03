import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/score/score.dart';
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
}
