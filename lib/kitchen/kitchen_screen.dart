import 'package:flutter/material.dart';

import '../program/models.dart';
import 'kitchen.dart';
import 'recipes.dart';

String _carb(Recipe r) => 'Net karb. ~${r.netCarbG % 1 == 0 ? r.netCarbG.toInt() : r.netCarbG} g · ${r.minutes} dk';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key, required this.meal});

  /// Bugün ekranındaki öğünden gelince seçili öğün; null = tümü.
  final ValueNotifier<Meal?> meal;

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  final _have = <String>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<Meal?>(
      valueListenable: widget.meal,
      builder: (context, meal, _) {
        final pool = meal == null ? recipes : recipes.where((r) => r.meals.contains(meal));
        final rows = _have.isEmpty ? [for (final r in pool) (r, -1)] : rankByIngredients(pool, _have);
        return SafeArea(
          child: CustomScrollView(slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Text('Keto mutfak', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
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
                        label: Text(m?.label ?? 'Tümü'),
                        selected: meal == m,
                        onSelected: (_) => widget.meal.value = m,
                      ),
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
            if (rows.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Bu malzemelerle en fazla 2 eksikle yapılabilecek tarif yok. Birkaç malzeme daha seç.',
                        textAlign: TextAlign.center),
                  ),
                ),
              ),
            SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final (r, missing) = rows[i];
                return ListTile(
                  minVerticalPadding: 12,
                  title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(missing < 0
                      ? _carb(r)
                      : missing == 0
                          ? 'Hepsi var · ${_carb(r)}'
                          : '$missing eksik: ${missingFor(r, _have).join(', ')}'),
                  leading: missing == 0
                      ? Icon(Icons.check_circle, color: theme.colorScheme.primary, semanticLabel: 'Hepsi var')
                      : const Icon(Icons.restaurant),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RecipePage(recipe: r))),
                );
              },
            ),
          ]),
        );
      },
    );
  }
}

class RecipePage extends StatelessWidget {
  const RecipePage({super.key, required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(recipe.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(_carb(recipe), style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
          const SizedBox(height: 4),
          Text(recipe.meals.map((m) => m.label).join(' · '),
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 20),
          Text('Malzemeler', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final (name, amount) in recipe.ingredients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: Text(name, style: theme.textTheme.bodyLarge)),
                Text(amount, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ]),
            ),
          const SizedBox(height: 20),
          Text('Yapılışı', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final (i, step) in recipe.steps.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(radius: 13, child: Text('${i + 1}', style: const TextStyle(fontSize: 13))),
                const SizedBox(width: 12),
                Expanded(child: Text(step, style: theme.textTheme.bodyLarge)),
              ]),
            ),
        ],
      ),
    );
  }
}
