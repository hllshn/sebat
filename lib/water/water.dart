import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/clock.dart';
import '../books/book_store.dart';
import '../core/format.dart';
import '../program/day_type.dart';
import '../score/score.dart';
import '../weight/weight_store.dart';

const glassMl = 200; // Türk su bardağı
const ketoExtraMl = 500; // keto'da glikojen ve su atılır; fazladan içilmeli
const waterBlue = Color(0xFF0284C7);

/// Normal VKİ'nin alt sınırı (18,5); su hesabının tabanı (183 cm için 61,9 kg).
double get waterBaseKg => limitKg(18.5);

/// Fazla kiloda gerçek kilo yerine: normal alt sınır + fazlalığın %40'ı.
double adjustedKg(double kg) => kg > waterBaseKg ? waterBaseKg + 0.4 * (kg - waterBaseKg) : kg;

/// Günlük su (ml): düzeltilmiş kilo × 35 ml + keto payı.
int waterMl(double kg) => (35 * adjustedKg(kg)).round() + ketoExtraMl;

int waterGlasses(double kg) => (waterMl(kg) / glassMl).ceil();

const sporExtraGlasses = 2; // 75 dk antrenmanda terle giden ~400 ml

bool isSporDay(SharedPreferences p, DateTime day) => const {DayType.sali, DayType.persembe, DayType.cumartesi, DayType.ramazanSpor}
    .contains(dayTypeFor(day, null, ramadanStart: ramadanStartOf(p)));

/// O günün hedefi: spor günü +2 bardak.
int waterTargetOn(SharedPreferences p, DateTime day, double kg) =>
    waterGlasses(kg) + (isSporDay(p, day) ? sporExtraGlasses : 0);

/// İçilen bardaklar gün gün ("water:yyyy-aa-gg").
class WaterStore extends ChangeNotifier {
  WaterStore(this._prefs);
  final SharedPreferences _prefs;

  int on(DateTime day) => _prefs.getInt('water:${dateKey(day)}') ?? 0;

  int target(DateTime day, double kg) => waterTargetOn(_prefs, day, kg);

  /// Ana ekran widget'ı sayıyı değiştirmiş olabilir; ekranlar yeniden okusun.
  void refresh() => notifyListeners();

  Future<void> add(DateTime day, int d) async {
    final n = on(day) + d;
    if (n < 0) return;
    await _prefs.setInt('water:${dateKey(day)}', n);
    notifyListeners();
  }

  /// O gün işaretlenen elektrolitler ("elektrolit:yyyy-aa-gg").
  Set<String> electrolytes(DateTime day) => (_prefs.getStringList('elektrolit:${dateKey(day)}') ?? const []).toSet();

  Future<void> toggleElectrolyte(DateTime day, String name) async {
    final s = electrolytes(day);
    if (!s.remove(name)) s.add(name);
    await _prefs.setStringList('elektrolit:${dateKey(day)}', s.toList());
    notifyListeners();
  }

  /// Tarih → bardak, en yeni önce.
  List<MapEntry<String, int>> history() => [
        for (final k in _prefs.getKeys())
          if (k.startsWith('water:')) MapEntry(k.substring(6), _prefs.getInt(k) ?? 0),
      ]..sort((a, b) => b.key.compareTo(a.key));
}

/// Su sayacı: her bardakta "+"; Bugün ekranında ve Su sekmesinde aynı kart.
class WaterCard extends StatelessWidget {
  const WaterCard({super.key, required this.store, required this.day, required this.weights});
  final WaterStore store;
  final DateTime day;
  final WeightStore weights;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, weights]),
        builder: (context, _) {
          final theme = Theme.of(context);
          final kg = weights.latest() ?? startKg;
          final target = store.target(day, kg);
          final n = store.on(day);
          final done = n >= target;
          void add(int d) {
            HapticFeedback.lightImpact();
            store.add(day, d);
          }

          return Card(
            elevation: 0,
            margin: const EdgeInsets.fromLTRB(4, 8, 4, 4),
            color: theme.colorScheme.surfaceContainerHigh,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(done ? Icons.water_drop : Icons.water_drop_outlined, color: waterBlue, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Su · $n / $target bardak',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                      Text(
                          done
                              ? 'Hedef tamam, maşallah!'
                              : '${numText(n * glassMl / 1000)} / ${numText(target * glassMl / 1000)} L · son tartı ${kgText(kg)} kg'
                                  '${target > waterGlasses(kg) ? ' · spor +$sporExtraGlasses' : ''}',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ]),
                  ),
                  IconButton(
                    tooltip: 'Bir bardak geri al',
                    onPressed: n == 0 ? null : () => add(-1),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  IconButton.filled(
                    tooltip: 'Bir bardak içtim',
                    style: IconButton.styleFrom(backgroundColor: waterBlue, minimumSize: const Size(52, 52)),
                    onPressed: () => add(1),
                    icon: const Icon(Icons.add, color: Colors.white),
                  ),
                ]),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: (n / target).clamp(0.0, 1.0), minHeight: 8, color: waterBlue),
                ),
              ]),
            ),
          );
        },
      );
}

/// Su sekmesi: bugünün sayacı, toplam, su rozetleri, hedefin hesabı ve gün gün geçmiş.
class WaterScreen extends StatelessWidget {
  const WaterScreen({super.key, required this.store, required this.weights, required this.score, required this.books});
  final WaterStore store;
  final WeightStore weights;
  final Score score;

