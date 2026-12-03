import 'package:timezone/timezone.dart' as tz;

enum SlotKind { namaz, ogun, kuran, kitap, risale, ales, oyun, spor, uyku, is_, aile, drForte, diger }

enum Meal {
  sahur('Sahur'),
  iftar('İftar'),
  ogun1('1. öğün'),
  ogun2('2. öğün'),
  hafif('Hafif öğün'),
  sporSonrasi('Spor sonrası'),

  /// Programda madde değil; haftada bir keto tatlı için Mutfak kategorisi.
  tatli('Tatlı');

  const Meal(this.label);
  final String label;
}

class Item {
  const Item({
    required this.id,
    required this.title,
    required this.kind,
    required this.start,
    this.duration,
    this.meal,
  });

  /// Gün içinde sabit kimlik (ör. "ales", "namaz-yatsi"); bildirim ve işaret için kullanılır.
  final String id;
  final String title;
  final SlotKind kind;
  final tz.TZDateTime start;
  final Duration? duration;
  final Meal? meal;

  tz.TZDateTime get end => duration == null ? start : start.add(duration!);

  @override
  String toString() => '$id@${start.hour}:${start.minute}';
}
