import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.petrol,
    onPrimary: Colors.white,
    primaryContainer: AppColors.petrolTint,
    onPrimaryContainer: AppColors.petrol,
    secondary: AppColors.saffron,
    onSecondary: AppColors.ink,
    secondaryContainer: AppColors.petrolTint,
    onSecondaryContainer: AppColors.petrol,
    error: AppColors.error,
    onError: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.outline,
    outlineVariant: AppColors.divider,
  );

  const text = TextTheme(
    headlineMedium: TextStyle(fontSize: 28, height: 1.2, fontWeight: FontWeight.w700),
    headlineSmall: TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w700),
    titleLarge: TextStyle(fontSize: 20, height: 1.3, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w600),
    bodyLarge: TextStyle(fontSize: 16, height: 1.5),
    bodyMedium: TextStyle(fontSize: 15, height: 1.45),
    bodySmall: TextStyle(fontSize: 13, height: 1.4),
    labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  );

  const radius = BorderRadius.all(Radius.circular(12));
  const buttonShape = RoundedRectangleBorder(borderRadius: radius);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: text.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    // Dokunma hedefleri en az 48x48.
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      centerTitle: false,
      titleSpacing: 20,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, 52), shape: buttonShape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: buttonShape,
        side: const BorderSide(color: AppColors.outline),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48), shape: buttonShape),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: radius),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.outline),
      ),
      errorMaxLines: 3,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.saffron,
      foregroundColor: AppColors.ink,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.petrolTint,
      // Harf aralığı sıfır: "Harita & Ulaşım" 360 px ekranda tek satıra sığar.
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          letterSpacing: 0,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? AppColors.ink : AppColors.muted,
        );
      }),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider, space: 1),
  );
}
