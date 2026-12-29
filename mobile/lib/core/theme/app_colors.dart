import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Uygulama paleti. Metin çiftleri en az 4.5:1, kontrol sınırları en az 3:1
/// kontrast verir; `test/theme_contrast_test.dart` bunu doğrular.
abstract final class AppColors {
  static const petrol = Color(0xFF0B5563);
  static const petrolTint = Color(0xFFDCEBED);
  static const saffron = Color(0xFFF2B441);
  static const ink = Color(0xFF14252B);
  static const muted = Color(0xFF4C5F66);
  static const outline = Color(0xFF6F8289);
  static const divider = Color(0xFFD5DEDF);
  static const background = Color(0xFFF3F6F5);
  static const surface = Color(0xFFFFFFFF);
  static const terracotta = Color(0xFFA63D1F);
  static const terracottaTint = Color(0xFFF9E4DC);
  static const plum = Color(0xFF7A3A6B);
  static const plumTint = Color(0xFFF2E2EE);
  static const star = Color(0xFF8A5800);
  static const success = Color(0xFF1B6B3A);
  static const error = Color(0xFFB3261E);
}

/// WCAG 2.1 kontrast oranı (1-21).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
