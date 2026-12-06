import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Denenen tariflere verilen 1–5 yıldız ve çekilen yemek fotoğrafı; tarif kimliğine göre saklanır.
class RecipeRatings extends ChangeNotifier {
  RecipeRatings(this._prefs);
  final SharedPreferences _prefs;

  Map<String, int> _all() {
    final raw = _prefs.getString('recipeRatings');
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as int));
  }

  int? of(String id) => _all()[id];

  /// 0 puanı siler ("denemedim").
  Future<void> rate(String id, int stars) async {
    final m = _all();
    if (stars <= 0) {
      m.remove(id);
    } else {
      m[id] = stars.clamp(1, 5);
    }
    await _prefs.setString('recipeRatings', jsonEncode(m));
    notifyListeners();
  }

  /// Kullanıcının yaptığı yemeğin fotoğrafı (uygulama klasöründe); yoksa null.
  String? photo(String id) => _prefs.getString('recipePhoto:$id');

  Future<void> setPhoto(String id, String path) async {
    await _prefs.setString('recipePhoto:$id', path);
    notifyListeners();
  }
}
