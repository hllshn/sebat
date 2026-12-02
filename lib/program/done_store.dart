import 'package:shared_preferences/shared_preferences.dart';

import '../core/clock.dart';

class DoneStore {
  DoneStore(this._prefs);
  final SharedPreferences _prefs;

  Set<String> doneOn(DateTime day) => (_prefs.getStringList('done:${dateKey(day)}') ?? const []).toSet();

  Future<void> toggle(DateTime day, String itemId) async {
    final s = doneOn(day);
    if (!s.remove(itemId)) s.add(itemId);
    await _prefs.setStringList('done:${dateKey(day)}', s.toList());
  }
}
