import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/clock.dart';
import '../core/theme.dart' show kEmerald;

class PlannedNotification {
  const PlannedNotification(this.id, this.at, this.title, this.body);
  final int id;
  final tz.TZDateTime at;
  final String title;
  final String body;
}

/// FNV-1a; aynı gün+madde her zaman aynı kimliği alır, yeniden planlama çoğaltmaz.
int _stableId(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}

/// Program maddeleri bildirim göndermez (uygulamada sıradaki madde ve geri sayım var);
/// sadece her gün 10:00'da tartı hatırlatması.
List<PlannedNotification> planNotifications(List<DateTime> days, tz.TZDateTime now) => [
      for (final d in days)
        if (trAt(d, 10, 0).isAfter(now))
          PlannedNotification(_stableId('${dateKey(d)}/tarti'), trAt(d, 10, 0), 'Tartılma zamanı',
              '10:00–11:00 arası aç karnına tartıl, kiloyu Sebat\'a yaz'),
    ];

/// Bugünün su hatırlatmaları: gün boyu (oruçta iftardan sonra) 2 saatte bir.
/// O saate kadar içilmesi gerekenin gerisindeysen [due] true; içtikçe yeniden planlanır.
List<(PlannedNotification, bool due)> planWater(
    DateTime day, tz.TZDateTime now, int drunk, int target, {tz.TZDateTime? iftar}) {
  final start = iftar ?? trAt(day, 8, 0);
  final end = trAt(day, 22, 30);
  final out = <(PlannedNotification, bool)>[];
  for (var t = start.add(const Duration(hours: 2)); !t.isAfter(end); t = t.add(const Duration(hours: 2))) {
    final expected = (target * t.difference(start).inMinutes / end.difference(start).inMinutes).floor();
    out.add((
      PlannedNotification(_stableId('${dateKey(day)}/su/${t.hour}'), t, 'Su içme vakti',
          'Bugün $drunk/$target bardak; bu saate kadar $expected olmalıydı'),
      t.isAfter(now) && drunk < expected,
    ));
  }
  return out;
}

class Notifier {
  final _plugin = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'program',
      'Tartı hatırlatması',
      channelDescription: 'Her gün 10:00 tartı hatırlatması',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_sebat',
      color: kEmerald,
    ),
  );

  /// alarmClock: Doze'da ertelenmez (sabahki art arda hatırlatmalar için şart).
  static const _mode = AndroidScheduleMode.alarmClock;

  Future<void> init() => _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_sebat')),
      );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> requestPermission() async => await _android?.requestNotificationsPermission() ?? false;

  Future<bool> enabled() async => await _android?.areNotificationsEnabled() ?? false;

  /// Bugünden itibaren 7 günü baştan planlar; planlanabilen bildirim sayısını döner.
  Future<int> scheduleWeek() async {
    final now = nowTr();
    final days = [for (var i = 0; i < 7; i++) DateTime(now.year, now.month, now.day + i)];
    final plan = planNotifications(days, now);
    // Tepsideki (gösterilmiş) bildirimlere dokunma, sadece bekleyenleri sil.
    await _plugin.cancelAllPendingNotifications();
    var ok = 0;
    for (final p in plan) {
      try {
        await _plugin.zonedSchedule(
          id: p.id,
          scheduledDate: p.at,
          notificationDetails: _details,
          androidScheduleMode: _mode,
          title: p.title,
          body: p.body,
        );
        ok++;
      } catch (_) {/* biri başarısız olsa da diğerleri planlansın */}
    }
    return ok;
  }

  static const _waterDetails = NotificationDetails(
    android: AndroidNotificationDetails('su', 'Su hatırlatması',
        channelDescription: 'Su hedefinin gerisindeysen gün içinde hatırlatır', icon: 'ic_stat_sebat', color: kEmerald),
  );

  /// Bugünün su hatırlatmalarını baştan kurar; tartı hatırlatmalarına dokunmaz.
  Future<void> scheduleWater(List<(PlannedNotification, bool)> plan) async {
    for (final (p, due) in plan) {
      try {
        await _plugin.cancel(id: p.id);
        if (due) {
          await _plugin.zonedSchedule(
            id: p.id,
            scheduledDate: p.at,
            notificationDetails: _waterDetails,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: p.title,
            body: p.body,
          );
        }
      } catch (_) {/* biri başarısız olsa da diğerleri planlansın */}
    }
  }

  /// Kurulum ekranındaki deneme: 1 dakika sonra bildirim.
  Future<void> testInOneMinute() => _plugin.zonedSchedule(
        id: 1,
        scheduledDate: nowTr().add(const Duration(minutes: 1)),
        notificationDetails: _details,
        androidScheduleMode: _mode,
        title: 'Sebat deneme bildirimi',
        body: 'Bunu görüyorsan hatırlatmalar çalışıyor.',
      );
}
