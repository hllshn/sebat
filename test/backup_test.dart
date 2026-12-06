import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/backup/backup.dart';
import 'package:sebat/core/clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(initClock);

  test('yedek: bütün tipler gidip gelir, önbellek yedeğe girmez, eski veri silinir', () async {
    SharedPreferences.setMockInitialValues({
      'weights': '{"2026-12-01":103.6}',
      'water:2026-12-06': 7,
      'setupDone': true,
      'done:2026-12-06': ['kuran', 'spor'],
      'ratio': 0.5,
      'diyanet:2026-12-06': '{}',
    });
    final p = await SharedPreferences.getInstance();
    final json = exportJson(p);
    expect(json, isNot(contains('diyanet:')));

    await p.setInt('water:2026-12-07', 99); // yedekten sonra eklenen, yüklemede gitmeli
    expect(await importJson(p, json), 5);
    expect(p.getString('weights'), '{"2026-12-01":103.6}');
    expect(p.getInt('water:2026-12-06'), 7);
    expect(p.getBool('setupDone'), isTrue);
    expect(p.getStringList('done:2026-12-06'), ['kuran', 'spor']);
    expect(p.getDouble('ratio'), 0.5);
    expect(p.containsKey('water:2026-12-07'), isFalse);
    expect(p.getString('diyanet:2026-12-06'), '{}'); // önbelleğe dokunulmaz
  });

  test('bozuk ya da başka dosya veriye dokunmaz', () async {
    SharedPreferences.setMockInitialValues({'water:2026-12-06': 7});
    final p = await SharedPreferences.getInstance();
    for (final bad in ['merhaba', '{"app":"baska","data":{}}', '{"app":"sebat","data":{"x":{"y":1}}}']) {
      await expectLater(importJson(p, bad), throwsFormatException);
    }
    expect(p.getInt('water:2026-12-06'), 7);
  });
}
