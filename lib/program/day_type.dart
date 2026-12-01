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

// shortcut: Diyanet önbelleği yoksa kullanılan sabit Ramazan 1448 tarihleri; Diyanet hicri tarihi varsa o geçerli.
final _ramadanStart = DateTime(2027, 2, 8);
final _ramadanEnd = DateTime(2027, 3, 9);
final _bayramEnd = DateTime(2027, 3, 12);

final _bayramHijri = RegExp(r'^[123] Şevval');

DayType dayTypeFor(DateTime day, String? hijri) {
  final d = DateTime(day.year, day.month, day.day);
  final bool ramadan, bayram;
  if (hijri != null) {
    ramadan = hijri.contains('Ramazan');
    bayram = _bayramHijri.hasMatch(hijri);
  } else {
    ramadan = !d.isBefore(_ramadanStart) && !d.isAfter(_ramadanEnd);
    bayram = d.isAfter(_ramadanEnd) && !d.isAfter(_bayramEnd);
  }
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
