import 'package:flutter/material.dart';

import 'recipes.dart';

/// Malzeme adında geçen parça → emoji. Sıra önemli: özel olan genelden önce
/// ("hindistan cevizi" "ceviz"den, "pul biber" "biber"den, "zeytinyağı" "zeytin"den önce).
/// Yağ, su, tuz, tatlandırıcı gibi her tarifte olanlar listede yok: görsele girmez.
const _ingredientEmoji = [
  ('zeytinyağı', ''), ('tavuk suyu', ''), ('hindistan cevizi', '🥥'), ('pul biber', '🌶️'),
  ('tavuk', '🍗'), ('hindi', '🦃'), ('kıyma', '🍖'), ('kuzu', '🍖'), ('dana', '🥩'), ('ciğer', '🥩'),
  ('sucuk', '🌭'), ('pastırma', '🥓'), ('somon', '🍣'), ('karides', '🦐'), ('ton balığı', '🐟'),
  ('levrek', '🐟'), ('hamsi', '🐟'), ('yumurta', '🥚'), ('domates', '🍅'), ('biber', '🫑'),
  ('patlıcan', '🍆'), ('salatalık', '🥒'), ('kabak', '🥒'), ('taze fasulye', '🫛'), ('mantar', '🍄'),
  ('brokoli', '🥦'), ('karnabahar', '🥦'), ('ıspanak', '🥬'), ('roka', '🥬'), ('marul', '🥬'),
  ('semizotu', '🌿'), ('maydanoz', '🌿'), ('dereotu', '🌿'), ('nane', '🌿'), ('kekik', '🌿'),
  ('soğan', '🧅'), ('sarımsak', '🧄'), ('limon', '🍋'), ('avokado', '🥑'), ('zeytin', '🫒'),
  ('peynir', '🧀'), ('kaşar', '🧀'), ('parmesan', '🧀'), ('hellim', '🧀'), ('lor', '🧀'), ('labne', '🧀'),
  ('yoğurt', '🥣'), ('ayran', '🥛'), ('kefir', '🥛'), ('krema', '🥛'), ('kaymak', '🥛'), ('süt', '🥛'),
  ('bitter çikolata', '🍫'), ('kakao', '🍫'), ('kahve', '☕'), ('frambuaz', '🍓'), ('böğürtlen', '🫐'),
  ('nar', '🍎'), ('chia', '🌱'), ('ceviz', '🌰'), ('badem', '🥜'),
];

String? _emojiFor(String ingredient) {
  for (final (key, e) in _ingredientEmoji) {
    if (ingredient.contains(key)) return e.isEmpty ? null : e;
  }
  return null;
}

/// Tarifin en fazla 3 farklı malzeme emojisi, tarifteki sırayla (ilk malzeme ana malzemedir).
List<String> ingredientEmojis(Recipe r) {
  final out = <String>[];
  for (final (name, _) in r.ingredients) {
    final e = _emojiFor(name);
    if (e != null && !out.contains(e)) out.add(e);
    if (out.length == 3) break;
  }
  return out;
}

/// Tarif görseli: kategori renginde zemin, ortada ana malzeme, köşelerde iki yan malzeme.
/// Malzemesi eşleşmeyen tarifte kategori emojisi tek başına durur.
class RecipeArt extends StatelessWidget {
  const RecipeArt({super.key, required this.recipe, required this.fallback, required this.size});
  final Recipe recipe;
  final String fallback;
  final double size;

  @override
  Widget build(BuildContext context) {
    final e = ingredientEmojis(recipe);
    final main = e.isEmpty ? fallback : e.first;
    final side = e.skip(1).toList();
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(children: [
          Align(
            alignment: side.isEmpty ? Alignment.center : const Alignment(-0.35, -0.3),
            child: Text(main, style: TextStyle(fontSize: size * (side.isEmpty ? 0.5 : 0.46))),
          ),
          for (final (i, s) in side.indexed)
            Align(
              alignment: i == 0 ? const Alignment(0.85, 0.85) : const Alignment(0.9, -0.85),
              child: Text(s, style: TextStyle(fontSize: size * 0.28)),
            ),
        ]),
      ),
    );
  }
}
