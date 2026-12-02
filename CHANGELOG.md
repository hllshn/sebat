# Changelog

Sürümler [Semantic Versioning](https://semver.org/lang/tr/) kuralına uyar.
`pubspec.yaml` içindeki `version: X.Y.Z+N` ile git tag'i `vX.Y.Z` her zaman aynı olmalı
(`+N` = Android versionCode, her yayında 1 artar).

## [0.2.0] - 2026-12-02
### Eklendi
- **Bugün ekranı:** Günün programı vakitlere göre; şu anki madde vurgulu, maddeler dokunarak "yapıldı" işaretlenir, günler arası gezinme, sıradaki namaza kalan süre.
- **Namaz vakitleri:** Telefonda Diyanet yöntemiyle hesap (Diyanet'ten en fazla 3 dk fark, testle doğrulandı) + internet varsa Diyanet vakitleri (Kayseri) günde bir kez çekilir.
- **Program şablonları:** Pazartesi/Perşembe oruç, Salı/Perşembe/Cumartesi spor, Pazar Dr. Forte, ALES dönüşümü (Pazar Yabancı Dil), Ramazan ve Ramazan Bayramı (Diyanet hicri tarihinden).
- **Bildirimler:** Her maddenin saatinde ve her sabah "Tartılma zamanı"; 7 gün ileri planlanır.
- **Kurulum ekranı:** Bildirim izni, Xiaomi pil kısıtlaması ve otomatik başlatma ayarları, deneme bildirimi.
- **Kilo ekranı:** Dev puntoyla kilo, VKİ ve sınıfı, hedef kilo, 7 günlük ortalama, 30/90 günlük grafik.
- **Mutfak:** 46 keto tarif, öğüne göre filtre, elindeki malzemelere göre öneri.
- **Logo:** Def ve Halil (خليل); bildirim ikonu خ.

## [0.1.0] - 2026-12-02
### Eklendi
- Flutter projesi oluşturuldu (yalnızca Android).
