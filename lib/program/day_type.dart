import 'package:shared_preferences/shared_preferences.dart';

import '../core/clock.dart';

enum DayType {
  pazartesiOruc('Pazartesi · Oruç'),
  sali('Spor günü'),
  normal('Normal gün'),
  persembe('Oruç · Spor günü'),
  cumartesi('Cumartesi · Spor'),
  pazar('Pazar · Dr. Forte'),
  ramazanNormal('Ramazan'),
  ramazanSpor('Ramazan · Spor'),
  ramazanPazar('Ramazan · Dr. Forte'),
  bayram('Ramazan Bayramı');

  const DayType(this.label);
  final String label;

  bool get isRamadan => this == ramazanNormal || this == ramazanSpor || this == ramazanPazar;
}

/// Ramazan 1448'in Diyanet takvimine göre ilk günü; kullanıcı uygulamadan değiştirebilir.
final defaultRamadanStart = DateTime(2027, 2, 8);

DateTime ramadanStartOf(SharedPreferences p) {
  final s = p.getString('ramadanStart');
  return s == null ? defaultRamadanStart : DateTime.parse(s);
}

Future<void> setRamadanStart(SharedPreferences p, DateTime d) => p.setString('ramadanStart', dateKey(d));

final _bayramHijri = RegExp(r'^[123] Şevval');

/// Ramazan, girilen başlangıçtan itibaren 30 gün; sonraki 3 gün bayram.
/// Diyanet hicri tarihi "1-3 Şevval" diyorsa (29 günlük ay) bayram ondan bilinir.
DayType dayTypeFor(DateTime day, String? hijri, {DateTime? ramadanStart}) {
  final d = DateTime.utc(day.year, day.month, day.day);
  final s = ramadanStart ?? defaultRamadanStart;
  final i = d.difference(DateTime.utc(s.year, s.month, s.day)).inDays;
  final hijriBayram = hijri != null && _bayramHijri.hasMatch(hijri);
  final bayram = hijriBayram || (hijri == null && i >= 30 && i < 33);
  final ramadan = !bayram && i >= 0 && i < 30;
  if (bayram) return DayType.bayram;
  final w = d.weekday;
  if (ramadan) {
    if (w == DateTime.sunday) return DayType.ramazanPazar;
    if (w == DateTime.tuesday || w == DateTime.thursday || w == DateTime.saturday) return DayType.ramazanSpor;
    return DayType.ramazanNormal;
  }
  return switch (w) {
    DateTime.monday => DayType.pazartesiOruc,
    DateTime.tuesday => DayType.sali,
    DateTime.thursday => DayType.persembe,
    DateTime.saturday => DayType.cumartesi,
    DateTime.sunday => DayType.pazar,
    _ => DayType.normal,
  };
}
