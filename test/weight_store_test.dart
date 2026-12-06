import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/weight/waist_card.dart';
import 'package:sebat/weight/weight_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('VKİ ve sınıfı', () {
    expect(bmi(105.5), closeTo(31.50, 0.01));
    expect(bmiClass(105.5), 'Obez 1. derece');
    expect(bmiClass(83.7), 'Normal'); // sınırın kendisi normal sayılır
    expect(bmiClass(83.8), 'Fazla kilolu');
    expect(bmiClass(60), 'Zayıf');
    expect(bmiClass(100.4), 'Fazla kilolu');
    expect(bmiClass(100.5), 'Obez 1. derece');
    expect(bmiClass(125), 'Obez 2. derece');
    expect(bmiClass(140), 'Obez 3. derece');
    expect(normalMaxKg, 83.7);
    expect(bmiText(100.3), '29.9'); // 29.95 yukarı yuvarlanıp Obez sınırını göstermesin
    expect(bmiText(100.6), '30.0');
    expect(nextBmiGoal(103.6), ('Fazla kilolu', 100.4));
    expect(nextBmiGoal(100.4), ('Normal', 83.7));
    expect(nextBmiGoal(83.7), isNull);
  });

  test('parseKg virgül ve nokta kabul eder, saçma değeri reddeder', () {
    expect(parseKg('104,8'), 104.8);
    expect(parseKg(' 104.8 '), 104.8);
    for (final bad in ['', '0', '350', 'abc', '29', '1,2,3']) {
      expect(parseKg(bad), isNull, reason: bad);
    }
  });

  test('aynı gün tekrar girilince üzerine yazar; 7 günlük ortalama', () async {
    SharedPreferences.setMockInitialValues({});
    final s = WeightStore(await SharedPreferences.getInstance());
    await s.put(DateTime(2026, 12, 1), 106);
    await s.put(DateTime(2026, 12, 8), 105);
    await s.put(DateTime(2026, 12, 8), 104.5);
    await s.put(DateTime(2026, 12, 10), 104);
    await s.put(DateTime(2026, 12, 12), 103.5);
    expect(s.all()['2026-12-08'], 104.5);
    expect(s.latest(), 103.5);
    // 12 Aralık için pencere 6-12 Aralık: 104.5, 104, 103.5 (1 Aralık dışarıda)
    expect(s.avg7(DateTime(2026, 12, 12)), closeTo(104.0, 1e-9));
    expect(s.avg7(DateTime(2026, 11, 20)), isNull);
  });

  test('10 gram hassasiyet, kgText, önceki tartı ve seri', () async {
    expect(parseKg('104,856'), 104.86);
    expect(kgText(104.8), '104.8');
    expect(kgText(104.85), '104.85');
    expect(kgText(105), '105.0');
    SharedPreferences.setMockInitialValues({});
    final s = WeightStore(await SharedPreferences.getInstance());
    expect(s.previousBefore(DateTime(2026, 12, 3)), startKg);
    await s.put(DateTime(2026, 12, 1), 105);
    await s.put(DateTime(2026, 12, 2), 104.9);
    await s.put(DateTime(2026, 12, 3), 105.05);
    expect(s.previousBefore(DateTime(2026, 12, 3)), 104.9);
    expect(s.streak(DateTime(2026, 12, 3)), 3);
    expect(s.streak(DateTime(2026, 12, 4)), 3); // bugün henüz girilmedi, seri bozulmaz
    expect(s.streak(DateTime(2026, 12, 5)), 0);
  });

  test('bel çevresi tarihli saklanır, risk eşikleri 94/102', () async {
    SharedPreferences.setMockInitialValues({});
    final w = WeightStore(await SharedPreferences.getInstance());
    await w.putWaist(DateTime(2026, 12, 6), 110);
    await w.putWaist(DateTime(2026, 11, 29), 112.5);
    expect([for (final e in w.waists()) e.value], [112.5, 110]);
    expect(waistLevel(110).$1, 'Yüksek risk');
    expect(waistLevel(102).$1, 'Artmış risk');
    expect(waistLevel(94).$1, 'Sağlıklı');
  });
}
