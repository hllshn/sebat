import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/prayer/day_times.dart';

String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

void main() {
  setUpAll(initClock);
  final fixture = File('test/fixtures/diyanet_kayseri.json').readAsStringSync();

  test('parseDiyanet 4 Aralık vakitlerini ve hicri tarihi okur', () {
    final d = parseDiyanet(fixture).firstWhere((e) => dateKey(e.imsak) == '2026-12-04');
    expect([hm(d.imsak), hm(d.gunes), hm(d.ogle), hm(d.ikindi), hm(d.aksam), hm(d.yatsi)],
        ['06:05', '07:33', '12:33', '15:02', '17:24', '18:46']);
    expect(d.hijri, '25 Cemaziyelahir 1448');
    expect(d.fromDiyanet, isTrue);
  });

  test('hesaplanan vakitler Diyanet ile en fazla 3 dk farklı', () {
    for (final d in parseDiyanet(fixture)) {
      final c = calculateTimes(d.imsak);
      final pairs = {
        'imsak': [c.imsak, d.imsak], 'gunes': [c.gunes, d.gunes], 'ogle': [c.ogle, d.ogle],
        'ikindi': [c.ikindi, d.ikindi], 'aksam': [c.aksam, d.aksam], 'yatsi': [c.yatsi, d.yatsi],
      };
      pairs.forEach((name, p) {
        expect(p[0].difference(p[1]).inMinutes.abs(), lessThanOrEqualTo(3),
            reason: '${dateKey(d.imsak)} $name hesap ${hm(p[0])} / Diyanet ${hm(p[1])}');
      });
      expect(c.fromDiyanet, isFalse);
    }
  });

  test('parseDiyanet bozuk veride FormatException atar', () {
    expect(() => parseDiyanet('<html>'), throwsFormatException);
    expect(() => parseDiyanet('[{"MiladiTarihKisa":"04.12.2026"}]'), throwsFormatException);
  });

  test('DayTimes json gidiş-dönüş', () {
    final d = parseDiyanet(fixture).first;
    final back = DayTimes.fromJson(d.toJson());
    expect(back.yatsi, d.yatsi);
    expect(back.hijri, d.hijri);
    expect(back.fromDiyanet, isTrue);
  });
}
