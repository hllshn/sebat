<div align="center">

<img src="assets/logo.svg" width="120" alt="Sebat logosu" />

# Sebat

**Vakitlere göre akan bir gün, adım adım verilen kilolar, bitirilen kitaplar.**

*Sebat: bir yolda sağlam durmak, vazgeçmemek.*

![Sürüm](https://img.shields.io/badge/s%C3%BCr%C3%BCm-1.0.0-065F46?style=flat-square)
![Android](https://img.shields.io/badge/Android-uygulama-F59E0B?style=flat-square&logo=android&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-Dart-065F46?style=flat-square&logo=flutter&logoColor=white)
![Testler](https://img.shields.io/badge/test-65%20ge%C3%A7iyor-059669?style=flat-square)

</div>

---

<table>
<tr>
<td width="46%" align="center">
<img src="docs/screenshots/bugun.png" width="300" alt="Bugün ekranı: kilo kartı, sıradaki madde ve geri sayım, seviye kartı" />
</td>
<td>

### Ne yapar?

⚖️ **Kilo hep önde.** Her ekranın başında büyük kilo kartı var: hedefe ilerleme, üst üste tartılan gün serisi, son tartıdaki fark. Kilo 10 gram hassasiyetle gün gün kaydedilir; geçmiş tartılar da tarihiyle eklenir. Bir önceki tartıdan fazlaysa uygulama uyarır.

🕰️ **Vakitlere göre akan program.** Gün, Diyanet'in Kayseri namaz vakitlerine göre kurulur: namaz, Kuran, okuma, iş, kaylule, spor, ALES, aile vakti. Uygulamayı açınca şu anki iş, sıradaki iş ve saniye saniye geri sayım görünür.

🌙 **Oruç ve Ramazan.** Pazartesi-Perşembe orucu, sahur ve iftar. Ramazan başlangıcı uygulamadan seçilir, program o günden itibaren teravihli Ramazan düzenine ve bayrama geçer.

🎯 **ALES ve YDS.** Hedef neti gir, her denemenin netlerini tarihiyle kaydet; hedefe kalan net, en iyi deneme ve gidişat grafiği görünür.

📚 **Kitaplık.** Risale-i Nur külliyatı ve diğer kitaplar ayrı raflarda. Kaldığın sayfa, kapak fotoğrafı, "bitti" işareti; Bitirdiklerim'de sayılar (toplam, bu yıl, Risale, sayfa) ve bitiş tarihleri.

🏆 **Puan ve rozetler.** İşaretlenen her madde puan kazandırır. Seviyeler Mübtedi'den Kâmil'e kadar gider, 18 rozet var, mükemmel güne bonus verilir.

🥑 **Keto mutfak.** 75 tarif; net karbonhidrat USDA verisiyle malzeme malzeme hesaplanır, 7 keto tatlı kaynaklı ve haftada bir hakkı takip edilir, ana malzemeye göre renkli kartlar, denediklerine yıldız puanı, ada ya da malzemeye göre arama, öğüne göre filtre, elindeki malzemeye göre öneri.

</td>
</tr>
</table>

## 📱 Ana ekran widget'ı

Bugünün altı vakti, sıradaki vakit vurgulu ve ona kalan süre saniye saniye görünür. Widget'ta programdaki şu anki iş ve sonraki iş de yazar. Vakit girince ya da yeni bir madde başlayınca widget kendini yeniler.

> Ana ekranda boş yere basılı tut › **Widget'lar** › **Sebat** › *Namaz vakitleri*

## 🔔 Bildirimler

Bildirim az ve öz: sadece her gün **10:00'da tartı hatırlatması** gelir. Programın geri kalanı uygulamada ve widget'ta.

## 📦 Telefona kurulum

```bash
flutter build apk --release
```

1. `build/app/outputs/flutter-apk/app-release.apk` dosyasını telefona at (USB, kablosuz `adb install -r` ya da dosya paylaşımı).
2. Telefonda dosyaya dokun, "bilinmeyen kaynaklardan yüklemeye" izin ver, kur.
3. İlk açılıştaki kurulum ekranında bildirim iznini ver; Xiaomi'de pil kısıtlamasını kaldır ve otomatik başlatmayı aç.

## 🛠️ Geliştirme

```bash
flutter test      # 65 test
flutter analyze
```

| Klasör | İçerik |
|---|---|
| `lib/today` | Bugün ekranı, sıradaki madde, geri sayım |
| `lib/program` | Gün tipleri ve günlük şablonlar ([`docs/PROGRAM.md`](docs/PROGRAM.md)) |
| `lib/prayer` | Diyanet vakitleri ve internetsiz hesap |
| `lib/weight` | Kilo kartı, kayıt, grafik |
| `lib/exam` | ALES ve YDS denemeleri |
| `lib/books` | Kitaplık |
| `lib/score` | Puan, seviye, rozetler |
| `lib/kitchen` | Keto tarifler |
| `lib/widget` + `android/.../PrayerWidget.kt` | Ana ekran widget'ı |

**Sürüm kuralı:** `pubspec.yaml` içindeki `X.Y.Z+N` ile git etiketi `vX.Y.Z` her zaman aynıdır. Değişiklikler [`CHANGELOG.md`](CHANGELOG.md) dosyasında.

## 🎨 Logo

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-lockup-dark.svg" />
  <img src="assets/logo-lockup.svg" width="260" alt="Sebat yatay logo" />
</picture>

İç içe iki sekiz köşeli yıldız, ortada kehribar bir baklava: dışarıdan içe doğru sabitlenen bir merkez. Renkler zümrüt `#065F46`, krem `#FBF5E6` ve kehribar `#F59E0B`.

Bütün ikonlar `design-system/sebat/logo.py` scriptinden üretilir: uygulama ikonu, Android 13 temalı ikon, bildirim ikonu ve SVG'ler.
