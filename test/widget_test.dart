import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/main.dart';
import 'package:sebat/notify/notifier.dart';
import 'package:sebat/prayer/prayer_repo.dart';
import 'package:sebat/today/today_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('uygulama 3 sekme ve bugünün programıyla açılır', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs, day: DateTime(2026, 12, 4)));
    await tester.pump();
    expect(find.text('Bugün'), findsWidgets);
    expect(find.text('Kilo'), findsOneWidget);
    expect(find.text('Mutfak'), findsOneWidget);
    expect(find.text('Uyanış, sabah namazı'), findsOneWidget);
  });

  testWidgets('kilo girişi: hatalı değerde alan altında uyarı, virgüllü değer kaydedilir', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs));
    await tester.tap(find.text('Kilo'));
    await tester.pumpAndSettle();
    expect(find.text('105.5'), findsOneWidget);
    await tester.tap(find.text('Bugünkü kiloyu gir'));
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
  });

  testWidgets('öğün satırındaki tarif düğmesi Mutfak\'ı o öğünle açar', (tester) async {
    initClock();
    SharedPreferences.setMockInitialValues({'setupDone': true, 'diyanetSyncedOn': dateKey(nowTr())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SebatApp(prefs: prefs, day: DateTime(2026, 12, 4)));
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
    expect(find.text('Bildirimler kapalı, hatırlatmalar gelmez.'), findsOneWidget);
    expect(find.text('Aç'), findsOneWidget);
  });
}

class _OffNotifier extends Notifier {
  @override
  Future<bool> enabled() async => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<int> scheduleWeek(PrayerRepo repo) async => 0;
}
