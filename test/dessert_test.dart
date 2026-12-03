import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/kitchen/dessert.dart';
import 'package:sebat/kitchen/kitchen_screen.dart';
import 'package:sebat/kitchen/recipes.dart';
import 'package:sebat/program/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('hafta Pazartesi başlar', () {
    expect(weekStart(DateTime(2026, 12, 4)), DateTime(2026, 11, 30)); // Cuma → Pazartesi
    expect(weekStart(DateTime(2026, 11, 30)), DateTime(2026, 11, 30));
    expect(weekStart(DateTime(2026, 12, 6)), DateTime(2026, 11, 30)); // Pazar aynı hafta
  });

  test('haftalık tatlı hakkı: kullanılınca o hafta biter, yeni haftada yenilenir, geri alınır', () async {
    SharedPreferences.setMockInitialValues({});
    final a = DessertAllowance(await SharedPreferences.getInstance());
    expect(a.usedThisWeek(DateTime(2026, 12, 4)), isNull);
    await a.markEaten(DateTime(2026, 12, 2));
    expect(a.usedThisWeek(DateTime(2026, 12, 6)), DateTime(2026, 12, 2));
    expect(a.usedThisWeek(DateTime(2026, 12, 7)), isNull);
    await a.undo(DateTime(2026, 12, 2));
    expect(a.usedThisWeek(DateTime(2026, 12, 4)), isNull);
  });

  test('tatlandırıcısız tatlılar da var', () {
    final free = recipes.where(sugarFree).map((r) => r.id).toList();
    expect(free, containsAll(['ketojenik-cheesecake', 'ketojenik-tiramisu', 'vanilyali-panna-cotta', 'cikolatali-frambuazli-kek']));
    expect(sugarFree(recipes.firstWhere((r) => r.id == 'keto-brownie')), isFalse);
  });

  test('tatlıların hepsi kaynaklı ve porsiyonlu, tatlı görünümünde', () {
    final desserts = recipes.where((r) => r.meals.contains(Meal.tatli)).toList();
    expect(desserts.length, greaterThanOrEqualTo(6));
    for (final r in desserts) {
      expect(recipeLook(r).$1, '🍰', reason: r.title);
      expect(r.source, startsWith('https://'), reason: r.title);
      expect(r.servings, isNotNull, reason: r.title);
    }
  });
}
