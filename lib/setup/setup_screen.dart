import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../notify/notifier.dart';

const _pkg = 'package:com.xelil.sebat';

/// İlk açılış: bildirim izni + Xiaomi'nin pil tasarrufunun hatırlatmaları öldürmemesi için ayarlar.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.notifier, required this.onDone});
  final Notifier notifier;
  final VoidCallback onDone;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  bool _notif = false, _battery = false, _autostart = false, _tested = false;

  Future<void> _open(AndroidIntent primary, [AndroidIntent? fallback]) async {
    try {
      await primary.launch();
    } catch (_) {
      await (fallback ?? const AndroidIntent(action: 'android.settings.APPLICATION_DETAILS_SETTINGS', data: _pkg)).launch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final steps = [_notif, _battery, _autostart, _tested].where((d) => d).length;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Align(alignment: Alignment.centerLeft, child: SebatLogo(size: 64)),
            const SizedBox(height: 16),
            Text('Hoş geldin', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'Sebat her sabah 10:00\'da tartı hatırlatması gönderir. Xiaomi telefonlar pil tasarrufu için uygulamaları kapatabildiğinden '
              'üç ayarı bir kez yapman gerekiyor.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: steps / 4, minHeight: 8, color: kGold),
                ),
              ),
              const SizedBox(width: 12),
              Text('$steps/4', style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 16),
            _Step(
              n: 1,
              title: 'Bildirim izni',
              text: 'Hatırlatmaların gelebilmesi için izin ver.',
              done: _notif,
              action: 'İzin ver',
              onTap: () async {
                final ok = await widget.notifier.requestPermission();
                setState(() => _notif = ok);
              },
            ),
            _Step(
              n: 2,
              title: 'Pil kısıtlamasını kaldır',
              text: 'Açılan pencerede "İzin ver"e dokun. Sonra Ayarlar › Uygulamalar › Sebat › Pil tasarrufu › "Kısıtlama yok" seç.',
              done: _battery,
              action: 'Ayarı aç',
              onTap: () async {
                await _open(const AndroidIntent(action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS', data: _pkg));
                setState(() => _battery = true);
              },
            ),
            _Step(
              n: 3,
              title: 'Otomatik başlatma',
              text: 'Listede Sebat\'ı bul ve anahtarı aç. Telefon yeniden başlayınca hatırlatmalar böylece kaybolmaz.',
              done: _autostart,
              action: 'Ayarı aç',
              onTap: () async {
                await _open(const AndroidIntent(
                  componentName: 'com.miui.permcenter.autostart.AutoStartManagementActivity',
                  package: 'com.miui.securitycenter',
                ));
                setState(() => _autostart = true);
              },
            ),
            _Step(
              n: 4,
              title: 'Dene',
              text: 'Bir dakika sonra deneme bildirimi gelir. Ekranı kilitleyip bekle.',
              done: _tested,
              action: 'Deneme gönder',
              onTap: () async {
                await widget.notifier.testInOneMinute();
                setState(() => _tested = true);
              },
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: widget.onDone,
              child: const Text('Başla', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, required this.text, required this.done, required this.action, required this.onTap});
  final int n;
  final String title, text, action;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: done ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
                child: done
                    ? Icon(Icons.check, size: 16, color: theme.colorScheme.onPrimary, semanticLabel: 'Tamam')
                    : Text('$n', style: TextStyle(color: theme.colorScheme.onSurface)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 8),
            Text(text, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight, child: OutlinedButton(onPressed: onTap, child: Text(action))),
          ],
        ),
      ),
    );
  }
}
