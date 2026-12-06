import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../core/clock.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../program/models.dart';
import 'dessert.dart';
import 'kitchen.dart';
import 'nutrition.dart';
import 'ratings.dart';
import 'recipe_art.dart';
import 'recipes.dart';

String _carbG(Recipe r) => '${r.netCarbG % 1 == 0 ? r.netCarbG.toInt() : r.netCarbG} g';

/// Tarifin ana malzemesine göre emoji ve renk; kartlar ve tarif başlığı bununla boyanır.
(String, Color) recipeLook(Recipe r) {
  final names = r.ingredients.map((e) => e.$1).toList();
  bool has(Iterable<String> keys) => names.any((n) => keys.any(n.contains));
  if (r.meals.contains(Meal.tatli)) return ('🍰', const Color(0xFFDB2777));
  if (r.id.contains('corba')) return ('🍲', const Color(0xFF0F766E));
  if (has(['somon', 'levrek', 'hamsi', 'ton balığı', 'karides'])) return ('🐟', const Color(0xFF1D4ED8));
  if (has(['tavuk', 'hindi'])) return ('🍗', const Color(0xFFEA580C));
  if (has(['kıyma', 'dana', 'kuzu', 'sucuk', 'pastırma', 'ciğer'])) return ('🥩', const Color(0xFFB91C1C));
  if (has(['yumurta'])) return ('🍳', const Color(0xFFD97706));
  if (has(['chia', 'böğürtlen', 'tarçın'])) return ('🍮', const Color(0xFF7C3AED));
  if (has(['yoğurt', 'ayran', 'kefir'])) return ('🥛', const Color(0xFF0E7490));
  if (has(['peynir', 'lor', 'hellim', 'kaşar', 'kaymak'])) return ('🧀', const Color(0xFFCA8A04));
  if (has(['badem', 'ceviz'])) return ('🌰', const Color(0xFF92400E));
  return ('🥗', const Color(0xFF15803D));
}

const _sweeteners = {'eritritol', 'stevya', 'tatlandırıcı'};

/// Tatlı ve tatlandırıcı yok ya da kaynakta isteğe bağlı: tatlandırıcısız yapılabilir.
bool sugarFree(Recipe r) =>
    r.meals.contains(Meal.tatli) &&
    r.ingredients.every((e) => !_sweeteners.contains(e.$1) || e.$2.contains('isteğe bağlı'));

/// Karbonhidrata göre trafik ışığı: düşük yeşil, orta kehribar.
Color _carbColor(Recipe r) => r.netCarbG <= 4 ? const Color(0xFF059669) : r.netCarbG <= 7 ? const Color(0xFFD97706) : const Color(0xFFDC2626);

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key, required this.meal, required this.ratings, required this.dessert});
  final RecipeRatings ratings;
  final DessertAllowance dessert;

  /// Bugün ekranındaki öğünden gelince seçili öğün; null = tümü.
  final ValueNotifier<Meal?> meal;

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  final _have = <String>{};
  bool _tried = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratings = widget.ratings;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.meal, ratings, widget.dessert]),
      builder: (context, _) {
        final meal = widget.meal.value;
        var pool = meal == null ? recipes : recipes.where((r) => r.meals.contains(meal));
        if (_search.text.trim().isNotEmpty) pool = pool.where((r) => matchesQuery(r, _search.text));
        // Denediklerim: sadece puan verilenler, en beğenilen önce.
        if (_tried) {
          pool = pool.where((r) => ratings.of(r.id) != null).toList()
            ..sort((a, b) => ratings.of(b.id)!.compareTo(ratings.of(a.id)!));
        }
        final rows = _have.isEmpty ? [for (final r in pool) (r, -1)] : rankByIngredients(pool, _have);
        return SafeArea(
          child: CustomScrollView(slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF15803D), Color(0xFF065F46)],
                    ),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Keto mutfak',
                            style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('${recipes.length} tarif · porsiyon başı 10 g net karbonhidratın altında',
                            style: const TextStyle(color: Color(0xDDFFFFFF))),
                      ]),
                    ),
                    const Text('🥑', style: TextStyle(fontSize: 44)),
                  ]),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: TextField(
                  key: const Key('recipeSearch'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Tarif ya da malzeme ara (ör. tavuk mantar)',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Aramayı temizle',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(_search.clear),
                          ),
                    filled: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(children: [
                  for (final m in <Meal?>[null, ...Meal.values])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Text(_mealEmoji(m)),
                        selectedColor: const Color(0xFFFDE68A),
                        label: Text(m?.label ?? 'Tümü'),
                        selected: meal == m,
                        onSelected: (_) => widget.meal.value = m,
                      ),
                    ),
                  FilterChip(
                    avatar: const Text('⭐'),
                    label: const Text('Denediklerim'),
                    selected: _tried,
                    selectedColor: const Color(0xFFFDE68A),
                    showCheckmark: false,
                    onSelected: (v) => setState(() => _tried = v),
                  ),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: ExpansionTile(
                title: Text(_have.isEmpty ? 'Elimde olanlar' : 'Elimde olanlar (${_have.length})'),
                subtitle: const Text('Seç, elindekilerle yapılabilecekler öne gelsin'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final ing in allIngredients)
                      FilterChip(
                        label: Text(ing),
                        selected: _have.contains(ing),
                        onSelected: (v) => setState(() => v ? _have.add(ing) : _have.remove(ing)),
                      ),
                  ]),
                  if (_have.isNotEmpty)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: () => setState(_have.clear), child: const Text('Seçimi temizle')),
                    ),
                ],
              ),
            ),
            if (meal == Meal.tatli) SliverToBoxAdapter(child: _DessertCard(allowance: widget.dessert)),
            if (rows.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: EmptyState(
                        text: _have.isNotEmpty
                            ? 'Bu malzemelerle en fazla 2 eksikle yapılabilecek tarif yok. Birkaç malzeme daha seç.'
                            : _tried && _search.text.trim().isEmpty
                                ? 'Henüz puan verdiğin tarif yok. Bir tarifi dene, sayfasından yıldız ver.'
                                : '"${_search.text.trim()}" için tarif bulunamadı.'),
                  ),
                ),
              ),
            SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final (r, missing) = rows[i];
                final (emoji, color) = recipeLook(r);
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Material(
                    color: Color.alphaBlend(color.withValues(alpha: 0.08), theme.colorScheme.surface),
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RecipePage(recipe: r, ratings: ratings))),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(children: [
                          Container(
                            width: 60,
                            height: 60,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(colors: [color.withValues(alpha: 0.75), color]),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ratings.photo(r.id) == null
                                ? RecipeArt(recipe: r, fallback: emoji, size: 56)
                                : Image.file(File(ratings.photo(r.id)!), width: 60, height: 60, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(r.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              if (missing > 0)
                                Text('$missing eksik: ${missingFor(r, _have).join(', ')}',
                                    style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600))
                              else
                                Wrap(spacing: 6, runSpacing: 4, children: [
                                  if (ratings.of(r.id) case final n?) _Pill('★' * n, const Color(0xFFD97706)),
                                  if (sugarFree(r)) _Pill('🌿 Tatlandırıcısız olur', const Color(0xFF15803D)),
                                  if (missing == 0) _Pill('✓ Hepsi var', theme.colorScheme.primary),
                                  _Pill('${_carbG(r)} karb.', _carbColor(r)),
                                  _Pill('${r.minutes} dk', theme.colorScheme.onSurfaceVariant),
                                ]),
                            ]),
                          ),
                          Icon(Icons.chevron_right, color: color),
                        ]),
                      ),
                    ),
                  ),
                );
              },
            ),
          ]),
        );
      },
    );
  }
}

