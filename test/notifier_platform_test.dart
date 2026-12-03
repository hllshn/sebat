import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/clock.dart';
import 'package:sebat/notify/notifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  initClock();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    var zoned = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'zonedSchedule' && zoned++ == 0) {
        throw PlatformException(code: 'exact_alarms_not_permitted');
      }
      return null;
    });
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('bir madde planlanamazsa diğerleri yine planlanır, hata dışarı taşmaz', () async {
    final n = await Notifier().scheduleWeek();
    final zoned = calls.where((c) => c.method == 'zonedSchedule').length;
    expect(zoned, greaterThanOrEqualTo(6));
    expect(n, zoned - 1);
  });

  test('tepsideki bildirimleri silmez, sadece bekleyenleri iptal eder', () async {
    await Notifier().scheduleWeek();
    expect(calls.map((c) => c.method), isNot(contains('cancelAll')));
    expect(calls.map((c) => c.method), contains('cancelAllPendingNotifications'));
  });

  test('Doze uykusunda gecikmemesi için alarmClock modu kullanılır', () async {
    await Notifier().scheduleWeek();
    final z = calls.firstWhere((c) => c.method == 'zonedSchedule');
    expect(((z.arguments as Map)['platformSpecifics'] as Map)['scheduleMode'], 'alarmClock');
  });

  test('manifest Android 12 için SCHEDULE_EXACT_ALARM içerir, bildirim ikonu küçültmeden korunur', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.SCHEDULE_EXACT_ALARM" android:maxSdkVersion="32"'));
    final keep = File('android/app/src/main/res/raw/keep.xml');
    expect(keep.existsSync(), isTrue);
    expect(keep.readAsStringSync(), contains('@drawable/ic_stat_sebat'));
  });
}
