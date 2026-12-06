import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/clock.dart';
import '../core/format.dart';

/// Yeniden hesaplanan/çekilen önbellekler yedeğe girmez.
bool _isCache(String k) =>
    k.startsWith('diyanet:') || const {'diyanetSyncedOn', 'widgetPlan', 'waterTargets', 'scheduledOn', 'lastBackup'}.contains(k);

/// Bütün kullanıcı verisi tek JSON: tartılar, su, işaretler, kitaplar, rozetler, sınavlar…
String exportJson(SharedPreferences p) => const JsonEncoder.withIndent(' ').convert({
      'app': 'sebat',
      'v': 1,
      'at': nowTr().toIso8601String(),
      'data': {for (final k in p.getKeys()) if (!_isCache(k)) k: p.get(k)},
    });

/// Yedeği geri yükler: mevcut veriler silinip yedektekiler yazılır. Bozuk dosyada FormatException, veriye dokunmaz.
Future<int> importJson(SharedPreferences p, String raw) async {
  final Object? j;
  try {
    j = jsonDecode(raw);
  } catch (_) {
    throw const FormatException('Dosya Sebat yedeği değil');
  }
  if (j is! Map || j['app'] != 'sebat' || j['data'] is! Map) throw const FormatException('Dosya Sebat yedeği değil');
  final data = (j['data'] as Map).cast<String, Object?>();
  for (final v in data.values) {
    if (v is! String && v is! num && v is! bool && !(v is List && v.every((e) => e is String))) {
      throw const FormatException('Yedekte tanınmayan değer var');
    }
  }
  for (final k in p.getKeys().where((k) => !_isCache(k)).toList()) {
    await p.remove(k);
  }
  for (final MapEntry(:key, :value) in data.entries) {
    switch (value) {
      case String v: await p.setString(key, v);
      case int v: await p.setInt(key, v);
      case double v: await p.setDouble(key, v);
      case bool v: await p.setBool(key, v);
      case List v: await p.setStringList(key, v.cast<String>());
    }
  }
  return data.length;
}

/// "Son yedek: 3 gün önce" ve iki düğme; Bugün ekranının sonunda ve haftalık değerlendirmede.
class BackupTile extends StatefulWidget {
  const BackupTile({super.key, required this.prefs});
  final SharedPreferences prefs;

  @override
  State<BackupTile> createState() => _BackupTileState();
}

class _BackupTileState extends State<BackupTile> {
  void _say(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _export() async {
    final now = nowTr();
    final uri = await FilePicker.saveFile(
      fileName: 'sebat-yedek-${dateKey(now)}.json',
      bytes: utf8.encode(exportJson(widget.prefs)),
      mimeType: 'application/json',
      dialogTitle: 'Yedeği nereye kaydedelim?',
    );
    if (uri == null) return;
    await widget.prefs.setString('lastBackup', dateKey(now));
    setState(() {});
    _say('Yedek kaydedildi. Drive\'a ya da bilgisayara da kopyalayabilirsin.');
  }

  Future<void> _import() async {
    final f = await FilePicker.pickFile(dialogTitle: 'Sebat yedeğini seç');
    if (f == null || !mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Yedek yüklensin mi?'),
        content: const Text('Telefondaki bütün Sebat kayıtları silinip yerine yedektekiler gelecek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Yükle')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await importJson(widget.prefs, utf8.decode(await f.readAsBytes()));
    } on FormatException catch (e) {
      return _say(e.message);
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: const Text('Yedek yüklendi'),
        content: const Text('Uygulama kapanacak; yeniden açınca kayıtların gelir.'),
        actions: [FilledButton(onPressed: () => SystemNavigator.pop(), child: const Text('Tamam'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = widget.prefs.getString('lastBackup');
    final days = last == null ? null : todayTr().difference(DateTime.parse(last)).inDays;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(4, 8, 4, 4),
      color: theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.cloud_upload_outlined, color: days == null || days > 7 ? theme.colorScheme.error : null),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                days == null
                    ? 'Hiç yedek alınmadı'
                    : 'Son yedek: ${days == 0 ? 'bugün' : '$days gün önce'} (${longDate(DateTime.parse(last!))})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ]),
          Text('Kayıtların sadece bu telefonda. Haftada bir yedek al, Drive\'a koy.',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          Row(children: [
            FilledButton.tonalIcon(onPressed: _export, icon: const Icon(Icons.save_alt), label: const Text('Yedek al')),
            const SizedBox(width: 8),
            TextButton.icon(onPressed: _import, icon: const Icon(Icons.restore), label: const Text('Yedekten yükle')),
          ]),
        ]),
      ),
    );
  }
}
