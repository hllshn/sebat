import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/main.dart';
import 'package:sebat/notify/notifier.dart';
import 'package:sebat/today/today_screen.dart';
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
    expect(find.text('Harika! −0.7 kg. Devam!'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('104.8 kg'), 300, scrollable: find.descendant(of: find.byType(WeightScreen), matching: find.byType(Scrollable)).first);
    expect(find.text('104.8 kg'), findsOneWidget); // günlük kayıt satırı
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
    await tester.tap(find.text('105.2 kg'));
    await tester.pumpAndSettle();
    expect(find.text('Tartıyı düzenle'), findsOneWidget);
    expect(find.text('105,2'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('kgField')), '105,05');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(prefs.getString('weights'), '{"2026-11-20":105.05}');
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
