import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/prayer/prayer_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(initClock);
  final fixture = File('test/fixtures/diyanet_kayseri.json').readAsStringSync();

  Future<PrayerRepo> repo(http.Client c) async {
    SharedPreferences.setMockInitialValues({});
    return PrayerRepo(await SharedPreferences.getInstance(), client: c);
  }

  test('sync başarılı olunca Diyanet vakitleri kullanılır', () async {
    final r = await repo(MockClient((_) async => http.Response.bytes(fixtureBytes(fixture), 200)));
    expect(await r.sync(), isTrue);
    expect(r.forDay(DateTime(2026, 12, 4)).fromDiyanet, isTrue);
  });

  test('hata durumunda önbellek korunur, önbelleksiz gün hesaplanır', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await PrayerRepo(prefs, client: MockClient((_) async => http.Response.bytes(fixtureBytes(fixture), 200))).sync();
    for (final bad in <MockClient>[
      MockClient((_) async => throw const SocketException('yok')),
      MockClient((_) async => http.Response('hata', 500)),
      MockClient((_) async => http.Response('<html>', 200)),
    ]) {
      final r = PrayerRepo(prefs, client: bad);
      await prefs.remove('diyanetSyncedOn');
      expect(await r.sync(), isFalse);
      expect(r.forDay(DateTime(2026, 12, 4)).fromDiyanet, isTrue);
      expect(r.forDay(DateTime(2027, 1, 20)).fromDiyanet, isFalse);
    }
  });

  test('sync günde bir kez ağa çıkar', () async {
    var calls = 0;
    final r = await repo(MockClient((_) async {
      calls++;
      return http.Response.bytes(fixtureBytes(fixture), 200);
    }));
    await r.sync();
    await r.sync();
    expect(calls, 1);
  });
}

List<int> fixtureBytes(String s) => utf8.encode(s);
