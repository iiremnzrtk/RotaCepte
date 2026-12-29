import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rotacepte/core/theme/app_colors.dart';

void main() {
  test('kontrast hesabı siyah-beyazda 21 verir', () {
    expect(contrastRatio(Colors.black, Colors.white), closeTo(21, 0.01));
  });

  const textPairs = <String, (Color, Color)>{
    'ink/background': (AppColors.ink, AppColors.background),
    'ink/saffron': (AppColors.ink, AppColors.saffron),
    'ink/petrolTint': (AppColors.ink, AppColors.petrolTint),
    'muted/background': (AppColors.muted, AppColors.background),
    'muted/surface': (AppColors.muted, AppColors.surface),
    'white/petrol': (Colors.white, AppColors.petrol),
    'petrol/background': (AppColors.petrol, AppColors.background),
    'petrol/petrolTint': (AppColors.petrol, AppColors.petrolTint),
    'terracotta/background': (AppColors.terracotta, AppColors.background),
    'terracotta/tint': (AppColors.terracotta, AppColors.terracottaTint),
    'plum/tint': (AppColors.plum, AppColors.plumTint),
    'success/background': (AppColors.success, AppColors.background),
    'error/background': (AppColors.error, AppColors.background),
    'white/error': (Colors.white, AppColors.error),
    'star/background': (AppColors.star, AppColors.background),
  };
  textPairs.forEach((name, pair) {
    test('$name en az 4.5:1', () {
      expect(contrastRatio(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
    });
  });

  test('kontrol sınırı en az 3:1', () {
    expect(contrastRatio(AppColors.outline, AppColors.background), greaterThanOrEqualTo(3));
  });
}
