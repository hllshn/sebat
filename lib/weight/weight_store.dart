import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/clock.dart';

const heightM = 1.83;
const startKg = 105.5;

double bmi(double kg) => kg / (heightM * heightM);

String bmiClass(double v) {
  if (v < 18.5) return 'Zayıf';
  if (v < 25) return 'Normal';
  if (v < 30) return 'Fazla kilolu';
  if (v < 35) return 'Obez 1. derece';
  if (v < 40) return 'Obez 2. derece';
  return 'Obez 3. derece';
}

/// Normal VKİ sınıfının üst sınırına karşılık gelen kilo.
double get normalMaxKg => 25.0 * heightM * heightM;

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
