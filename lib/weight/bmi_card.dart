import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'weight_store.dart';

const bmiColors = [Color(0xFF9CA3AF), kGood, Color(0xFF2563EB), Color(0xFF7C3AED)];

/// 0 Zayıf, 1 Normal, 2 Fazla kilolu, 3 Obez (göstergedeki 4 renk).
int bmiBand(double kg) => bmi(kg) < 18.5 ? 0 : (bmiRank(kg) + 1).clamp(1, 3);

/// VKİ ölçeği: değer, renkli bant ve üstünde işaret, altında boya göre kilo aralıkları.
/// Kilo sınırları 0,1 kg aşağı yuvarlanır (o kiloya inen alttaki sınıfa girer).
class BmiCard extends StatelessWidget {
  const BmiCard({super.key, required this.kg});
  final double kg;

  static const _min = 15.0, _max = 40.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final v = bmi(kg);
    final cats = [
      ('Zayıf', 'VKİ 18,5 altı', bmiColors[0], _min, 18.5, '${kgText(limitKg(18.5))} kg ve altı'),
      ('Normal', 'VKİ 18,5 – 24,9', bmiColors[1], 18.5, 25.0,
          '${kgText(limitKg(18.5) + 0.1)} – ${kgText(normalMaxKg)} kg'),
      ('Fazla kilolu', 'VKİ 25 – 29,9', bmiColors[2], 25.0, 30.0,
          '${kgText(normalMaxKg + 0.1)} – ${kgText(limitKg(30))} kg'),
      ('Obez', 'VKİ 30 ve üstü', bmiColors[3], 30.0, _max, '${kgText(limitKg(30) + 0.1)} kg ve üstü'),
    ];
    final cur = bmiBand(kg);
    final curColor = cats[cur].$3;

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(children: [
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'VKİ\'n '),
              TextSpan(text: bmiText(kg), style: TextStyle(color: curColor, fontWeight: FontWeight.w900)),
            ]),
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(bmiClass(kg), style: TextStyle(color: curColor, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Semantics(
            label: 'VKİ ölçeği, değerin ${bmiText(kg)}, ${bmiClass(kg)}',
            excludeSemantics: true,
            child: LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth;
              double x(double b) => w * ((b - _min) / (_max - _min)).clamp(0.0, 1.0);
              final mx = x(v);
              return SizedBox(
                height: 64,
                child: Stack(clipBehavior: Clip.none, children: [
                  for (final b in [18.5, 25.0, 30.0])
                    Positioned(
                      left: x(b) - 20,
                      width: 40,
                      top: 0,
                      child: Text(b.toStringAsFixed(1),
                          textAlign: TextAlign.center, style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                  Positioned(
                    top: 16,
                    left: 0,
                    right: 0,
                    height: 14,
                    child: Row(children: [
                      for (final (i, cat) in cats.indexed)
                        Expanded(
                          flex: ((cat.$5 - cat.$4) * 10).round(),
                          child: Container(
                            margin: EdgeInsets.only(right: i == cats.length - 1 ? 0 : 2),
                            decoration: BoxDecoration(
                              color: cat.$3,
                              borderRadius: BorderRadius.horizontal(
                                left: Radius.circular(i == 0 ? 7 : 0),
                                right: Radius.circular(i == cats.length - 1 ? 7 : 0),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
                  Positioned(
                    top: 28,
                    left: (mx - 40).clamp(0.0, w - 80),
                    width: 80,
                    child: Column(children: [
                      Transform.translate(
                        offset: Offset(mx - (mx - 40).clamp(0.0, w - 80) - 40, 0),
                        child: Icon(Icons.arrow_drop_up, size: 30, color: curColor),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -10),
                        child: Text(cats[cur].$1,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: curColor, fontWeight: FontWeight.w800, fontSize: 13)),
                      ),
                    ]),
                  ),
                ]),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('Sınıf', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800))),
            Text('Kilo aralığı (${(heightM * 100).round()} cm)',
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
          ]),
          const Divider(),
          for (final (i, cat) in cats.indexed)
            Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: i == cur ? cat.$3.withValues(alpha: 0.15) : null,
                borderRadius: BorderRadius.circular(10),
                border: i == cur ? Border.all(color: cat.$3, width: 1.5) : null,
              ),
              child: Row(children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(color: cat.$3, borderRadius: BorderRadius.circular(4)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(i == cur && i == 3 ? 'Obez · ${bmiClass(kg).substring(5)}' : cat.$1,
                        style: TextStyle(fontWeight: i == cur ? FontWeight.w800 : FontWeight.w600)),
                    Text(cat.$2, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ]),
                ),
                Text(cat.$6, style: TextStyle(fontWeight: i == cur ? FontWeight.w800 : FontWeight.w500)),
              ]),
            ),
        ]),
      ),
    );
  }
}
