// Malzeme bazlı net karbonhidrat hesabı.
// Değerler: USDA FoodData Central, SR Legacy (2018-04), 100 g başına (karbonhidrat, lif).
// Türk ürünlerinin USDA karşılığı yok; en yakını kullanıldı: beyaz peynir=feta, kaşar=provolone,
// lor=ricotta, labne=süzme yoğurt, hellim=düşük nemli mozzarella, pastırma=kurutulmuş sığır,
// sucuk=kuru salam, kaymak=krema. Bu dosyanın tablosu USDA CSV'sinden üretildi, elle yazılmadı.
import 'recipes.dart';

/// 100 g başına (toplam karbonhidrat, lif) g. Net = karbonhidrat − lif.
const usdaPer100g = <String, (double, double)>{
  'avokado': (8.53, 6.7), // 171705 Avocados, raw, all commercial varieties
  'badem': (21.55, 12.5), // 170567 Nuts, almonds
  'badem ezmesi': (18.82, 10.3), // 168588 Nuts, almond butter, plain, without salt added
  'badem unu': (18.67, 9.9), // 170568 Nuts, almonds, blanched
  'beyaz peynir': (3.88, 0.0), // 173420 Cheese, feta
  'biber': (9.46, 1.5), // 170497 Peppers, hot chili, green, raw
  'bitter çikolata': (45.9, 10.9), // 170273 Chocolate, dark, 70-85% cacao solids
  'brokoli': (6.64, 2.6), // 170379 Broccoli, raw
  'böğürtlen': (9.61, 5.3), // 173946 Blackberries, raw
  'ceviz': (13.71, 6.7), // 170187 Nuts, walnuts, english
  'chia': (42.12, 34.4), // 170554 Seeds, chia seeds, dried
  'dana antrikot': (0.0, 0.0), // 168612 Beef, rib, eye, small end (ribs 10-12), separable lean and fat, trimmed to 0" fat, choice, raw
  'dana kuşbaşı': (0.16, 0.0), // 171206 Beef, chuck for stew, separable lean and fat, all grades, raw
  'dereotu': (7.02, 2.1), // 172233 Dill weed, fresh
  'domates': (3.89, 1.2), // 170457 Tomatoes, red, ripe, raw, year round average
  'frambuaz': (11.94, 6.5), // 167755 Raspberries, raw
  'füme somon': (0.0, 0.0), // 173687 Fish, salmon, chinook, smoked
  'granül kahve': (75.4, 0.0), // 171893 Beverages, coffee, instant, regular, powder
  'hamsi': (0.0, 0.0), // 174182 Fish, anchovy, european, raw
  'hellim': (2.47, 0.0), // 170846 Cheese, mozzarella, whole milk, low moisture
  'hindi füme': (3.51, 0.5), // 174572 Turkey breast, low salt, prepackaged or deli, luncheon meat
  'hindi göğsü': (0.14, 0.0), // 171098 Turkey, whole, breast, meat only, raw
  'hindistan cevizi cipsi': (23.65, 16.3), // 170170 Nuts, coconut meat, dried (desiccated), not sweetened
  'hindistan cevizi rendesi': (23.65, 16.3), // 170170 Nuts, coconut meat, dried (desiccated), not sweetened
  'hindistan cevizi sütü': (2.81, 0.0), // 170173 Nuts, coconut milk, canned (liquid expressed from grated meat and water)
  'kabak': (3.11, 1.0), // 169291 Squash, summer, zucchini, includes skin, raw
  'kabartma tozu': (24.1, 0.2), // 172804 Leavening agents, baking powder, double-acting, straight phosphate
  'kakao': (57.9, 37.0), // 169593 Cocoa, dry powder, unsweetened
  'kapya biber': (6.03, 2.1), // 170108 Peppers, sweet, red, raw
  'karides': (0.0, 0.0), // 175179 Crustaceans, shrimp, raw
  'karnabahar': (4.97, 2.0), // 169986 Cauliflower, raw
  'kaymak': (2.84, 0.0), // 170859 Cream, fluid, heavy whipping
  'kaşar': (2.14, 0.0), // 170850 Cheese, provolone
  'kefir': (4.77, 0.0), // 170904 Kefir, lowfat, plain, LIFEWAY
  'kekik': (63.94, 37.0), // 170938 Spices, thyme, dried
  'krem peynir': (5.52, 0.0), // 173418 Cheese, cream
  'krema': (2.84, 0.0), // 170859 Cream, fluid, heavy whipping
  'kuzu ciğeri': (1.78, 0.0), // 172531 Lamb, variety meats and by-products, liver, raw
  'kuzu pirzola': (0.22, 0.0), // 172517 Lamb, New Zealand, imported, loin chop, separable lean and fat, raw
  'kıyma': (0.0, 0.0), // 174036 Beef, ground, 80% lean meat / 20% fat, raw
  'labne': (3.98, 0.0), // 171304 Yogurt, Greek, plain, whole milk
  'levrek': (0.0, 0.0), // 175142 Fish, sea bass, mixed species, raw
  'limon': (6.9, 0.3), // 167747 Lemon juice, raw
  'lor': (7.27, 0.0), // 170851 Cheese, ricotta, whole milk
  'mantar': (3.26, 1.0), // 169251 Mushrooms, white, raw
  'marul': (3.29, 2.1), // 169247 Lettuce, cos or romaine, raw
  'maydanoz': (6.33, 3.3), // 170416 Parsley, fresh
  'misket limonu': (8.42, 0.4), // 168156 Lime juice, raw
  'nane': (52.04, 29.8), // 172239 Spearmint, dried
  'nar': (18.7, 4.0), // 169134 Pomegranates, raw
  'parmesan': (3.22, 0.0), // 170848 Cheese, parmesan, hard
  'pastırma': (2.76, 0.0), // 170604 Beef, cured, dried
  'patlıcan': (5.88, 3.0), // 169228 Eggplant, raw
  'pul biber': (56.63, 27.2), // 170932 Spices, pepper, red or cayenne
  'roka': (3.65, 1.6), // 169387 Arugula, raw
  'salatalık': (3.63, 0.5), // 168409 Cucumber, with peel, raw
  'sarımsak': (33.06, 2.1), // 169230 Garlic, raw
  'semizotu': (3.39, 0.0), // 169274 Purslane, raw
  'somon': (0.0, 0.0), // 175167 Fish, salmon, Atlantic, farmed, raw
  'soğan': (9.34, 1.7), // 170000 Onions, raw
  'sucuk': (0.72, 0.0), // 174582 Salami, dry or hard, pork, beef
  'süzme yoğurt': (3.98, 0.0), // 171304 Yogurt, Greek, plain, whole milk
  'tarçın': (80.59, 53.1), // 171320 Spices, cinnamon, ground
  'tavuk but': (0.25, 0.0), // 172385 Chicken, broilers or fryers, thigh, meat and skin, raw
  'tavuk göğsü': (0.0, 0.0), // 171077 Chicken, broiler or fryers, breast, skinless, boneless, meat only, raw
  'tavuk kanat': (0.0, 0.0), // 172390 Chicken, broilers or fryers, wing, meat and skin, raw
  'tavuk suyu': (0.44, 0.0), // 174536 Soup, chicken broth, ready-to-serve
  'taze fasulye': (6.97, 2.7), // 169961 Beans, snap, green, raw
  'tereyağı': (0.06, 0.0), // 173410 Butter, salted
  'ton balığı': (0.0, 0.0), // 173709 Fish, tuna, light, canned in water, drained solids (Includes foods for USDA's Food Distribution Program)
  'toz jelatin': (0.0, 0.0), // 169599 Gelatins, dry powder, unsweetened
  'vanilya': (12.65, 0.0), // 173471 Vanilla extract
  'yoğurt': (4.66, 0.0), // 171284 Yogurt, plain, whole milk
  'yumurta': (0.72, 0.0), // 171287 Egg, whole, raw, fresh
  'yumurta sarısı': (3.59, 0.0), // 172184 Egg, yolk, raw, fresh
  'zeytin': (6.04, 1.6), // 169094 Olives, ripe, canned (small-extra large)
  'zeytinyağı': (0.0, 0.0), // 171413 Oil, olive, salad or cooking
  'ıspanak': (3.63, 2.2), // 168462 Spinach, raw
  // Vücutta karbonhidrat olarak kullanılmaz (keto'da net karba sayılmaz) ya da karbonhidratsız.
  'eritritol': (0, 0),
  'tatlandırıcı': (0, 0),
  'su': (0, 0),
};

