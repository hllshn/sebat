# Changelog

Sürümler [Semantic Versioning](https://semver.org/lang/tr/) kuralına uyar.
`pubspec.yaml` içindeki `version: X.Y.Z+N` ile git tag'i `vX.Y.Z` her zaman aynı olmalı
(`+N` = Android versionCode, her yayında 1 artar).

## [0.3.0] - 2026-12-04
### Eklendi
- **Kitaplar sekmesi:** Risale-i Nur külliyatı (17 eser, çizilmiş kapaklarla) ve Satranç (Stefan Zweig) hazır; kaldığın sayfa, toplam sayfa, kapak fotoğrafı, "bitti" işareti ve Bitirdiklerim rafı.
- **Kilo hep önde:** Bugün ve Kilo ekranının en üstünde büyük kilo kartı (hedefe ilerleme, seri, son tartı farkı); gün gün kayıt listesi; 10 gram hassasiyet; kilo alınca uyarı.
- **Sıradaki madde ve saniye saniye geri sayım**, günün tamamlanma çubuğu.
- **Net karbonhidrat artık hesaplanıyor:** Her malzemenin değeri USDA FoodData Central'dan (SR Legacy), ölçüler grama çevrilip toplanıyor. Tarif sayfasında malzeme malzeme karbonhidrat ve porsiyon sayısı görünür. Önceki tahminler çoğunlukla düşüktü; sebze ölçüleri gramla yazıldı, paylaşılan yemeklere porsiyon eklendi.
- **Keto tatlılar:** 7 kaynaklı tatlı (yemek.com ve Diet Doctor): cheesecake, tiramisu, panna cotta, çikolata dağı, kupta kek, çikolatalı mus, brownie. 4'ü tatlandırıcısız yapılabilir (🌿). Tarif sayfasında kaynak linki ve porsiyon sayısı. Haftada bir tatlı hakkı takibi: "Bugün tatlı yedim" deyince hak o hafta için kapanır, Pazartesi yenilenir.
- **Mutfak:** 22 yeni keto tarif (toplam 68): çılbır, karides güveç, kremalı mantarlı tavuk, kabak spagetti, mantar ve kabak çorbası… Tarif kartları ve sayfası ana malzemeye göre renkli ve emojili, karbonhidrat trafik ışığı. Denenen tariflere 1–5 yıldız verilir, "Denediklerim" filtresi en beğenilenleri öne alır. Tarif adına ya da malzemeye göre arama (Türkçe harf farkına takılmaz).
- **Ana ekran widget'ı:** Bugünün 6 vakti, sıradaki vurgulu, saniye saniye kalan süre.
- **Puan ve rozetler:** Yapılan maddeler puan kazandırır (namaz 10, spor 20, ALES 15…), mükemmel gün +50, seviyeler, 18 rozet, yeni rozette kutlama.
- **Ramazan başlangıcı** Bugün ekranından değiştirilebilir (varsayılan 8 Şubat 2027).
### Değişti
- **Yeni logo:** İç içe iki sekiz köşeli yıldız ve kehribar baklava (sebat: sağlam durmak). Uygulama ikonu, Android 13 temalı ikon, bildirim ikonu, widget; kaynak `design-system/sebat/logo.py`.
- Program maddeleri artık bildirim göndermez; sadece her gün 10:00'da tartı hatırlatması.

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
