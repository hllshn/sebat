import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/kitchen/nutrition.dart';
import 'package:sebat/kitchen/recipes.dart';

void main() {
  test('ölçü çözümleme', () {
    expect(gramsOf('yumurta', '3 adet'), 150);
    expect(gramsOf('domates', '1 küçük'), 91);
    expect(gramsOf('soğan', '1/4 adet'), 27.5);
    expect(gramsOf('krema', '1 su bardağı'), 200);
    expect(gramsOf('tereyağı', '1 yemek kaşığı'), 14.2);
    expect(gramsOf('frambuaz', '200 g dondurulmuş'), 200);
    expect(gramsOf('eritritol', '2 yemek kaşığı (isteğe bağlı)'), 24);
    expect(gramsOf('vanilya', '1,5 tatlı kaşığı'), closeTo(6.3, 1e-9));
    expect(gramsOf('yumurta', 'bir sürü'), isNull);
  });

  test('her tarifin her malzemesi hesaplanabiliyor', () {
    for (final r in recipes) {
      for (final (name, amount) in r.ingredients) {
        expect(ingredientNetCarb(name, amount), isNotNull, reason: '${r.title}: $name "$amount"');
      }
    }
  });

  test('kaynaksız tariflerde yazılan net karb = USDA ile hesaplanan (0,5 g yuvarlama)', () {
    for (final r in recipes.where((r) => r.source == null)) {
      expect(r.netCarbG, closeTo(computedNetCarb(r)!, 0.26), reason: r.title);
    }
  });

  test('kaynaklı tariflerde kaynağın değeri hesapla tutarlı (±3 g)', () {
    for (final r in recipes.where((r) => r.source != null)) {
      expect(computedNetCarb(r)!, closeTo(r.netCarbG, 3), reason: r.title);
    }
  });
}
