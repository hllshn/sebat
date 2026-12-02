import 'dart:ui' show Color;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/clock.dart';
import '../core/format.dart';
import '../prayer/prayer_repo.dart';
import '../program/day_type.dart';
import '../program/models.dart';
import '../program/schedule.dart';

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

List<PlannedNotification> planNotifications(List<List<Item>> days, tz.TZDateTime now) {
  final out = <PlannedNotification>[];
  void add(String key, tz.TZDateTime at, String title, String body) {
    if (at.isAfter(now)) out.add(PlannedNotification(_stableId(key), at, title, body));
  }

  for (final items in days) {
    for (final i in items) {
      final key = dateKey(i.start);
      final body = i.meal != null
          ? '${i.meal!.label} · tarifler Mutfak sekmesinde'
          : i.duration != null
              ? minutesText(i.duration!.inMinutes)
              : 'Sebat';
      add('$key/${i.id}', i.start, i.title, body);
      if (i.id == 'namaz-sabah') {
        add('$key/tarti', i.start.add(const Duration(minutes: 5)), 'Tartılma zamanı',
            'Aç karnına tartılıp Kilo sekmesine yaz');
      }
    }
  }
  return out;
}

class Notifier {
  final _plugin = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'program',
      'Program hatırlatmaları',
      channelDescription: 'Programdaki her maddenin saatinde gelen hatırlatma',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_sebat',
      color: Color(0xFF065F46),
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
  Future<int> scheduleWeek(PrayerRepo repo) async {
    final now = nowTr();
    final days = [
      for (var i = 0; i < 7; i++)
        () {
          final d = DateTime(now.year, now.month, now.day + i);
          final t = repo.forDay(d);
          return buildDay(d, t, dayTypeFor(d, t.hijri));
        }(),
    ];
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
