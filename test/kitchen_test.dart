import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/kitchen/kitchen.dart';
import 'package:sebat/kitchen/kitchen_screen.dart';
import 'package:sebat/kitchen/recipe_art.dart';
import 'package:sebat/kitchen/recipes.dart';
import 'package:sebat/program/models.dart';

void main() {
  test('en az 65 tarif, kimlikler tekil', () {
    expect(recipes.length, greaterThanOrEqualTo(65));
    expect(recipes.map((r) => r.id).toSet().length, recipes.length);
  });

  test('keto: porsiyon başı net karbonhidrat 10 g altında, yasak malzeme yok', () {
    const forbidden = {'pirinç', 'bulgur', 'patates', 'ekmek', 'un', 'şeker', 'makarna', 'bal'};
    for (final r in recipes) {
      expect(r.netCarbG, lessThanOrEqualTo(10), reason: r.title);
      for (final (name, _) in r.ingredients) {
        expect(forbidden.contains(name), isFalse, reason: '${r.title}: $name');
      }
      expect(r.steps, isNotEmpty, reason: r.title);
      expect(r.meals, isNotEmpty, reason: r.title);
    }
  });

  test('her öğün için en az 5 tarif', () {
    for (final m in Meal.values) {
      expect(recipes.where((r) => r.meals.contains(m)).length, greaterThanOrEqualTo(5), reason: m.label);
    }
  });

  test('malzeme listesi temel malzemeleri içermez', () {
    expect(allIngredients, isNot(contains('tuz')));
    expect(allIngredients, isNot(contains('zeytinyağı')));
    expect(allIngredients, contains('yumurta'));
    expect(allIngredients, orderedEquals([...allIngredients]..sort()));
  });

  test('malzemeye göre sıralama: menemen ilk, 2 eksikten fazlası elenir', () {
    final ranked = rankByIngredients(recipes, {'yumurta', 'domates', 'biber'});
    expect(ranked.first.$1.id, 'menemen');
    expect(ranked.first.$2, 0);
    expect(ranked.every((e) => e.$2 <= 2), isTrue);
    for (var i = 1; i < ranked.length; i++) {
      expect(ranked[i].$2, greaterThanOrEqualTo(ranked[i - 1].$2));
    }
  });

  test('missingFor eksik malzemeleri adıyla verir', () {
    final menemen = recipes.firstWhere((r) => r.id == 'menemen');
    expect(missingFor(menemen, {'yumurta', 'domates'}), ['biber']);
  });

  test('tarif görünümü ana malzemeye göre', () {
    String emoji(String id) => recipeLook(recipes.firstWhere((r) => r.id == id)).$1;
    expect(emoji('menemen'), '🍳');
    expect(emoji('mantar-corbasi'), '🍲');
    expect(emoji('karides-guvec'), '🐟');
    expect(emoji('tavuk-kavurma'), '🍗');
    expect(emoji('et-sote'), '🥩');
  });

  test('tarif görseli malzemelerden: yağ ve baharat girmez, tarifler birbirinden ayrılır', () {
    List<String> e(String id) => ingredientEmojis(recipes.firstWhere((r) => r.id == id));
    expect(e('menemen'), ['🥚', '🍅', '🫑']);
    expect(e('sucuklu-yumurta'), ['🌭', '🥚']);
    expect(recipes.map((r) => ingredientEmojis(r).join()).toSet().length, greaterThanOrEqualTo(recipes.length - 2));
    expect(recipes.where((r) => ingredientEmojis(r).isEmpty), isEmpty);
  });

  test('arama: ad ve malzeme, Türkçe harfler, çok kelime', () {
    List<String> find(String q) => [for (final r in recipes) if (matchesQuery(r, q)) r.id];
    expect(find('menemen'), ['menemen']);
    expect(find('MENEMEN'), ['menemen']);
    expect(find('ISPANAK'), containsAll(['ispanakli-yumurta', 'pastirmali-ispanak']));
    expect(find('İspanak'), containsAll(['ispanakli-yumurta', 'pastirmali-ispanak']));
    expect(find('cilbir'), ['cilbir']); // ç yazmadan
    expect(find('tavuk mantar'), containsAll(['tavuk-kavurma', 'kremali-mantarli-tavuk']));
    expect(find('tavuk mantar'), isNot(contains('menemen')));
    expect(find('  '), hasLength(recipes.length));
    expect(find('pizza'), isEmpty);
  });
}