String _mealEmoji(Meal? m) => switch (m) {
      null => '🍽️',
      Meal.sahur => '🌙',
      Meal.iftar => '🌅',
      Meal.ogun1 => '☀️',
      Meal.ogun2 => '🌆',
      Meal.hafif => '🥜',
      Meal.sporSonrasi => '💪',
      Meal.tatli => '🍰',
    };

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5)),
      );
}

class RecipePage extends StatelessWidget {
  const RecipePage({super.key, required this.recipe, required this.ratings});
  final Recipe recipe;
  final RecipeRatings ratings;

  /// Kamera ya da galeriden; seçicinin geçici dosyası silinebilir, uygulama klasörüne kopyalanır.
  Future<void> _pickPhoto(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Fotoğraf çek'),
              onTap: () => Navigator.pop(c, ImageSource.camera)),
          ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeriden seç'),
              onTap: () => Navigator.pop(c, ImageSource.gallery)),
        ]),
      ),
    );
    if (source == null) return;
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1200, imageQuality: 85);
    if (x == null) return;
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/recipes');
    await dir.create(recursive: true);
    final dest = '${dir.path}/${recipe.id}-${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(x.path).copy(dest);
    final old = ratings.photo(recipe.id);
    await ratings.setPhoto(recipe.id, dest);
    if (old != null) File(old).delete().ignore();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (emoji, color) = recipeLook(recipe);
    return Scaffold(
      body: CustomScrollView(slivers: [
        ListenableBuilder(
          listenable: ratings,
          builder: (context, _) {
            final photo = ratings.photo(recipe.id);
            return SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              backgroundColor: color,
              foregroundColor: Colors.white,
              actions: [
                IconButton(
                  tooltip: photo == null ? 'Yaptığın yemeğin fotoğrafını ekle' : 'Fotoğrafı değiştir',
                  icon: const Icon(Icons.add_a_photo_outlined),
                  onPressed: () => _pickPhoto(context),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                title: Text(recipe.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                background: photo != null
                    ? Stack(fit: StackFit.expand, children: [
                        Image.file(File(photo), fit: BoxFit.cover),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.black26, Colors.transparent, Colors.black54],
                            ),
                          ),
                        ),
                      ])
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [color.withValues(alpha: 0.7), color, Color.lerp(color, Colors.black, 0.3)!],
                          ),
                        ),
                        child: Align(
                          alignment: const Alignment(0.8, -0.1),
                          child: RecipeArt(recipe: recipe, fallback: emoji, size: 150),
                        ),
                      ),
              ),
            );
          },
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          sliver: SliverList.list(children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              _Pill('Net karb. ~${_carbG(recipe)}', _carbColor(recipe)),
              if (sugarFree(recipe)) _Pill('🌿 Tatlandırıcısız olur', const Color(0xFF15803D)),
              if (recipe.servings != null) _Pill('🍽 ${recipe.servings} porsiyon', theme.colorScheme.onSurfaceVariant),
              _Pill('⏱ ${recipe.minutes} dk', theme.colorScheme.onSurfaceVariant),
              for (final m in recipe.meals) _Pill('${_mealEmoji(m)} ${m.label}', color),
            ]),
            const SizedBox(height: 16),
            _RatingCard(recipe: recipe, ratings: ratings),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color.alphaBlend(color.withValues(alpha: 0.08), theme.colorScheme.surface),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text('🧺 Malzemeler', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  Text(recipe.servings == null ? 'net karb.' : 'net karb. (tümü)', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ]),
                const SizedBox(height: 8),
                for (final (name, amount) in recipe.ingredients)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(name, style: theme.textTheme.bodyLarge)),
                      Text(amount,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
                      SizedBox(
                        width: 56,
                        child: Text('${(ingredientNetCarb(name, amount) ?? 0).toStringAsFixed(1)} g',
                            textAlign: TextAlign.end,
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ),
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: 24),
            Text('👨‍🍳 Yapılışı', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (final (i, step) in recipe.steps.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: color,
                    child: Text('${i + 1}', style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(step, style: theme.textTheme.bodyLarge?.copyWith(height: 1.4))),
                ]),
              ),
            const SizedBox(height: 20),
            if (recipe.source != null)
              SelectableText('📖 Kaynak: ${recipe.source}\nNet karbonhidrat kaynağın verdiği değer; malzeme satırlarındaki değerler USDA ile hesaplandı.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))
            else
              Text('Sebat tarifi. Net karbonhidrat, malzeme malzeme USDA FoodData Central verisiyle hesaplandı'
                  '${recipe.servings == null ? '' : ' ve ${recipe.servings} porsiyona bölündü'}.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ]),
        ),
      ]),
    );
  }
}

