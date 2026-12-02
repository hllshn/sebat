# Sebat

Günlük düzen uygulaması (Android): vakitlere göre akan program, hatırlatmalar, kilo/VKİ takibi ve keto tarifler. Kayseri için ayarlıdır.

- Program: `docs/PROGRAM.md`
- Tasarım: `docs/superpowers/specs/2026-12-02-sebat-v0.2-design.md`

## Telefona kurulum
1. `flutter build apk --release`
2. `build/app/outputs/flutter-apk/app-release.apk` dosyasını telefona at (USB ya da dosya paylaşımı).
3. Telefonda dosyaya dokun, "bilinmeyen kaynaklardan yüklemeye" izin ver, kur.
4. İlk açılıştaki kurulum ekranındaki 4 adımı tamamla.

## Geliştirme
`flutter test` · `flutter analyze` · Sürüm: `pubspec.yaml` `X.Y.Z+N` = git tag `vX.Y.Z`, değişiklikler `CHANGELOG.md`.