/// Malzemeye özel ölçü ağırlıkları (g). Kaynak USDA porsiyonları; "varsayım" yazanlar USDA'da yok.
const _unitGrams = <String, Map<String, double>>{
  'yumurta': {'adet': 50, 'sarısı': 17},
  'avokado': {'adet': 201},
  'kapya biber': {'adet': 119},
  'domates': {'adet': 123, 'küçük': 91, 'orta': 123},
  'soğan': {'adet': 110},
  'kabak': {'adet': 196},
  'patlıcan': {'adet': 548},
  'karnabahar': {'adet': 588},
  'marul': {'adet': 626},
  'salatalık': {'adet': 301},
  'mantar': {'iri': 23, 'adet': 18},
  'sarımsak': {'diş': 3},
  'dereotu': {'dal': 0.2},
  'maydanoz': {'dal': 1, 'yemek kaşığı': 3.8},
  'zeytin': {'adet': 4.4},
  'limon': {'adet': 48, 'yemek kaşığı': 15}, // 1 limon = 48 g suyu
  'misket limonu': {'yemek kaşığı': 15},
  'levrek': {'adet': 129},
  'kuzu pirzola': {'adet': 115},
  'tavuk but': {'adet': 193},
  'ton balığı': {'kutu': 165},
  'nar': {'yemek kaşığı': 10.9}, // 1/2 cup tane = 87 g
  'chia': {'yemek kaşığı': 14.2}, // 1 oz = 28,35 g ≈ 2 yemek kaşığı (varsayım)
  'hindistan cevizi rendesi': {'yemek kaşığı': 5}, // varsayım
  'badem unu': {'yemek kaşığı': 9.1},
  'kakao': {'yemek kaşığı': 5.4, 'tatlı kaşığı': 1.8},
  'tereyağı': {'yemek kaşığı': 14.2, 'tatlı kaşığı': 4.7},
  'zeytinyağı': {'yemek kaşığı': 13.5, 'tatlı kaşığı': 4.5},
  'vanilya': {'yemek kaşığı': 13, 'tatlı kaşığı': 4.2, 'çay kaşığı': 2.1},
  'tarçın': {'tatlı kaşığı': 2.6, 'çay kaşığı': 1.3},
  'kekik': {'tatlı kaşığı': 1},
  'pul biber': {'tatlı kaşığı': 1.8, 'çay kaşığı': 0.9},
  'nane': {'tatlı kaşığı': 0.5, 'yaprak': 0.1},
  'kabartma tozu': {'tatlı kaşığı': 4.6},
  'granül kahve': {'tatlı kaşığı': 1},
  'toz jelatin': {'tatlı kaşığı': 2.3},
  'krem peynir': {'yemek kaşığı': 14.5},
  'kaymak': {'yemek kaşığı': 15},
  'eritritol': {'yemek kaşığı': 12},
};

