import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/prayer/day_times.dart';
import 'package:sebat/program/day_type.dart';
import 'package:sebat/program/models.dart';
import 'package:sebat/program/schedule.dart';

String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

void main() {
  setUpAll(initClock);
  late List<DayTimes> diyanet;
  setUpAll(() => diyanet = parseDiyanet(File('test/fixtures/diyanet_kayseri.json').readAsStringSync()));
  DayTimes times(DateTime d) => diyanet.firstWhere((e) => dateKey(e.imsak) == dateKey(d));
  List<Item> day(DateTime d) => buildDay(d, times(d), dayTypeFor(d, times(d).hijri));
  Item byId(List<Item> items, String id) => items.firstWhere((i) => i.id == id, orElse: () => throw 'yok: $id');

  group('Cuma 4 Aralık (normal gün)', () {
    final d = DateTime(2026, 12, 4);
    test('sabah zinciri ve namazlar vakte göre', () {
      final items = day(d);
      expect(hm(byId(items, 'namaz-sabah').start), '06:15');
      expect(hm(byId(items, 'kuran').start), '06:30');
      expect(byId(items, 'kuran').duration, const Duration(minutes: 30));
      expect(hm(byId(items, 'kitap').start), '07:00');
      final nap = byId(items, 'sabah-uykusu');
      expect([hm(nap.start), hm(nap.end)], ['07:43', '08:30']);
      expect(hm(byId(items, 'kaylule').start), '12:00');
      expect(hm(byId(items, 'namaz-ogle').start), '13:00');
      expect(hm(byId(items, 'namaz-ikindi').start), '15:02');
      expect(hm(byId(items, 'namaz-aksam').start), '17:24');
      expect(hm(byId(items, 'namaz-yatsi').start), '18:46');
      final ales = byId(items, 'ales');
      expect([ales.title, hm(ales.start)], ['ALES · Sözel', '20:45']);
    });
    test('sıralı, 06:00 öncesi madde yok, 5 namaz, aile vakti var', () {
      final items = day(d);
      for (var i = 1; i < items.length; i++) {
        expect(items[i].start.isBefore(items[i - 1].start), isFalse);
      }
      expect(items.where((i) => i.start.hour < 6), isEmpty);
      expect(items.where((i) => i.kind == SlotKind.namaz).length, 5);
      expect(items.any((i) => i.title == 'Aile vakti'), isTrue);
      expect(items.map((i) => i.id).toSet().length, items.length);
    });
  });

  test('Pazartesi oruç: sahur imsak-35, iftar akşamda, öğle öğünü yok', () {
    final d = DateTime(2026, 12, 7);
    final items = day(d);
    final sahur = byId(items, 'sahur');
    expect(sahur.start, times(d).imsak.subtract(const Duration(minutes: 35)));
    expect(sahur.meal, Meal.sahur);
    final iftar = byId(items, 'iftar');
    expect(iftar.start, times(d).aksam);
    expect(iftar.meal, Meal.iftar);
    expect(items.where((i) => i.meal == Meal.ogun1), isEmpty);
  });

  test('Salı spor: hafif öğün 17:30, ALES 18:00, spor 19:15-20:30, yatsı 20:45', () {
    final items = day(DateTime(2026, 12, 8));
    expect(items.firstWhere((i) => i.meal == Meal.hafif).start.hour, 17);
    final ales = byId(items, 'ales');
    expect([ales.title, hm(ales.start)], ['ALES · Sözel', '18:00']);
    final spor = byId(items, 'spor');
    expect([hm(spor.start), hm(spor.end)], ['19:15', '20:30']);
    expect(hm(byId(items, 'namaz-yatsi').start), '20:45');
  });

  test('güneş geç doğarsa (kısa kalan) sabah uykusu gösterilmez', () {
    final d = DateTime(2026, 12, 4);
    final t = times(d);
    final late = DayTimes(imsak: t.imsak, gunes: trAt(d, 8, 5), ogle: t.ogle, ikindi: t.ikindi, aksam: t.aksam, yatsi: t.yatsi);
    expect(buildDay(d, late, DayType.normal).where((i) => i.id == 'sabah-uykusu'), isEmpty);
  });

  test('gün tipi: hicri tarih ve yedek tarihler', () {
    expect(dayTypeFor(DateTime(2027, 2, 16), '9 Ramazan 1448'), DayType.ramazanSpor);
    expect(dayTypeFor(DateTime(2027, 2, 21), '14 Ramazan 1448'), DayType.ramazanPazar);
    expect(dayTypeFor(DateTime(2027, 3, 10), '1 Şevval 1448'), DayType.bayram);
    expect(dayTypeFor(DateTime(2027, 3, 13), '4 Şevval 1448'), DayType.cumartesi);
    expect(dayTypeFor(DateTime(2027, 2, 10), null), DayType.ramazanNormal);
    expect(dayTypeFor(DateTime(2027, 3, 11), null), DayType.bayram);
    expect(dayTypeFor(DateTime(2026, 12, 6), null), DayType.pazar);
    expect(dayTypeFor(DateTime(2026, 12, 10), '1 Receb 1448'), DayType.persembe);
    // Kullanıcının girdiği başlangıç geçerli: 3 Aralık Perşembe Ramazan değil, girilen tarihten itibaren Ramazan.
    expect(dayTypeFor(DateTime(2026, 12, 3), null), DayType.persembe);
    final start = DateTime(2027, 2, 9);
    expect(dayTypeFor(DateTime(2027, 2, 8), null, ramadanStart: start), DayType.pazartesiOruc);
    expect(dayTypeFor(DateTime(2027, 2, 9), null, ramadanStart: start), DayType.ramazanSpor);
    expect(dayTypeFor(DateTime(2027, 3, 10), null, ramadanStart: start), DayType.ramazanNormal);
    expect(dayTypeFor(DateTime(2027, 3, 11), null, ramadanStart: start), DayType.bayram);
    expect(dayTypeFor(DateTime(2027, 3, 10), '1 Şevval 1448', ramadanStart: start), DayType.bayram);
  });

  test('bayram: iş, ALES, Dr. Forte, spor yok', () {
    final d = DateTime(2027, 3, 10);
    final items = buildDay(d, calculateTimes(d), DayType.bayram);
    for (final k in [SlotKind.ales, SlotKind.is_, SlotKind.drForte, SlotKind.spor]) {
      expect(items.where((i) => i.kind == k), isEmpty, reason: k.name);
    }
    expect(items.where((i) => i.kind == SlotKind.namaz).length, 5);
  });

  test('her gün tipi 5 namaz içerir ve kimlikler tekil', () {
    final d = DateTime(2027, 2, 16);
    for (final type in DayType.values) {
      final items = buildDay(d, calculateTimes(d), type);
      expect(items.where((i) => i.kind == SlotKind.namaz).length, 5, reason: type.name);
      expect(items.map((i) => i.id).toSet().length, items.length, reason: type.name);
    }
  });

  test('ramazan spor günü: hafif iftar, ALES iftar+15 ile spor arasında, yatsı ve teravih spordan sonra', () {
    final d = DateTime(2027, 2, 16);
    final items = buildDay(d, calculateTimes(d), DayType.ramazanSpor);
    final ales = byId(items, 'ales');
    expect(ales.start, byId(items, 'iftar').start.add(const Duration(minutes: 15)));
    expect(ales.end.isAfter(trAt(d, 19, 10)), isFalse);
    expect(byId(items, 'iftar').meal, Meal.iftar);
    expect(byId(items, 'namaz-yatsi').start.isAfter(byId(items, 'spor').end), isTrue);
    expect(items.where((i) => i.meal == Meal.ogun1), isEmpty);
  });

  test('currentIndex', () {
    final d = DateTime(2026, 12, 4);
    final items = day(d);
    expect(currentIndex(items, trAt(d, 3, 0)), isNull);
    expect(items[currentIndex(items, trAt(d, 13, 5))!].id, 'namaz-ogle');
  });

  test('ALES dönüşümü', () {
    expect([for (var w = 1; w <= 7; w++) alesSubject(w)],
        ['Sayısal', 'Sözel', 'Soru çözümü', 'Sayısal', 'Sözel', 'Soru çözümü', 'Yabancı Dil']);
  });

  test('Ramazan akşamları gerçek vakitlerle çakışmaz (8 Şubat – 9 Mart)', () {
    const evening = {SlotKind.risale, SlotKind.ales, SlotKind.oyun, SlotKind.spor};
    for (var d = DateTime(2027, 2, 8); !d.isAfter(DateTime(2027, 3, 9)); d = DateTime(d.year, d.month, d.day + 1)) {
      final type = dayTypeFor(d, null);
      expect(type.name, startsWith('ramazan'), reason: dateKey(d));
      final items = buildDay(d, calculateTimes(d), type);
      final iftar = byId(items, 'iftar');
      final ales = byId(items, 'ales');
      expect(ales.start.isBefore(iftar.start.add(const Duration(minutes: 15))), isFalse,
          reason: '${dateKey(d)} ALES ${hm(ales.start)} iftar ${hm(iftar.start)}');
      final yatsi = byId(items, 'namaz-yatsi');
      final blocks = [...items.where((i) => evening.contains(i.kind)), yatsi];
      for (final a in blocks) {
        for (final b in blocks) {
          if (identical(a, b)) continue;
          final overlap = a.start.isBefore(b.end) && b.start.isBefore(a.end);
          expect(overlap, isFalse, reason: '${dateKey(d)} ${a.title} ${hm(a.start)}-${hm(a.end)} / ${b.title} ${hm(b.start)}-${hm(b.end)}');
        }
      }
      for (final i in items) {
        expect(i.end.isAfter(trAt(d, 23, 0)), isFalse, reason: '${dateKey(d)} ${i.title} 23:00 sonrası');
      }
    }
  });
}
