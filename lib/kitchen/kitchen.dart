import 'recipes.dart';

/// Herkesin evinde olduğu varsayılan malzemeler: eşleştirmede ve seçim çiplerinde yok.
const pantry = {
  'tuz', 'karabiber', 'pul biber', 'kimyon', 'kekik', 'nane', 'zeytinyağı', 'tereyağı', 'su', 'sarımsak',
  'limon', 'tarçın', 'sirke',
};

Iterable<String> _needs(Recipe r) => r.ingredients.map((e) => e.$1).where((n) => !pantry.contains(n));

List<String> get allIngredients => {for (final r in recipes) ..._needs(r)}.toList()..sort();

List<String> missingFor(Recipe r, Set<String> have) => _needs(r).where((n) => !have.contains(n)).toList();

/// Eksik sayısı az olan önce; eşitse elindekilerden çoğunu kullanan, sonra ada göre. 2'den fazla eksik elenir.
List<(Recipe, int)> rankByIngredients(Iterable<Recipe> rs, Set<String> have) {
  final out = <(Recipe, int, int)>[];
  for (final r in rs) {
    final missing = missingFor(r, have).length;
    if (missing > 2) continue;
    out.add((r, missing, _needs(r).length - missing));
  }
  out.sort((a, b) {
    if (a.$2 != b.$2) return a.$2.compareTo(b.$2);
    if (a.$3 != b.$3) return b.$3.compareTo(a.$3);
    return a.$1.title.compareTo(b.$1.title);
  });
  return [for (final e in out) (e.$1, e.$2)];
}
