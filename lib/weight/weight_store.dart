import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/clock.dart';

const heightM = 1.83;
const startKg = 105.5;

double bmi(double kg) => kg / (heightM * heightM);

/// VKİ tek ondalık, aşağı kesilir: 29,95 "30,0" değil "29,9" görünür, sınıfla çelişmez.
String bmiText(double kg) => ((bmi(kg) * 10 + 1e-9).floor() / 10).toStringAsFixed(1);

/// VKİ sınıfları ve üst sınırları (Zayıf hedef değil, sıralamaya girmez).
const _bmiClasses = [(25.0, 'Normal'), (30.0, 'Fazla kilolu'), (35.0, 'Obez 1. derece'), (40.0, 'Obez 2. derece')];

/// VKİ sınırına karşılık gelen kilo, 0,1 kg aşağı yuvarlanır: bu kiloya inen alttaki sınıfa girmiş olur.
double limitKg(double v) => (v * heightM * heightM * 10).floor() / 10;

/// 0 Normal, 1 Fazla kilolu, 2–4 Obez 1–3. derece.
int bmiRank(double kg) {
  final i = _bmiClasses.indexWhere((c) => kg <= limitKg(c.$1));
  return i < 0 ? _bmiClasses.length : i;
}

String bmiClass(double kg) {
  if (bmi(kg) < 18.5) return 'Zayıf';
  final r = bmiRank(kg);
  return r < _bmiClasses.length ? _bmiClasses[r].$2 : 'Obez 3. derece';
}

/// Bir üst (daha sağlıklı) sınıf ve ona ayak basılacak kilo; Normal'deyse null.
(String, double)? nextBmiGoal(double kg) {
  final r = bmiRank(kg);
  return r == 0 ? null : (_bmiClasses[r - 1].$2, limitKg(_bmiClasses[r - 1].$1));
}

/// Normal sınıfın üst sınırı (183 cm için 83,7 kg).
double get normalMaxKg => limitKg(25);

/// Türkçe klavyedeki virgülü de kabul eder; 30–300 kg dışını reddeder; 10 gramlık hassasiyet.
double? parseKg(String input) {
  final v = double.tryParse(input.trim().replaceAll(',', '.'));
  if (v == null || v < 30 || v > 300) return null;
  return (v * 100).round() / 100;
}

/// 104.8 → "104.8", 104.85 → "104.85", 105 → "105.0"
String kgText(double v) {
  final s = v.toStringAsFixed(2);
  return s.endsWith('0') ? s.substring(0, s.length - 1) : s;
}

/// Tartı penceresi: her gün 10:00–11:00.
bool inWeighWindow(DateTime now) => now.hour == 10;

class WeightStore extends ChangeNotifier {
  WeightStore(this._prefs);
  final SharedPreferences _prefs;

  Map<String, double> all() {
    final raw = _prefs.getString('weights');
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toDouble()));
  }

  Future<void> put(DateTime day, double kg) async {
    final m = all()..[dateKey(day)] = kg;
    await _prefs.setString('weights', jsonEncode(m));
    notifyListeners();
  }

  /// Bel çevresi (cm), gün → ölçü; tarihe göre artan.
  List<MapEntry<String, double>> waists() {
    final raw = _prefs.getString('waist');
    if (raw == null) return [];
    return (jsonDecode(raw) as Map<String, dynamic>).entries.map((e) => MapEntry(e.key, (e.value as num).toDouble())).toList()
      ..sort((a, b) => a.key.compareTo(b.key));
  }

  Future<void> putWaist(DateTime day, double cm) async {
    await _prefs.setString('waist', jsonEncode({for (final e in waists()) e.key: e.value, dateKey(day): cm}));
    notifyListeners();
  }

  Future<void> remove(String key) async {
    final m = all()..remove(key);
    await _prefs.setString('weights', jsonEncode(m));
    notifyListeners();
  }

  /// Tarihe göre artan sıralı kayıtlar.
  List<MapEntry<String, double>> entries() => all().entries.toList()..sort((a, b) => a.key.compareTo(b.key));

  /// [day]den önceki son kayıt; yoksa başlangıç kilosu.
  double previousBefore(DateTime day) {
    final k = dateKey(day);
    final prev = entries().where((e) => e.key.compareTo(k) < 0);
    return prev.isEmpty ? startKg : prev.last.value;
  }

  /// Bugünden (ya da bugün girilmediyse dünden) geriye kesintisiz kayıtlı gün sayısı.
  int streak(DateTime today) {
    final m = all();
    var d = DateTime(today.year, today.month, today.day);
    if (!m.containsKey(dateKey(d))) d = DateTime(d.year, d.month, d.day - 1);
    var n = 0;
    while (m.containsKey(dateKey(d))) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  double? latest() {
    final m = all();
    if (m.isEmpty) return null;
    final last = (m.keys.toList()..sort()).last;
    return m[last];
  }

  /// [day] dahil son 7 günün ortalaması; o aralıkta kayıt yoksa null.
  double? avg7(DateTime day) {
    final m = all();
    final vals = [
      for (var i = 0; i < 7; i++) m[dateKey(DateTime(day.year, day.month, day.day - i))],
    ].whereType<double>().toList();
    if (vals.isEmpty) return null;
    return vals.reduce((a, b) => a + b) / vals.length;
  }
}