/// Genel ölçüler (sıvı ve yoğunluğu suya yakın malzemeler için): Türk mutfak ölçüsü, ml ≈ g.
const _generic = <String, double>{
  'g': 1, 'ml': 1, 'su bardağı': 200, 'çay bardağı': 100,
  'yemek kaşığı': 15, 'tatlı kaşığı': 5, 'çay kaşığı': 2.5,
};

final _qty = RegExp(r'^(\d+(?:[.,]\d+)?(?:/\d+)?)\s*(.*)$');

double _parseQty(String s) {
  if (s.contains('/')) {
    final p = s.split('/');
    return double.parse(p[0]) / double.parse(p[1]);
  }
  return double.parse(s.replaceAll(',', '.'));
}

/// "1/2 adet", "2 yemek kaşığı (isteğe bağlı)", "200 g dondurulmuş" → gram; anlaşılmazsa null.
double? gramsOf(String name, String amount) {
  if (amount.startsWith('birkaç')) return (_unitGrams[name]?['yaprak'] ?? 0) * 3;
  final m = _qty.firstMatch(amount.trim());
  if (m == null) return null;
  final q = _parseQty(m.group(1)!);
  final rest = m.group(2)!;
  final units = {..._generic, ...?_unitGrams[name]};
  // En uzun eşleşen birim ("yemek kaşığı" "g"den önce denensin).
  final keys = units.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  for (final u in keys) {
    if (rest == u || rest.startsWith('$u ')) return q * units[u]!;
  }
  return null;
}

/// Bir malzemenin net karbonhidratı (g); veri ya da ölçü yoksa null.
double? ingredientNetCarb(String name, String amount) {
  final v = usdaPer100g[name];
  final g = gramsOf(name, amount);
  if (v == null || g == null) return null;
  return (v.$1 - v.$2).clamp(0, 100) * g / 100;
}

/// Porsiyon başı hesaplanan net karbonhidrat; bir malzeme bile hesaplanamazsa null.
double? computedNetCarb(Recipe r) {
  var sum = 0.0;
  for (final (name, amount) in r.ingredients) {
    final c = ingredientNetCarb(name, amount);
    if (c == null) return null;
    sum += c;
  }
  return sum / (r.servings ?? 1);
}
