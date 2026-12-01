import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/main.dart';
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
}
