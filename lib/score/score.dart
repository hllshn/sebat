import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../books/book_store.dart';
import '../core/clock.dart';
import '../weight/weight_store.dart';

/// Madde kimliğine göre puan: ibadet ve emek isteyenler daha değerli.
int pointsFor(String id) {
  if (id.startsWith('namaz-')) return 10;
  if (id == 'spor') return 20;
  if (id == 'ales') return 15;
  if (id == 'kuran' || id == 'risale' || id == 'kitap') return 10;
  if (id == 'sahur' || id == 'iftar' || id.startsWith('ogun') || id == 'hafif' || id == 'protein') return 5;
  return 3;
}

/// Bütün maddeleri yapılmış gün bonusu.
const perfectBonus = 50;

const _levels = ['Mübtedi', 'Talip', 'Azimli', 'Gayretli', 'Sâlik', 'Sebatkâr', 'Muhlis', 'Kâmil'];
const pointsPerLevel = 400;

const _fiveNamaz = ['namaz-sabah', 'namaz-ogle', 'namaz-ikindi', 'namaz-aksam', 'namaz-yatsi'];

class Achievement {
  const Achievement(this.title, this.desc, this.icon, this.earned);
  final String title, desc;
  final IconData icon;
  final bool earned;
}

/// Puan ve rozetler; hepsi kayıtlı veriden hesaplanır, ayrı sayaç tutulmaz.
class Score {
  Score(this._prefs);
  final SharedPreferences _prefs;

  Map<String, Set<String>> _doneDays() => {
        for (final k in _prefs.getKeys())
          if (k.startsWith('done:')) k.substring(5): (_prefs.getStringList(k) ?? const []).toSet(),
      };

  Set<String> get perfectDays => (_prefs.getStringList('perfectDays') ?? const []).toSet();

  /// Gün tamamlanınca ekler, bir madde geri alınınca çıkarır. Yeni mükemmel gün olduysa true.
  Future<bool> markPerfect(DateTime day, bool perfect) async {
    final s = perfectDays;
    final changed = perfect ? s.add(dateKey(day)) : s.remove(dateKey(day));
    if (changed) await _prefs.setStringList('perfectDays', s.toList());
    return perfect && changed;
  }

  int dayPoints(DateTime day) {
    final done = _prefs.getStringList('done:${dateKey(day)}') ?? const [];
    return done.fold(0, (a, id) => a + pointsFor(id)) + (perfectDays.contains(dateKey(day)) ? perfectBonus : 0);
  }

  int get total =>
      _doneDays().values.fold(0, (a, s) => a + s.fold(0, (b, id) => b + pointsFor(id))) + perfectDays.length * perfectBonus;

  int get level => total ~/ pointsPerLevel + 1;
  String get levelName => _levels[(level - 1).clamp(0, _levels.length - 1)];
  double get levelProgress => (total % pointsPerLevel) / pointsPerLevel;

  /// Bugünden (bugün boşsa dünden) geriye, en az bir madde yapılmış kesintisiz gün sayısı.
  int streak(DateTime today) {
    final days = _doneDays();
    bool active(DateTime d) => days[dateKey(d)]?.isNotEmpty ?? false;
    var d = DateTime(today.year, today.month, today.day);
    if (!active(d)) d = DateTime(d.year, d.month, d.day - 1);
    var n = 0;
    while (active(d)) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  List<Achievement> badges(DateTime today, {WeightStore? weights, BookStore? books}) {
    final days = _doneDays();
    int count(bool Function(String) f) => days.values.fold(0, (a, s) => a + s.where(f).length);
    final fiveDay = days.values.any((s) => _fiveNamaz.every(s.contains));
    final namazTotal = count((id) => id.startsWith('namaz-'));
    final spor = count((id) => id == 'spor');
    final reading = count((id) => id == 'risale' || id == 'kitap' || id == 'kuran');
    final ales = count((id) => id == 'ales');
    final perfect = perfectDays.length;
    final st = streak(today);
    final kg = weights?.latest();
    final lost = kg == null ? 0.0 : startKg - kg;
    final finished = books?.books.where((b) => b.finished).length ?? 0;
    final risaleDone = books?.books.where((b) => b.finished && b.risale).length ?? 0;
    return [
      Achievement('İlk adım', 'Programdan bir maddeyi tamamla', Icons.flag, days.values.any((s) => s.isNotEmpty)),
      Achievement('Beş vakit', 'Bir günde beş vakti işaretle', Icons.mosque, fiveDay),
      Achievement('Mükemmel gün', 'Bir günün bütün maddelerini bitir', Icons.workspace_premium, perfect >= 1),
      Achievement('Mükemmel hafta', '7 mükemmel gün topla', Icons.diamond, perfect >= 7),
      Achievement('3 gün seri', '3 gün üst üste program', Icons.local_fire_department, st >= 3),
      Achievement('7 gün seri', '7 gün üst üste program', Icons.whatshot, st >= 7),
      Achievement('30 gün seri', '30 gün üst üste program', Icons.military_tech, st >= 30),
      Achievement('Namaz yolcusu', '100 vakit namaz işaretle', Icons.brightness_4, namazTotal >= 100),
      Achievement('Sporcu', '10 spor antrenmanı', Icons.fitness_center, spor >= 10),
      Achievement('Okuma azmi', '30 okuma (Kuran, Risale, kitap)', Icons.auto_stories, reading >= 30),
      Achievement('ALES savaşçısı', '20 ALES çalışması', Icons.school, ales >= 20),
      Achievement('İlk kilo', '1 kg ver', Icons.trending_down, lost >= 1),
      Achievement('−5 kg', '5 kg ver', Icons.emoji_events, lost >= 5),
      Achievement('−10 kg', '10 kg ver', Icons.star, lost >= 10),
      Achievement('Hedefte', 'Normal kiloya ulaş', Icons.verified, kg != null && kg <= normalMaxKg),
      Achievement('Kitabı bitirdim', 'Bir kitabı bitir', Icons.menu_book, finished >= 1),
      Achievement('Risale talebesi', 'Bir Risale eserini bitir', Icons.auto_awesome, risaleDone >= 1),
      Achievement('Seviye 5', '${pointsPerLevel * 4} puana ulaş', Icons.rocket_launch, level >= 5),
    ];
  }
}
