import 'package:flutter/material.dart';

// Marka paleti: design-system/sebat/MASTER.md ile aynı. Ekranlarda ham hex yerine bunlar kullanılır.
const kEmerald = Color(0xFF065F46);
const kGold = Color(0xFFF59E0B);
const kAmber = Color(0xFFFBBF24);
const kGood = Color(0xFF059669);
const kBad = Color(0xFFDC2626);
const kStreak = Color(0xFFEA580C);
const kInk = Color(0xFF1F2937);

ThemeData sebatTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(seedColor: kEmerald, brightness: b);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Nunito',
    visualDensity: VisualDensity.standard,
    textTheme: Typography.material2021(platform: TargetPlatform.android).black.apply(
          fontFamily: 'Nunito',
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: kGold.withValues(alpha: b == Brightness.dark ? 0.35 : 0.25),
    ),
    cardTheme: const CardThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16)))),
  );
}

/// Şu anki madde ve kilo vurgusu: koyu temada da okunur kalan kehribar zemin.
Color amberSurface(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFF4A3205) : const Color(0xFFFEF3C7);

/// Kilo, sınav ve "sıradaki" kartlarının ortak kabuğu: aynı köşe, boşluk ve gölge; sadece renk değişir.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.colors, required this.child, this.margin = EdgeInsets.zero});
  final List<Color> colors;
  final Widget child;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
          boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.18), blurRadius: 16, offset: const Offset(0, 4))],
        ),
        child: child,
      );
}

/// Liste boşken: marka yıldızı, açıklama ve varsa tek eylem.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.text, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(children: [
          const SebatLogo(size: 56),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          if (action != null) ...[
            const SizedBox(height: 12),
            FilledButton.tonal(onPressed: onAction, child: Text(action!)),
          ],
        ]),
      );
}

class SebatLogo extends StatelessWidget {
  const SebatLogo({super.key, this.size = 72});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset('assets/icon/full.png', width: size, height: size, excludeFromSemantics: true),
      );
}

/// Değer değişince eskisinden yenisine sayarak geçer; ilk çizimde animasyon yok.
class CountText extends StatelessWidget {
  const CountText(this.value, {super.key, required this.format, this.style});
  final double value;
  final String Function(double) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => Text(format(v == value ? value : v), style: style),
      );
}