/// Denenen tarife 1–5 yıldız; aynı yıldıza tekrar dokunmak puanı siler.
class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.recipe, required this.ratings});
  final Recipe recipe;
  final RecipeRatings ratings;

  static const _labels = ['', 'Olmamış', 'İdare eder', 'Güzel', 'Çok güzel', 'Bayıldım!'];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ratings,
        builder: (context, _) {
          final theme = Theme.of(context);
          final n = ratings.of(recipe.id) ?? 0;
          return Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)]),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n == 0 ? 'Denedin mi? Puan ver' : 'Puanın: ${_labels[n]}',
                  style: theme.textTheme.titleMedium?.copyWith(color: const Color(0xFF1F2937), fontWeight: FontWeight.w800)),
              Row(children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    key: Key('star$i'),
                    tooltip: '$i yıldız',
                    iconSize: 34,
                    onPressed: () => ratings.rate(recipe.id, i == n ? 0 : i),
                    icon: Icon(i <= n ? Icons.star_rounded : Icons.star_outline_rounded, color: const Color(0xFFD97706)),
                  ),
              ]),
            ]),
          );
        },
      );
}

const _weekdays = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

/// Haftalık tatlı hakkı: duruyor mu, ne zaman kullanıldı.
class _DessertCard extends StatelessWidget {
  const _DessertCard({required this.allowance});
  final DessertAllowance allowance;

  @override
  Widget build(BuildContext context) {
    final n = nowTr();
    final today = DateTime(n.year, n.month, n.day);
    final used = allowance.usedThisWeek(today);
    final next = weekStart(today).add(const Duration(days: 7));
    const fg = Color(0xFF1F2937);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: used == null
              ? const [Color(0xFFFCE7F3), Color(0xFFF9A8D4)]
              : const [Color(0xFFF3F4F6), Color(0xFFE5E7EB)],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(used == null ? '🍰' : '✅', style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(used == null ? 'Bu haftanın tatlı hakkı duruyor' : 'Bu haftanın tatlısını yedin',
                  style: const TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 16)),
              Text(
                used == null
                    ? 'Haftada bir gün keto tatlı. Seç, yap, tadını çıkar.'
                    : '${_weekdays[used.weekday - 1]} yedin. Sonraki hak ${longDate(next)}.',
                style: TextStyle(color: fg.withValues(alpha: 0.75)),
              ),
            ]),
          ),
        ]),
        Align(
          alignment: Alignment.centerRight,
          child: used == null
              ? FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDB2777)),
                  onPressed: () => allowance.markEaten(today),
                  icon: const Icon(Icons.cake_outlined),
                  label: const Text('Bugün tatlı yedim'),
                )
              : TextButton(
                  onPressed: () => allowance.undo(used),
                  child: const Text('Geri al', style: TextStyle(color: fg)),
                ),
        ),
      ]),
    );
  }
}
