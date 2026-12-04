// docs/PROGRAM.md tablolarının kod hâli. Saatler orada değişirse burada da değişir.
import 'package:timezone/timezone.dart' as tz;

import '../core/clock.dart';
import '../prayer/day_times.dart';
import 'day_type.dart';
import 'models.dart';
import 'schedule.dart';

class DayBuilder {
  DayBuilder(this.day, this.t);
  final DateTime day;
  final DayTimes t;
  final List<Item> _items = [];

  List<Item> get items {
    // Sıralama kararlı olsun: aynı saatteki maddeler eklenme sırasını korur.
    final indexed = _items.asMap().entries.toList()
      ..sort((a, b) {
        final c = a.value.start.compareTo(b.value.start);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    return sequenced([for (final e in indexed) e.value]);
  }

  tz.TZDateTime c(int h, int m) => trAt(day, h, m);

  void add(String title, SlotKind kind, tz.TZDateTime start, {int? min, Meal? meal, String? id}) {
    final hhmm = '${start.hour.toString().padLeft(2, '0')}${start.minute.toString().padLeft(2, '0')}';
    _items.add(Item(
      id: id ?? '${kind.name}-$hhmm',
      title: title,
      kind: kind,
      start: start,
      duration: min == null ? null : Duration(minutes: min),
      meal: meal,
    ));
  }
}

/// Namaz ve öğün bloğun içinde kalırsa ne kadar yer kaplar.
Duration _occupies(Item i) => switch (i.kind) {
      SlotKind.namaz => const Duration(minutes: 15),
      SlotKind.ogun => const Duration(minutes: 20),
      _ => Duration.zero,
    };

/// Saat sabit bloklar (İş, Aile vakti, Oyun…) vakte göre kayan namaz ve öğünlerle çakışmasın:
/// blok araya giren maddede kesilir, kalan süre "(devam)" olarak ondan sonra sürer.
/// [items] başlangıca göre sıralı olmalı.
List<Item> sequenced(List<Item> items) {
  final out = <Item>[];
  for (var k = 0; k < items.length; k++) {
    final it = items[k];
    if (it.duration == null) {
      out.add(it);
      continue;
    }
    final e = it.end;
    var s = it.start;
    var part = 0;
    void piece(tz.TZDateTime from, tz.TZDateTime to) {
      if (to.difference(from).inMinutes < 10) return;
      out.add(Item(
        id: part == 0 ? it.id : '${it.id}-$part',
        title: part == 0 ? it.title : '${it.title} (devam)',
        kind: it.kind,
        start: from,
        duration: to.difference(from),
        meal: it.meal,
      ));
      part++;
    }

    for (final j in items.skip(k + 1)) {
      if (!j.start.isBefore(e)) break;
      if (j.start.isAfter(s)) piece(s, j.start);
      final jEnd = j.duration == null ? j.start.add(_occupies(j)) : j.end;
      if (jEnd.isAfter(s)) s = jEnd;
      if (!s.isBefore(e)) break;
    }
    if (s.isBefore(e)) piece(s, e);
  }
  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}

tz.TZDateTime _later(tz.TZDateTime a, tz.TZDateTime b) => a.isAfter(b) ? a : b;

void _sahur(DayBuilder b) =>
    b.add('Sahur', SlotKind.ogun, b.t.imsak.subtract(const Duration(minutes: 35)), meal: Meal.sahur, id: 'sahur');

void _morning(DayBuilder b, {int napEndHour = 8, int napEndMin = 30}) {
  final t = b.t;
  b.add('Uyanış, sabah namazı', SlotKind.namaz, t.imsak.add(const Duration(minutes: 10)), id: 'namaz-sabah');
  final kuran = t.imsak.add(const Duration(minutes: 25));
  b.add('Kuran', SlotKind.kuran, kuran, min: 30, id: 'kuran');
  final kitap = kuran.add(const Duration(minutes: 30));
  final napStart = t.gunes.add(const Duration(minutes: 10));
  var kitapEnd = kitap.add(const Duration(minutes: 35));
  if (napStart.isBefore(kitapEnd)) kitapEnd = napStart;
  final kitapMin = kitapEnd.difference(kitap).inMinutes;
  if (kitapMin > 0) b.add('Kitap', SlotKind.kitap, kitap, min: kitapMin, id: 'kitap');
  final napEnd = b.c(napEndHour, napEndMin);
  final napMin = napEnd.difference(napStart).inMinutes;
  if (napMin >= 20) b.add('Sabah uykusu', SlotKind.uyku, napStart, min: napMin, id: 'sabah-uykusu');
}

/// Öğle namazı kaylule bitince (13:00) ya da vakit girince, hangisi geç ise.
tz.TZDateTime _ogle(DayBuilder b) {
  final at = _later(b.t.ogle, b.c(13, 0));
  b.add('Öğle namazı', SlotKind.namaz, at, id: 'namaz-ogle');
  return at;
}

void _kaylule(DayBuilder b) => b.add('Kaylule', SlotKind.uyku, b.c(12, 0), min: 60, id: 'kaylule');

void _ikindiAksam(DayBuilder b, {bool iftar = false, bool hafifIftar = false}) {
  b.add('İkindi namazı', SlotKind.namaz, b.t.ikindi, id: 'namaz-ikindi');
  if (iftar) {
    b.add(hafifIftar ? 'Hafif iftar' : 'İftar', SlotKind.ogun, b.t.aksam, meal: Meal.iftar, id: 'iftar');
    b.add('Akşam namazı', SlotKind.namaz, b.t.aksam.add(const Duration(minutes: 10)), id: 'namaz-aksam');
  } else {
    b.add('Akşam namazı', SlotKind.namaz, b.t.aksam, id: 'namaz-aksam');
  }
}

/// Hafta içi iş düzeni; öğün1=false ise (oruç) öğle öğünü yok.
void _work(DayBuilder b, {bool ogun1 = true}) {
  b.add('Hazırlık (su, sade kahve)', SlotKind.diger, b.c(8, 30), id: 'hazirlik');
  b.add('İş', SlotKind.is_, b.c(9, 0), min: 180);
  _kaylule(b);
  final ogle = _ogle(b);
  if (ogun1) b.add('1. öğün', SlotKind.ogun, ogle.add(const Duration(minutes: 10)), meal: Meal.ogun1, id: 'ogun1');
  b.add('İş', SlotKind.is_, b.c(13, 30), min: 270);
}

void _ales(DayBuilder b, tz.TZDateTime at, [int min = 60]) =>
    b.add('ALES · ${alesSubject(b.day.weekday)}', SlotKind.ales, at, min: min, id: 'ales');

/// Oyun, 23:00 uykusuna kadar sığdığı kadar (en fazla 45 dk); 15 dk'dan azsa o gün yok.
void _oyunUntilSleep(DayBuilder b, tz.TZDateTime start) {
  final left = b.c(23, 0).difference(start).inMinutes;
  if (left >= 15) b.add('Oyun', SlotKind.oyun, start, min: left < 45 ? left : 45, id: 'oyun');
}

void _sleep(DayBuilder b) => b.add('Uyku', SlotKind.uyku, b.c(23, 0), id: 'uyku');

/// Spor akşamı (Salı, Perşembe, Cumartesi): 19:15 spor, 20:45 yatsı, ardından protein, Risale, oyun.
void _sporEvening(DayBuilder b) {
  b.add('Spor', SlotKind.spor, b.c(19, 15), min: 75, id: 'spor');
  b.add('Yatsı namazı', SlotKind.namaz, b.c(20, 45), id: 'namaz-yatsi');
  b.add('Proteinli küçük öğün', SlotKind.ogun, b.c(20, 55), meal: Meal.sporSonrasi, id: 'protein');
}

void fillTemplate(DayBuilder b, DayType type) {
  final t = b.t;
  void yatsi() => b.add('Yatsı namazı', SlotKind.namaz, t.yatsi, id: 'namaz-yatsi');
  switch (type) {
    case DayType.normal:
      _morning(b);
      _work(b);
      _ikindiAksam(b);
      b.add('Aile vakti', SlotKind.aile, b.c(18, 0), min: 60);
      b.add('2. öğün', SlotKind.ogun, b.c(18, 45), meal: Meal.ogun2, id: 'ogun2');
      yatsi();
      b.add('Risale-i Nur', SlotKind.risale, b.c(19, 15), min: 40, id: 'risale');
      b.add('Oyun', SlotKind.oyun, b.c(20, 0), min: 45, id: 'oyun');
      _ales(b, b.c(20, 45));
      b.add('Aile vakti', SlotKind.aile, b.c(21, 45), min: 75);
    case DayType.sali:
      _morning(b);
      _work(b);
      _ikindiAksam(b);
      b.add('Hafif öğün', SlotKind.ogun, b.c(17, 30), meal: Meal.hafif, id: 'hafif');
      _ales(b, b.c(18, 0));
      _sporEvening(b);
      b.add('Risale-i Nur', SlotKind.risale, b.c(21, 0), min: 40, id: 'risale');
      b.add('Oyun', SlotKind.oyun, b.c(21, 45), min: 45, id: 'oyun');
    case DayType.pazartesiOruc:
      _sahur(b);
      _morning(b);
      _work(b, ogun1: false);
      _ikindiAksam(b, iftar: true);
      b.add('Aile vakti', SlotKind.aile, b.c(18, 0), min: 60);
      yatsi();
      b.add('Risale-i Nur', SlotKind.risale, b.c(19, 15), min: 40, id: 'risale');
      b.add('Oyun', SlotKind.oyun, b.c(20, 0), min: 45, id: 'oyun');
      _ales(b, b.c(20, 45));
      b.add('Aile vakti', SlotKind.aile, b.c(21, 45), min: 75);
    case DayType.persembe:
      _sahur(b);
      _morning(b);
      _work(b, ogun1: false);
      _ikindiAksam(b, iftar: true);
      _ales(b, b.c(18, 0));
      _sporEvening(b);
      b.add('Risale-i Nur', SlotKind.risale, b.c(21, 0), min: 40, id: 'risale');
      b.add('Oyun', SlotKind.oyun, b.c(21, 45), min: 45, id: 'oyun');
    case DayType.cumartesi:
      _morning(b, napEndHour: 9, napEndMin: 0);
      _ales(b, b.c(9, 30));
      b.add('Aile vakti (ev işleri, dışarı)', SlotKind.aile, b.c(10, 30), min: 90);
      _kaylule(b);
      final ogle = _ogle(b);
      b.add('1. öğün', SlotKind.ogun, ogle.add(const Duration(minutes: 10)), meal: Meal.ogun1, id: 'ogun1');
      b.add('Risale-i Nur', SlotKind.risale, b.c(14, 0), min: 40, id: 'risale');
      b.add('Oyun', SlotKind.oyun, b.c(15, 0), min: 45, id: 'oyun');
      b.add('Aile vakti, haftalık keto alışverişi', SlotKind.aile, b.c(16, 0), min: 120);
      _ikindiAksam(b);
      b.add('Hafif öğün', SlotKind.ogun, b.c(18, 15), meal: Meal.hafif, id: 'hafif');
      _sporEvening(b);
    case DayType.pazar:
      _morning(b);
      b.add('Dr. Forte', SlotKind.drForte, b.c(9, 0), min: 180);
      _kaylule(b);
      final ogle = _ogle(b);
      b.add('1. öğün', SlotKind.ogun, ogle.add(const Duration(minutes: 10)), meal: Meal.ogun1, id: 'ogun1');
      b.add('Dr. Forte', SlotKind.drForte, b.c(13, 30), min: 300);
      _ikindiAksam(b);
      b.add('2. öğün', SlotKind.ogun, b.c(18, 30), meal: Meal.ogun2, id: 'ogun2');
      yatsi();
      b.add('Risale-i Nur', SlotKind.risale, b.c(19, 30), min: 40, id: 'risale');
      b.add('Oyun', SlotKind.oyun, b.c(20, 15), min: 45, id: 'oyun');
      _ales(b, b.c(21, 0));
      b.add('Haftalık değerlendirme', SlotKind.diger, b.c(22, 0), min: 15, id: 'degerlendirme');
      b.add('Aile vakti', SlotKind.aile, b.c(22, 15), min: 45);
    case DayType.ramazanNormal:
    case DayType.ramazanPazar:
      _sahur(b);
      _morning(b);
      if (type == DayType.ramazanPazar) {
        b.add('Dr. Forte', SlotKind.drForte, b.c(9, 0), min: 180);
        _kaylule(b);
        _ogle(b);
        b.add('Dr. Forte', SlotKind.drForte, b.c(13, 30), min: t.aksam.difference(b.c(13, 30)).inMinutes);
      } else {
        _work(b, ogun1: false);
      }
      _ikindiAksam(b, iftar: true);
      final aile = t.aksam.add(const Duration(minutes: 20));
      b.add('Aile vakti', SlotKind.aile, aile, min: t.yatsi.difference(aile).inMinutes);
      b.add('Yatsı ve teravih', SlotKind.namaz, t.yatsi, min: 40, id: 'namaz-yatsi');
      // Teravih bitince sırayla: Risale → ALES → (Pazar: değerlendirme) → oyun, 23:00'e sığdığı kadar.
      var next = _later(b.c(20, 0), t.yatsi.add(const Duration(minutes: 40)));
      b.add('Risale-i Nur', SlotKind.risale, next, min: 40, id: 'risale');
      next = next.add(const Duration(minutes: 40));
      _ales(b, next);
      next = next.add(const Duration(minutes: 60));
      if (type == DayType.ramazanPazar) {
        b.add('Haftalık değerlendirme', SlotKind.diger, next, min: 15, id: 'degerlendirme');
        next = next.add(const Duration(minutes: 15));
      }
      _oyunUntilSleep(b, next);
    case DayType.ramazanSpor:
      _sahur(b);
      final saturday = b.day.weekday == DateTime.saturday;
      if (saturday) {
        _morning(b, napEndHour: 9, napEndMin: 0);
        b.add('Aile vakti', SlotKind.aile, b.c(9, 30), min: 150);
        _kaylule(b);
        _ogle(b);
        b.add('Aile vakti', SlotKind.aile, b.c(13, 30), min: 240);
      } else {
        _morning(b);
        _work(b, ogun1: false);
      }
      _ikindiAksam(b, iftar: true, hafifIftar: true);
      // ALES iftardan 15 dk sonra, spordan önce; 30 dk'dan az yer kalırsa (Ramazan sonu) teravihten sonraya, oyunun yerine.
      final alesStart = t.aksam.add(const Duration(minutes: 15));
      final window = b.c(19, 10).difference(alesStart).inMinutes;
      if (window >= 30) _ales(b, alesStart, window < 55 ? window : 55);
      b.add('Spor', SlotKind.spor, b.c(19, 15), min: 75, id: 'spor');
      b.add('Proteinli öğün', SlotKind.ogun, b.c(20, 45), meal: Meal.sporSonrasi, id: 'protein');
      b.add('Yatsı ve teravih (evde)', SlotKind.namaz, b.c(20, 50), min: 40, id: 'namaz-yatsi');
      b.add('Risale-i Nur', SlotKind.risale, b.c(21, 30), min: 40, id: 'risale');
      if (window >= 30) {
        b.add('Oyun', SlotKind.oyun, b.c(22, 10), min: 45, id: 'oyun');
      } else {
        _ales(b, b.c(22, 10), 45);
      }
    case DayType.bayram:
      _morning(b, napEndHour: 9, napEndMin: 0);
      b.add('Aile vakti (bayramlaşma)', SlotKind.aile, b.c(9, 30), min: 150);
      _kaylule(b);
      final ogle = _ogle(b);
      b.add('1. öğün', SlotKind.ogun, ogle.add(const Duration(minutes: 10)), meal: Meal.ogun1, id: 'ogun1');
      b.add('Aile vakti', SlotKind.aile, b.c(13, 30), min: 270);
      _ikindiAksam(b);
      b.add('2. öğün', SlotKind.ogun, b.c(18, 45), meal: Meal.ogun2, id: 'ogun2');
      yatsi();
      b.add('Risale-i Nur', SlotKind.risale, b.c(19, 15), min: 40, id: 'risale');
      b.add('Oyun', SlotKind.oyun, b.c(20, 0), min: 45, id: 'oyun');
      b.add('Aile vakti', SlotKind.aile, b.c(20, 45), min: 135);
  }
  _sleep(b);
}
