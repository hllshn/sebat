import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/program/done_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('işaretle / geri al, günler birbirinden bağımsız', () async {
    SharedPreferences.setMockInitialValues({});
    final s = DoneStore(await SharedPreferences.getInstance());
    final d1 = DateTime(2026, 12, 4), d2 = DateTime(2026, 12, 5);
    await s.toggle(d1, 'kuran');
    expect(s.doneOn(d1), {'kuran'});
    expect(s.doneOn(d2), isEmpty);
    await s.toggle(d1, 'kuran');
    expect(s.doneOn(d1), isEmpty);
  });
}
