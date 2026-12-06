import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../books/book_store.dart';
import '../core/clock.dart';
import '../water/water.dart';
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

/// Su sekmesinde gösterilen rozetler.
const waterBadges = {'Su gibi', 'Su ustası', 'Su ayı', '100 litre', '500 litre', '1 ton su'};

class Achievement {
  const Achievement(this.title, this.desc, this.icon, this.earned, [this.earnedOn]);
  final String title, desc;
  final IconData icon;
  final bool earned;

  /// İlk kazanıldığı gün (yyyy-aa-gg).
  final String? earnedOn;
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

  /// Rozet adı → ilk kazanıldığı gün.
  Map<String, String> get badgeDates =>
      (jsonDecode(_prefs.getString('badgeDates') ?? '{}') as Map<String, dynamic>).cast<String, String>();

  /// Rozetler bir kez kazanılınca kalır (seri bozulsa da) ve kazanıldığı gün saklanır.
  /// Aynı gün geri alınan madde rozeti de geri alır.
  List<Achievement> badges(DateTime today, {WeightStore? weights, BookStore? books}) {
    final dates = badgeDates;
    final todayKey = dateKey(today);
    var changed = false;
    final out = <Achievement>[];
    for (final a in _computeBadges(today, weights: weights, books: books)) {
      if (a.earned && !dates.containsKey(a.title)) {
        dates[a.title] = todayKey;
        changed = true;
      } else if (!a.earned && dates[a.title] == todayKey) {
        dates.remove(a.title);
        changed = true;
      }
      final on = dates[a.title];
      out.add(Achievement(a.title, a.desc, a.icon, on != null, on));
    }
    // SharedPreferences önbelleği hemen güncellenir; diske yazmayı beklemeye gerek yok.
    if (changed) _prefs.setString('badgeDates', jsonEncode(dates));
    return out;
  }

  List<Achievement> _computeBadges(DateTime today, {WeightStore? weights, BookStore? books}) {
    final days = _doneDays();
    int count(bool Function(String) f) => days.values.fold(0, (a, s) => a + s.where(f).length);
    final fiveDay = days.values.any((s) => _fiveNamaz.every(s.contains));
    final namazTotal = count((id) => id.startsWith('namaz-'));
    final spor = count((id) => id == 'spor');
    final reading = count((id) => id == 'risale' || id == 'kitap' || id == 'kuran');
    final ales = count((id) => id == 'ales');
    int countOf(String id) => count((x) => x == id);
    final fiveDays = days.values.where((s) => _fiveNamaz.every(s.contains)).length;
    final perfect = perfectDays.length;
    final st = streak(today);
    final kg = weights?.latest();
    final lost = kg == null ? 0.0 : startKg - kg;
    final finished = books?.books.where((b) => b.finished).length ?? 0;
    final risaleDone = books?.books.where((b) => b.finished && b.risale).length ?? 0;
    final risaleAll = books?.books.where((b) => b.risale).length ?? 0;
    final weighStreak = weights?.streak(today) ?? 0;
    final water = WaterStore(_prefs);
    final waterHistory = water.history();
    final waterDays = waterHistory.where((e) => e.value >= water.target(DateTime.parse(e.key), kg ?? startKg)).length;
    final waterL = waterHistory.fold(0, (a, e) => a + e.value) * glassMl / 1000;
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
      Achievement('Obeziteye veda', 'Fazla kilolu sınıfına in (${kgText(limitKg(30))} kg)', Icons.stairs,
          kg != null && bmiRank(kg) <= 1),
      Achievement('Hedefte', 'Normal kiloya ulaş (${kgText(normalMaxKg)} kg)', Icons.verified, kg != null && kg <= normalMaxKg),
      Achievement('Kitabı bitirdim', 'Bir kitabı bitir', Icons.menu_book, finished >= 1),
      Achievement('Risale talebesi', 'Bir Risale eserini bitir', Icons.auto_awesome, risaleDone >= 1),
      Achievement('Seviye 5', '${pointsPerLevel * 4} puana ulaş', Icons.rocket_launch, level >= 5),
      Achievement('Mükemmel ay', '30 mükemmel gün topla', Icons.calendar_month, perfect >= 30),
      Achievement('100 gün seri', '100 gün üst üste program', Icons.bolt, st >= 100),
      Achievement('Beş vakit haftası', '7 gün beş vakti tamamla', Icons.mosque_outlined, fiveDays >= 7),
      Achievement('Sabahçı', '30 sabah namazı', Icons.wb_twilight, countOf('namaz-sabah') >= 30),
      Achievement('Namaz kalesi', '500 vakit namaz işaretle', Icons.account_balance, namazTotal >= 500),
      Achievement('Oruçlu', '10 iftar (oruç günü)', Icons.nightlight_round, countOf('iftar') >= 10),
      Achievement('Kuran dostu', '40 gün Kuran', Icons.menu_book_outlined, countOf('kuran') >= 40),
      Achievement('Risale dersi', '40 gün Risale-i Nur', Icons.lightbulb_outline, countOf('risale') >= 40),
      Achievement('Demir irade', '50 spor antrenmanı', Icons.sports_gymnastics, spor >= 50),
      Achievement('ALES ustası', '100 ALES çalışması', Icons.psychology, ales >= 100),
      Achievement('Erken yatan', '30 gece 23:00 uykusu', Icons.bedtime, countOf('uyku') >= 30),
      Achievement('Muhasebe', '4 haftalık değerlendirme yap', Icons.fact_check, countOf('degerlendirme') >= 4),
      Achievement('Düzenli tartı', '7 gün üst üste tartıl', Icons.monitor_weight, weighStreak >= 7),
      Achievement('−20 kg', '20 kg ver', Icons.celebration, lost >= 20),
      Achievement('Kitap kurdu', '5 kitap bitir', Icons.local_library, finished >= 5),
      Achievement('Külliyat hatmi', 'Bütün Risale eserlerini bitir', Icons.auto_awesome_mosaic,
          risaleAll > 0 && risaleDone == risaleAll),
      Achievement('Su gibi', 'Bir gün su hedefini tamamla', Icons.water_drop, waterDays >= 1),
      Achievement('Su ustası', '7 gün su hedefini tamamla', Icons.waves, waterDays >= 7),
      Achievement('Su ayı', '30 gün su hedefini tamamla', Icons.water, waterDays >= 30),
      Achievement('100 litre', 'Toplam 100 L su iç', Icons.local_drink, waterL >= 100),
      Achievement('500 litre', 'Toplam 500 L su iç', Icons.pool, waterL >= 500),
      Achievement('1 ton su', 'Toplam 1000 L su iç', Icons.tsunami, waterL >= 1000),
      Achievement('Kâmil', 'Son seviyeye ulaş', Icons.workspace_premium_outlined, level >= _levels.length),
    ];
  }
}