  /// Rozet hesabı bütün verilerle yapılmalı; eksik veri, bugün kazanılmış rozeti siler.
  final BookStore books;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, weights]),
        builder: (context, _) {
          final theme = Theme.of(context);
          final kg = weights.latest() ?? startKg;
          final target = waterGlasses(kg);
          final today = todayTr();
          final past = store.history().where((e) => e.key != dateKey(today)).toList();
          int targetOf(String k) => store.target(DateTime.parse(k), kg);
          final hit = past.where((e) => e.value >= targetOf(e.key)).length;
          Widget row(String a, String b, {bool bold = false}) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Expanded(child: Text(a)),
                  Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
                ]),
              );
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text('Su', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                ),
                _TotalsCard(history: store.history()),
                WaterCard(store: store, day: today, weights: weights),
                _Electrolytes(store: store, day: today),
                _WaterBadges(badges: [
                  for (final b in score.badges(nowTr(), weights: weights, books: books))
                    if (waterBadges.contains(b.title)) b,
                ]),
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                  color: theme.colorScheme.surfaceContainerHigh,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Hedef nasıl hesaplandı', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      row('Son tartı', '${kgText(kg)} kg'),
                      row('Boy ${numText(heightM * 100)} cm → normal alt sınır (VKİ 18,5)', '${kgText(waterBaseKg)} kg'),
                      row('Hesaba katılan kilo (alt sınır + fazlanın %40\'ı)', '${kgText((adjustedKg(kg) * 10).round() / 10)} kg'),
                      row('× 35 ml', '${(35 * adjustedKg(kg)).round()} ml'),
                      row('Keto payı', '+$ketoExtraMl ml'),
                      const Divider(),
                      row('Günlük', '${waterMl(kg)} ml = $target bardak ($glassMl ml)', bold: true),
                      row('Spor günü (Salı, Perşembe, Cumartesi)', '+$sporExtraGlasses bardak'),
                      const SizedBox(height: 6),
                      Text('Her tartıda son kilona göre yeniden hesaplanır.',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ]),
                  ),
                ),
                if (past.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                    child: Text('Geçmiş · ${past.length} günün $hit gününde hedef tamam',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  for (final e in past)
                    ListTile(
                      dense: true,
                      leading: Icon(e.value >= targetOf(e.key) ? Icons.water_drop : Icons.water_drop_outlined, color: waterBlue),
                      title: Text(fullDate(DateTime.parse(e.key))),
                      trailing: Text('${e.value} / ${targetOf(e.key)}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                ],
              ],
            ),
          );
        },
      );
}

Card _card(BuildContext context, List<Widget> children) => Card(
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(4, 8, 4, 4),
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
    );

/// Tüm zamanlarda içilen su (ilk kayıttan bugüne).
class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.history});
  final List<MapEntry<String, int>> history;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final drunk = history.where((e) => e.value > 0).toList();
    final glasses = drunk.fold(0, (a, e) => a + e.value);
    final liters = glasses * glassMl / 1000;
    final first = drunk.isEmpty ? null : DateTime.parse(drunk.last.key);
    final days = first == null ? 0 : todayTr().difference(first).inDays + 1;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return _card(context, [
      Text('Tüm zamanlarda içtiğin su', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
      Text('${numText((liters * 10).round() / 10)} litre',
          style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900, color: waterBlue)),
      Text(
          first == null
              ? 'İlk bardağında sayaç başlar.'
              : '$glasses bardak · ${fullDate(first)} gününden beri ($days gün) · günlük ort. ${numText((liters / days * 10).round() / 10)} L',
          style: muted),
    ]);
  }
}

class _WaterBadges extends StatelessWidget {
  const _WaterBadges({required this.badges});
  final List<Achievement> badges;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _card(context, [
      Text('Su başarıları · ${badges.where((b) => b.earned).length}/${badges.length}',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 12,
        children: [
          for (final b in badges)
            SizedBox(
              width: 96,
              child: Semantics(
                label: '${b.title}, ${b.earned ? 'kazanıldı' : 'henüz kazanılmadı'}: ${b.desc}',
                excludeSemantics: true,
                child: Column(children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: b.earned ? waterBlue : theme.colorScheme.surfaceContainerHighest,
                    child: Icon(b.icon, color: b.earned ? Colors.white : theme.colorScheme.outline),
                  ),
                  const SizedBox(height: 4),
                  Text(b.title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(b.earnedOn != null ? shortDate(DateTime.parse(b.earnedOn!)) : b.desc,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ]),
              ),
            ),
        ],
      ),
    ]);
  }
}

/// Keto'da su ile birlikte atılan tuzlar; baş ağrısı ve kramp çoğunlukla bunların eksikliğinden.
const electrolytes = [
  ('Tuz', 'Yemeğe ya da suya 1 çay kaşığı', Icons.grain),
  ('Magnezyum', 'Takviye ya da kabak çekirdeği, ıspanak', Icons.bolt),
  ('Potasyum', 'Avokado, ıspanak, mantar, kabak', Icons.eco),
];

class _Electrolytes extends StatelessWidget {
  const _Electrolytes({required this.store, required this.day});
  final WaterStore store;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = store.electrolytes(day);
    return _card(context, [
      Text('Elektrolitler · ${on.length}/${electrolytes.length}',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
      Text('Keto\'da su ile tuz da atılır; günlük miktarı doktoruna danış.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      const SizedBox(height: 6),
      for (final (name, hint, icon) in electrolytes)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          value: on.contains(name),
          onChanged: (_) {
            HapticFeedback.selectionClick();
            store.toggleElectrolyte(day, name);
          },
          secondary: Icon(icon, color: waterBlue),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(hint),
        ),
    ]);
  }
}
