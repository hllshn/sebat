import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/clock.dart';
import 'day_times.dart';

const diyanetUrl = 'https://ezanvakti.emushaf.net/vakitler/9620'; // Kayseri merkez

class PrayerRepo {
  PrayerRepo(this._prefs, {http.Client? client}) : _client = client ?? http.Client();

  final SharedPreferences _prefs;
  final http.Client _client;

  /// Önbellekte Diyanet vakti varsa onu, yoksa hesaplananı döner.
  DayTimes forDay(DateTime day) {
    final raw = _prefs.getString('diyanet:${dateKey(day)}');
    if (raw != null) {
      try {
        return DayTimes.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {/* bozuk kayıt: hesaplanana düş */}
    }
    return calculateTimes(day);
  }

  /// Günde en fazla bir kez Diyanet'ten çeker. Hata olursa önbelleğe dokunmaz.
  Future<bool> sync() async {
    final today = dateKey(nowTr());
    if (_prefs.getString('diyanetSyncedOn') == today) return true;
    try {
      final res = await _client.get(Uri.parse(diyanetUrl)).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return false;
      final days = parseDiyanet(utf8.decode(res.bodyBytes));
      for (final d in days) {
        await _prefs.setString('diyanet:${dateKey(d.imsak)}', jsonEncode(d.toJson()));
      }
      await _prefs.setString('diyanetSyncedOn', today);
      return true;
    } catch (_) {
      return false;
    }
  }
}
