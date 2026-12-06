import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/main.dart';
import 'package:sebat/notify/notifier.dart';
import 'package:sebat/today/today_screen.dart';
import 'package:sebat/water/water.dart';
import 'package:sebat/weight/weight_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('uygulama 3 sekme ve bugünün programıyla açılır', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs, day: DateTime(2027, 1, 8)));
    await tester.pump();
    expect(find.text('Bugün'), findsWidgets);
    expect(find.text('Kilo'), findsOneWidget);
    expect(find.text('Mutfak'), findsOneWidget);
    expect(find.text('Kitaplar'), findsOneWidget);
    expect(find.text('Sınav'), findsOneWidget);
    expect(find.text('Sıradaki'), findsNothing); // başka gün açıldı
    await tester.scrollUntilVisible(find.text('Uyanış, sabah namazı'), 200,
        scrollable: find.descendant(of: find.byType(TodayScreen), matching: find.byType(Scrollable)).first);
    await tester.ensureVisible(find.text('Uyanış, sabah namazı'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Uyanış, sabah namazı'));
    await tester.pump();
    expect(find.text('+10 puan · Uyanış, sabah namazı'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Yeni rozet: İlk adım'), findsOneWidget);
    await tester.tap(find.text('Elhamdülillah'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('Bugün +10'), -200,
        scrollable: find.descendant(of: find.byType(TodayScreen), matching: find.byType(Scrollable)).first);
    expect(find.textContaining('Bugün +10'), findsOneWidget);
  });

  testWidgets('kilo girişi: hatalı değerde alan altında uyarı, virgüllü değer kaydedilir', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs));
    await tester.tap(find.text('Kilo'));
    await tester.pumpAndSettle();
    expect(find.text('105.5'), findsOneWidget);
    await tester.tap(find.textContaining('kiloyu gir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('kgField')), 'abc');
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    expect(find.textContaining('30 ile 300'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('kgField')), '104,8');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('104.8'), findsNWidgets(2)); // son kilo + 7 günlük ortalama
    expect(find.text('Başlangıçtan −0.7 kg'), findsOneWidget);
    expect(find.text('Obez · 1. derece'), findsOneWidget); // VKİ tablosunda bulunduğun satır
    expect(find.text('100.5 kg ve üstü'), findsOneWidget);
    expect(find.text('Harika! −0.7 kg. Devam!'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('104.8 kg'), 300, scrollable: find.descendant(of: find.byType(WeightScreen), matching: find.byType(Scrollable)).first);
    expect(find.text('104.8 kg'), findsOneWidget); // günlük kayıt satırı
    expect(find.text('VKİ −0.21'), findsOneWidget); // 105.5 → 104.8 kg
    expect(find.text('−0.7 kg'), findsOneWidget);
  });

  testWidgets('VKİ sınıfı inince kutlama ve sonraki hedef gösterilir', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({
      'setupDone': true,
      'diyanetSyncedOn': dateKey(nowTr()),
      'weights': '{"2020-01-01": 100.6}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs));
    await tester.tap(find.text('Kilo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Fazla kilolu için 100.4 kg\'a 0.2 kg kaldı'), findsOneWidget);
    await tester.tap(find.textContaining('kiloyu gir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('kgField')), '100,4');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Yeni sınıf: Fazla kilolu!'), findsOneWidget);
    final seen = <String?>{};
    while (find.text('Elhamdülillah').evaluate().isNotEmpty) {
      seen.addAll(find.textContaining('Yeni').evaluate().map((e) => (e.widget as Text).data));
      await tester.tap(find.text('Elhamdülillah').last);
      await tester.pumpAndSettle();
    }
    // Tartıdan gelen rozetler de kutlanır, sırayla.
    expect(seen, containsAll(['Yeni sınıf: Fazla kilolu!', 'Yeni rozet: −5 kg', 'Yeni rozet: Obeziteye veda']));
    expect(find.textContaining('Normal için 83.7 kg\'a 16.7 kg kaldı'), findsOneWidget);
  });

  testWidgets('önceki tartıdan fazlaysa kilo aldın uyarısı çıkar, 2 hane saklanır', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({
      'setupDone': true,
      'diyanetSyncedOn': dateKey(nowTr()),
      'weights': '{"2020-01-01": 104.5}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs));
    await tester.tap(find.text('Kilo'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('kiloyu gir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('kgField')), '104,85');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Kilo aldın: +0.35 kg'), findsOneWidget);
    await tester.tap(find.text('Anladım'));
    await tester.pumpAndSettle();
    expect(find.text('104.85'), findsWidgets);
    expect(find.textContaining('Bugün dikkat'), findsOneWidget);
  });

  testWidgets('kitaplık: Risale rafı ve Satranç hazır; sayfa girilir, bitince Bitirdiklerim\'e geçer', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs));
    await tester.tap(find.text('Kitaplar'));
    await tester.pumpAndSettle();
    expect(find.text('Risale-i Nur Külliyatı'), findsOneWidget);
    expect(find.text('Sözler'), findsWidgets);
    expect(find.text('Satranç'), findsWidgets);
    await tester.tap(find.text('Satranç').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pageField')), '42');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Sayfa 42'), findsOneWidget);
    await tester.tap(find.text('Satranç').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bitti olarak işaretle'));
    await tester.pumpAndSettle();
    expect(find.text('1 kitap bitti · 0 kitap okunuyor'), findsOneWidget);
    expect(prefs.getString('books'), contains('"finishedOn":"${dateKey(nowTr())}"'));
  });

  testWidgets('öğün satırındaki tarif düğmesi Mutfak\'ı o öğünle açar', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs, day: DateTime(2027, 1, 8)));
    await tester.pump();
    await tester.scrollUntilVisible(find.byTooltip('Tarifler'), 200,
        scrollable: find.descendant(of: find.byType(TodayScreen), matching: find.byType(Scrollable)).first);
    await tester.tap(find.byTooltip('Tarifler').first);
    await tester.pumpAndSettle();
    expect(find.text('Keto mutfak'), findsOneWidget);
    final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '1. öğün'));
    expect(chip.selected, isTrue);
  });

  testWidgets('bildirim izni kapalıysa uyarı ve aç düğmesi görünür', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs, notifier: _OffNotifier()));
    await tester.pumpAndSettle();
    expect(find.text('Bildirimler kapalı, tartı hatırlatması gelmez.'), findsOneWidget);
    expect(find.text('Aç'), findsOneWidget);
  });

  testWidgets('tarife yıldız verilir, kartta görünür, Denediklerim filtresinde çıkar', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs));
    await tester.tap(find.text('Mutfak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menemen'));
    await tester.pumpAndSettle();
    expect(find.text('Denedin mi? Puan ver'), findsOneWidget);
    await tester.tap(find.byKey(const Key('star4')));
    await tester.pumpAndSettle();
    expect(find.text('Puanın: Çok güzel'), findsOneWidget);
    expect(prefs.getString('recipeRatings'), '{"menemen":4}');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('★★★★'), findsOneWidget);
    await tester.ensureVisible(find.text('Denediklerim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Denediklerim'));
    await tester.pumpAndSettle();
    expect(find.text('Menemen'), findsOneWidget);
    expect(find.text('Sucuklu yumurta'), findsNothing);
    await tester.tap(find.text('Denediklerim'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('recipeSearch')), 'karides');
    await tester.pumpAndSettle();
    expect(find.text('Karides güveç'), findsOneWidget);
    expect(find.text('Menemen'), findsNothing);
    await tester.enterText(find.byKey(const Key('recipeSearch')), 'pizza');
    await tester.pumpAndSettle();
    expect(find.text('"pizza" için tarif bulunamadı.'), findsOneWidget);
  });

  testWidgets('sınav: ALES hedef net, tarihli deneme, hedefe kalan', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs));
    await tester.tap(find.text('Sınav'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('setTarget')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('targetField')), '80');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ilk denemeni gir'), findsOneWidget);
    await tester.tap(find.byKey(const Key('addAttempt')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('net0')), '35,25');
    await tester.enterText(find.byKey(const Key('net1')), '60');
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    expect(find.textContaining('0 ile 50'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('net1')), '30,5');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('65.75'), findsOneWidget);
    expect(find.text('Hedef 80 net · 14.25 net kaldı'), findsOneWidget);
    expect(prefs.getString('exam:ales'), contains('"date":"${dateKey(nowTr())}"'));
    await tester.tap(find.text('YDS'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Henüz deneme yok'), findsOneWidget);
  });

  testWidgets('eski tartıya dokununca düzenlenir', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({
      'setupDone': true,
      'diyanetSyncedOn': dateKey(nowTr()),
      'weights': '{"2026-11-20": 105.2}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs));
    await tester.tap(find.text('Kilo'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('105.2 kg'), 300,
        scrollable: find.descendant(of: find.byType(WeightScreen), matching: find.byType(Scrollable)).first);
    await tester.drag(find.byType(WeightScreen), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('105.2 kg'));
    await tester.pumpAndSettle();
    expect(find.text('Tartıyı düzenle'), findsOneWidget);
    expect(find.text('105,2'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('kgField')), '105,05');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(prefs.getString('weights'), '{"2026-11-20":105.05}');
  });

  testWidgets('su sekmesi: hedef son tartıdan, + ile bardak eklenir', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({
      'setupDone': true,
      'diyanetSyncedOn': dateKey(nowTr()),
      'weights': '{"2026-12-01": 105.5, "2026-12-05": 103.6}',
      'water:2026-11-01': 10,
      'water:2026-11-02': 490,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs));
    await tester.pump();
    await tester.tap(find.text('Su'));
    await tester.pumpAndSettle();
    final tab = find.byType(WaterScreen);
    expect(find.descendant(of: tab, matching: find.textContaining('son tartı 103.6 kg')), findsOneWidget);
    await tester.tap(find.descendant(of: tab, matching: find.byTooltip('Bir bardak içtim')));
    await tester.pump();
    expect(find.descendant(of: tab, matching: find.text('Su · 1 / ${waterTargetOn(prefs, todayTr(), 103.6)} bardak')), findsOneWidget);
    expect(prefs.getInt('water:${dateKey(nowTr())}'), 1);
    expect(find.descendant(of: tab, matching: find.text('100.2 litre')), findsOneWidget); // 501 bardak × 200 ml
    expect(find.descendant(of: tab, matching: find.textContaining('1 Kasım 2026')), findsWidgets);
    expect(prefs.getString('badgeDates'), contains('100 litre'));
    await tester.scrollUntilVisible(find.text('Magnezyum'), 200,
        scrollable: find.descendant(of: tab, matching: find.byType(Scrollable)).first);
    await tester.tap(find.text('Magnezyum'));
    await tester.pump();
    expect(prefs.getStringList('elektrolit:${dateKey(nowTr())}'), ['Magnezyum']);
  });

}

class _OffNotifier extends Notifier {
  @override
  Future<bool> enabled() async => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<int> scheduleWeek() async => 0;
}
