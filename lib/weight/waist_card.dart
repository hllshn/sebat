import 'package:flutter/material.dart';

import '../core/clock.dart';
import '../core/format.dart';
import '../core/theme.dart';
import 'weight_store.dart';

/// Erkekte bel çevresi riski (WHO/IDF): 94 cm üstü artmış, 102 cm üstü yüksek.
const waistRisk = 94.0, waistHighRisk = 102.0;

(String, Color) waistLevel(double cm) => cm > waistHighRisk
    ? ('Yüksek risk', kBad)
    : cm > waistRisk
        ? ('Artmış risk', const Color(0xFFD97706))
        : ('Sağlıklı', kGood);

/// Son bel ölçüsü, öncekine göre fark ve risk eşikleri; haftada bir göbek hizasından ölçülür.
class WaistCard extends StatelessWidget {
  const WaistCard({super.key, required this.store});
  final WeightStore store;

  Future<void> _enter(BuildContext context) async {
    final ctrl = TextEditingController();
    String? error;
    final cm = await showDialog<double>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Bel çevresi'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              suffixText: 'cm',
              helperText: 'Göbek hizasından, nefes verince',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Vazgeç')),
            FilledButton(
              onPressed: () {
                final v = double.tryParse(ctrl.text.trim().replaceAll(',', '.'));
                if (v == null || v < 50 || v > 200) return set(() => error = '50 ile 200 arasında yaz');
                Navigator.pop(c, (v * 10).round() / 10);
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (cm != null) await store.putWaist(todayTr(), cm);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final theme = Theme.of(context);
          final all = store.waists();
          final last = all.lastOrNull;
          final diff = all.length < 2 ? null : last!.value - all[all.length - 2].value;
          final level = last == null ? null : waistLevel(last.value);
          return Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerHigh,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Icon(Icons.straighten, color: level?.$2 ?? theme.colorScheme.onSurfaceVariant, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(last == null ? 'Bel çevresi' : 'Bel çevresi · ${numText(last.value)} cm',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    Text(
                      last == null
                          ? 'Haftada bir ölç; erkekte ${waistRisk.round()} cm altı sağlıklı'
                          : '${level!.$1}${diff == null || diff == 0 ? '' : ' · ${diff > 0 ? '+' : '−'}${numText(diff.abs())} cm'}'
                              ' · ${longDate(DateTime.parse(last.key))}',
                      style: TextStyle(color: level?.$2 ?? theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600),
                    ),
                    if (last != null && last.value > waistRisk)
                      Text('Sağlıklı sınır ${waistRisk.round()} cm: ${numText(last.value - waistRisk)} cm kaldı',
                          style: theme.textTheme.bodySmall),
                  ]),
                ),
                FilledButton.tonal(onPressed: () => _enter(context), child: Text(last == null ? 'Ölç' : 'Yeni ölçü')),
              ]),
            ),
          );
        },
      );
}
