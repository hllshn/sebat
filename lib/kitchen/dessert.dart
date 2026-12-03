import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/clock.dart';

/// Haftanın Pazartesi'si (gün başı).
DateTime weekStart(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

/// Haftada bir keto tatlı hakkı: tatlı yenen günler saklanır, hafta Pazartesi başlar.
class DessertAllowance extends ChangeNotifier {
  DessertAllowance(this._prefs);
  final SharedPreferences _prefs;

  List<String> get _days => _prefs.getStringList('dessertDays') ?? const [];

  /// Bu hafta tatlı yenen gün; yenmediyse null.
  DateTime? usedThisWeek(DateTime today) {
    final start = dateKey(weekStart(today));
    final end = dateKey(weekStart(today).add(const Duration(days: 7)));
    final hit = _days.where((k) => k.compareTo(start) >= 0 && k.compareTo(end) < 0);
    return hit.isEmpty ? null : DateTime.parse(hit.last);
  }

  Future<void> markEaten(DateTime day) async {
    await _prefs.setStringList('dessertDays', {..._days, dateKey(day)}.toList()..sort());
    notifyListeners();
  }

  Future<void> undo(DateTime day) async {
    await _prefs.setStringList('dessertDays', _days.where((k) => k != dateKey(day)).toList());
    notifyListeners();
  }
}
