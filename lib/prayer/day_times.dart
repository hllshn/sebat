import 'dart:convert';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/clock.dart';

const _kayseri = Coordinates(38.7205, 35.4826);

class DayTimes {
  DayTimes({
    required this.imsak,
    required this.gunes,
    required this.ogle,
    required this.ikindi,
    required this.aksam,
    required this.yatsi,
    this.hijri,
    this.fromDiyanet = false,
  });

  final tz.TZDateTime imsak, gunes, ogle, ikindi, aksam, yatsi;
  final String? hijri;
  final bool fromDiyanet;

  Map<String, dynamic> toJson() => {
        'imsak': imsak.toIso8601String(),
        'gunes': gunes.toIso8601String(),
        'ogle': ogle.toIso8601String(),
        'ikindi': ikindi.toIso8601String(),
        'aksam': aksam.toIso8601String(),
        'yatsi': yatsi.toIso8601String(),
        'hijri': hijri,
        'fromDiyanet': fromDiyanet,
      };

  factory DayTimes.fromJson(Map<String, dynamic> j) {
    tz.TZDateTime t(String k) => tz.TZDateTime.from(DateTime.parse(j[k] as String), trLocation);
    return DayTimes(
      imsak: t('imsak'),
      gunes: t('gunes'),
      ogle: t('ogle'),
      ikindi: t('ikindi'),
      aksam: t('aksam'),
      yatsi: t('yatsi'),
      hijri: j['hijri'] as String?,
      fromDiyanet: j['fromDiyanet'] == true,
    );
  }
}

/// İnternetsiz yedek: Diyanet yöntemine yakın hesap (adhan_dart turkiye).
DayTimes calculateTimes(DateTime day) {
  final p = PrayerTimes(
    date: DateTime(day.year, day.month, day.day),
    coordinates: _kayseri,
    calculationParameters: CalculationMethodParameters.turkiye(),
  );
  tz.TZDateTime tr(DateTime t) => tz.TZDateTime.from(t, trLocation);
  return DayTimes(
    imsak: tr(p.fajr),
    gunes: tr(p.sunrise),
    ogle: tr(p.dhuhr),
    ikindi: tr(p.asr),
    aksam: tr(p.maghrib),
    yatsi: tr(p.isha),
  );
}

/// ezanvakti.emushaf.net (Diyanet aynası) yanıtını çözer; bozuk veride FormatException.
List<DayTimes> parseDiyanet(String body) {
  final Object? data;
  try {
    data = jsonDecode(body);
  } catch (_) {
    throw const FormatException('Diyanet yanıtı JSON değil');
  }
  if (data is! List) throw const FormatException('Diyanet yanıtı liste değil');
  return data.map((e) {
    if (e is! Map) throw const FormatException('Diyanet kaydı bozuk');
    String f(String k) {
      final v = e[k];
      if (v is! String) throw FormatException('Diyanet kaydında $k yok');
      return v;
    }

    final date = f('MiladiTarihKisa').split('.');
    if (date.length != 3) throw const FormatException('Tarih bozuk');
    final day = DateTime(int.parse(date[2]), int.parse(date[1]), int.parse(date[0]));
    tz.TZDateTime t(String k) {
      final hm = f(k).split(':');
      if (hm.length != 2) throw FormatException('$k saati bozuk');
      return trAt(day, int.parse(hm[0]), int.parse(hm[1]));
    }

    return DayTimes(
      imsak: t('Imsak'),
      gunes: t('Gunes'),
      ogle: t('Ogle'),
      ikindi: t('Ikindi'),
      aksam: t('Aksam'),
      yatsi: t('Yatsi'),
      hijri: e['HicriTarihUzun'] as String?,
      fromDiyanet: true,
    );
  }).toList();
}
