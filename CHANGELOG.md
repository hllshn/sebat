# Changelog

Sürümler [Semantic Versioning](https://semver.org/lang/tr/) kuralına uyar.
`pubspec.yaml` içindeki `version: X.Y.Z+N` ile git tag'i `vX.Y.Z` her zaman aynı olmalı
(`+N` = Android versionCode, her yayında 1 artar).

## [Yayınlanmamış]
### Eklendi
- **Yedekleme:** Bütün kayıtlar tek dosyaya yedeklenir, istenen yere (Drive, İndirilenler) kaydedilir ve geri yüklenir. Bugün ekranının sonunda ve haftalık değerlendirmede; son yedek tarihi gösterilir.
- **Haftalık değerlendirme ekranı:** Pazar 22:00 maddesindeki düğmeyle; kilo, VKİ, su, namaz, mükemmel gün, spor, ALES, okuma, biten kitap ve rozetler geçen haftayla karşılaştırmalı. Sonunda bel ölçüsü ve yedek.
- **Yıl özeti:** Başarılar ekranından, aynı özet bir yıl için.
- **Bütün rozetlerde kutlama:** Su, tartı ve kitaptan gelen rozetler de kutlanır.
- **Su hatırlatmaları:** Gün içinde 2 saatte bir, o saate kadar içilmesi gerekenin gerisindeysen; oruç günlerinde iftardan sonra. Spor günü hedefe +2 bardak.
- **Okuma hızı:** Sayfa girişleri tarihli tutulur; kitapta günlük sayfa ve tahmini bitiş tarihi.
- **Bel çevresi:** Kilo sekmesinde ve haftalık değerlendirmede; 94/102 cm risk eşikleri, öncekine göre fark.
- **Elektrolitler:** Su sekmesinde günlük tuz, magnezyum, potasyum işaretleri.
- **Widget'ta su sayacı:** Namaz widget'ında bugünkü bardak/hedef ve uygulamayı açmadan "+ bardak".
- **Yemek fotoğrafı:** Tarif sayfasından çekilir ya da galeriden seçilir; kartta ve başlıkta görünür.
- **Su sekmesi:** Günlük hedef son tartıdan otomatik hesaplanır (normal VKİ alt sınırı + fazlanın %40'ı, × 35 ml, keto için +500 ml; 200 ml bardak). Bugün ekranında ve sekmede ＋/− sayaç, gün gün geçmiş, tüm zamanların toplam litresi, hesabın adım adım dökümü ve su rozetleri.
- **VKİ göstergesi:** Renkli ölçek ve işaret, 183 cm'ye göre sınıf/kilo aralığı tablosu. Sınırlar üstten alınır (100,4 kg Fazla kilolu, 83,7 kg Normal); sonraki sınıfa kalan kilo kilo kartında yazar, sınıf inince kutlama çıkar.
- **Tüm tartılar kart oldu:** Sınıf renginde şerit, VKİ ve sınıf, önceki tartıya göre kilo ve VKİ farkı, "Yeni sınıf!" etiketi.
- **Kitap tarihleri:** Başlama tarihi kaydedilir; başlama ve bitirme tarihi dokunarak değiştirilebilir; "X günde bitti"; tekrar okumaya alınınca eski bitirme tarihi saklanır.
- **Rozetler tarihli ve kalıcı:** Kazanıldığı gün saklanır, seri bozulsa da rozet kalır. Başarılar ekranında Geçmiş zaman çizelgesi (rozetler, kitaplar, mükemmel günler).
- 24 yeni rozet (Mükemmel ay, 100 gün seri, Sabahçı, Kuran dostu, Obeziteye veda, Su ustası, 1 ton su…).
- **Tarif görselleri malzemelerden:** Her tarif kendi 2–3 ana malzemesinin emojileriyle çizilir (menemen 🥚🍅🫑); 75 tarifte 74 farklı görsel. Yağ, su, tatlandırıcı gibi ortak malzemeler görsele girmez.
### Düzeltildi
- VKİ tek ondalığa aşağı kesilerek gösterilir; 29,95 artık "30,0 · Fazla kilolu" diye çelişmez.

## [1.0.0] - 2026-12-04
### Eklendi
- **Sınav sekmesi (ALES, YDS):** Hedef net girilir; deneme netleri tarihleriyle kaydedilir (ALES sayısal + sözel, YDS tek net ve yaklaşık puan). Son net, en iyi net, hedefe kalan net, ilerleme çubuğu, gidişat grafiği; kaydırarak silme.
- **Geçmiş tartı:** Kilo girerken tarih seçilebilir, eski tartılar tarihleriyle eklenir. Tüm tartılar listesi yıl dahil tam tarihle; dokununca düzenleme (kilo ya da tarih), kaydırarak silme.
- **Bitirdiklerim istatistikleri:** Toplam, bu yıl, Risale, diğer ve sayfa sayısı; bitirilen kitaplar sıra numarası ve bitiş tarihiyle.
### Değişti
- **Kilo grafiği daha anlaşılır:** Tartılar tek çizgiyle birleşir; kilo verdiğin parça yeşil, aldığın parça kırmızı. Kesikli çizgi başlangıç kilon, son kilo noktanın üstünde yazar, eksende birim var. 30 gün, 90 gün ve Tümü seçenekleri; boş günler grafiği sağa sıkıştırmaz. Sınav grafiği aynı çizimi kullanır (kesikli çizgi hedef, yukarı çıkmak iyi).
- Kod sadeleştirildi: kullanılmayan sabit ve getter silindi, "bugün" hesabı tek yerde, sayı biçimi tek fonksiyon, deneme listesi kayıtta sıralı tutulur.
### Düzeltildi
- **Program süreleri artık çakışmıyor:** Saati sabit bloklar (İş, Aile vakti, Oyun, Dr. Forte…) vakte göre kayan namaz ve öğünle kesişince blok orada bölünür, kalanı "(devam)" olarak namazdan 15 dk / öğünden 20 dk sonra sürer. Bir yıllık testte hiçbir madde süreli bir maddenin içine düşmüyor. Maddelerde bitiş saati yazar.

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
