const _months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
const _weekdays = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// "Cuma, 4 Aralık"
String longDate(DateTime d) => '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

/// "Cuma, 4 Aralık 2026"
String fullDate(DateTime d) => '${longDate(d)} ${d.year}';

/// 104.80 → "104.8", 30.00 → "30"
String numText(double v) => v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');

/// "4 Ara" gibi kısa tarih (grafik ekseni için).
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1].substring(0, 3)}';

/// 38 → "38 dk", 130 → "2 sa 10 dk"
String minutesText(int m) => m < 60 ? '$m dk' : (m % 60 == 0 ? '${m ~/ 60} sa' : '${m ~/ 60} sa ${m % 60} dk');
