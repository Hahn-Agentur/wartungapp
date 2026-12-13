import 'package:material_ui/material_ui.dart';

/// Zentrale Themes im Stil "Modern Blue".
///
/// Kräftiges Blau als Akzent, neutrale Oberflächen, flache Karten mit feinem
/// Rahmen, weiche Radien (16 für Karten, 12 für Buttons/Inputs).
abstract final class AppTheme {
  static const seed = Color(0xFF305CDE);

  static const _lightScaffold = Color(0xFFF8FAFC);
  static const _lightSurface = Color(0xFFFFFFFF);
  static const _lightFill = Color(0xFFF1F5F9);

  static const _darkScaffold = Color(0xFF0F172A);
  static const _darkSurface = Color(0xFF1E293B);
  static const _darkFill = Color(0xFF1E293B);

  static ThemeData get hell => _erzeuge(Brightness.light);
  static ThemeData get dunkel => _erzeuge(Brightness.dark);

  static ThemeData _erzeuge(Brightness helligkeit) {
    final istDunkel = helligkeit == Brightness.dark;
    final seedScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: helligkeit,
    );

    // Primärton exakt setzen (fromSeed leitet ihn sonst nur aus dem Farbton ab
    // und trifft die Markenfarbe nicht genau).
    final colorScheme = seedScheme.copyWith(
      primary: istDunkel ? const Color(0xFF8FA8F5) : const Color(0xFF305CDE),
      onPrimary: istDunkel ? const Color(0xFF0B1B4D) : Colors.white,
      primaryContainer: istDunkel
          ? const Color(0xFF25409E)
          : const Color(0xFFDDE2FB),
      onPrimaryContainer: istDunkel
          ? const Color(0xFFDDE2FB)
          : const Color(0xFF1A2C7A),
    );

    final scaffold = istDunkel ? _darkScaffold : _lightScaffold;
    final flaeche = istDunkel ? _darkSurface : _lightSurface;
    final fuellung = istDunkel ? _darkFill : _lightFill;
    final rahmen = colorScheme.outlineVariant.withValues(alpha: 0.6);

    final basis = ThemeData(useMaterial3: true, colorScheme: colorScheme);

    final text = basis.textTheme.copyWith(
      headlineLarge: basis.textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      headlineMedium: basis.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      headlineSmall: basis.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: basis.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: basis.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: basis.textTheme.bodyLarge?.copyWith(
        color: colorScheme.onSurface,
      ),
      bodyMedium: basis.textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      bodySmall: basis.textTheme.bodySmall?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
    );

    return basis.copyWith(
      scaffoldBackgroundColor: scaffold,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: flaeche,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: colorScheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: flaeche,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: rahmen),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: flaeche,
        indicatorColor: colorScheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: colorScheme.onPrimaryContainer),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        selectedLabelTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fuellung,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: rahmen),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: rahmen),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: flaeche,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: DividerThemeData(color: rahmen, thickness: 1, space: 1),
      chipTheme: basis.chipTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: rahmen),
        ),
      ),
    );
  }
}
