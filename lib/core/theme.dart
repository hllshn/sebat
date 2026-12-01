import 'package:flutter/material.dart';

const kEmerald = Color(0xFF065F46);
const kAmber = Color(0xFFF59E0B);

ThemeData sebatTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(seedColor: kEmerald, brightness: b);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    textTheme: Typography.material2021(platform: TargetPlatform.android).black.apply(
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        ),
  );
}

/// Şu anki madde ve kilo vurgusu: koyu temada da okunur kalan kehribar zemin.
Color amberSurface(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFF4A3205) : const Color(0xFFFEF3C7);
