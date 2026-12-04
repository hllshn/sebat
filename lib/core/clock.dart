import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Uygulama her zaman Kayseri (İstanbul) saatiyle çalışır, cihaz saat dilimine bakmaz.
void initClock() => tzdata.initializeTimeZones();

tz.Location get trLocation => tz.getLocation('Europe/Istanbul');

tz.TZDateTime nowTr() => tz.TZDateTime.now(trLocation);

/// Bugünün başı (saat 00:00), Türkiye saatiyle.
DateTime todayTr() {
  final n = nowTr();
  return DateTime(n.year, n.month, n.day);
}

tz.TZDateTime trAt(DateTime day, int hour, int minute) =>
    tz.TZDateTime(trLocation, day.year, day.month, day.day, hour, minute);

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
