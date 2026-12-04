import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Exam {
  ales('ALES', ['Sayısal', 'Sözel'], 50),
  yds('YDS', ['Net'], 80);

  const Exam(this.label, this.sections, this.questionsPerSection);
  final String label;
  final List<String> sections;
  final int questionsPerSection;

  double get maxNet => (sections.length * questionsPerSection).toDouble();
}

/// Bir deneme: tarih (yyyy-aa-gg) ve bölüm netleri.
class Attempt {
  const Attempt(this.date, this.nets);
  final String date;
  final List<double> nets;

  double get total => nets.fold(0, (a, b) => a + b);

  Map<String, dynamic> toJson() => {'date': date, 'nets': nets};
  factory Attempt.fromJson(Map<String, dynamic> j) =>
      Attempt(j['date'] as String, [for (final n in j['nets'] as List) (n as num).toDouble()]);
}

/// "12,25" → 12.25; boş ya da 0–max dışı → null. Net 0,25'in katıdır (4 yanlış 1 doğruyu götürür).
double? parseNet(String input, int max) {
  final v = double.tryParse(input.trim().replaceAll(',', '.'));
  if (v == null || v < 0 || v > max) return null;
  return (v * 4).round() / 4;
}

/// Hedef net ve denemeler; prefs anahtarı "exam:ales", "exam:yds".
class ExamStore extends ChangeNotifier {
  ExamStore(this._prefs);
  final SharedPreferences _prefs;

  Map<String, dynamic> _read(Exam e) {
    final raw = _prefs.getString('exam:${e.name}');
    return raw == null ? {} : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> _write(Exam e, Map<String, dynamic> m) async {
    await _prefs.setString('exam:${e.name}', jsonEncode(m));
    notifyListeners();
  }

  double? target(Exam e) => (_read(e)['target'] as num?)?.toDouble();

  Future<void> setTarget(Exam e, double v) => _write(e, _read(e)..['target'] = v);

  /// Tarihe göre artan sıralı (ekleme sırayı korur).
  List<Attempt> attempts(Exam e) =>
      [for (final a in (_read(e)['attempts'] as List?) ?? []) Attempt.fromJson(a as Map<String, dynamic>)];

  Future<void> _save(Exam e, List<Attempt> list) => _write(e, _read(e)..['attempts'] = [for (final a in list) a.toJson()]);

  /// Aynı tarihteki denemelerin sonuna eklenir.
  Future<void> add(Exam e, Attempt a) {
    final list = attempts(e);
    final i = list.indexWhere((x) => x.date.compareTo(a.date) > 0);
    return _save(e, list..insert(i < 0 ? list.length : i, a));
  }

  /// [index]: [attempts] listesindeki sıra.
  Future<void> removeAt(Exam e, int index) => _save(e, attempts(e)..removeAt(index));
}
