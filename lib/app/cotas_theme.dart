import 'package:flutter/material.dart';

abstract final class CotasColors {
  /// Fondo principal negro cinematic.
  static const background = Color(0xFF000000);
  static const surface = Color(0xFF0A0A0A);
  static const surfaceHigh = Color(0xFF161616);
  static const onSurface = Color(0xFFF4F7FB);
  static const onSurfaceVariant = Color(0xFFA8BBD2);
  static const outline = Color(0xFF5A6B7D);

  /// Azul del logotipo / icono COTAS.
  static const brandBlue = Color(0xFF087BFF);
  static const brandBlueBright = Color(0xFF3DA2FF);
  static const primary = Color(0xFF9EC5FF);
  static const primaryContainer = brandBlue;
  static const secondary = Color(0xFFFF6A00);
  static const error = Color(0xFFFF8A80);
  static const tertiary = Color(0xFF4CD6FF);
  static const navBar = brandBlue;
  static const navInactive = Color(0xCCFFFFFF);

  // Tema claro
  static const lightBackground = Color(0xFFF3F6FA);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceHigh = Color(0xFFE8EEF5);
  static const lightOnSurface = Color(0xFF0B1B2B);
  static const lightOnSurfaceVariant = Color(0xFF4A5F75);
}

abstract final class CotasTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: Color(0xFF4DA3FF),
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF16324F),
      onPrimaryContainer: Colors.white,
      secondary: CotasColors.secondary,
      onSecondary: Colors.white,
      surface: Colors.black,
      onSurface: Colors.white,
      onSurfaceVariant: Color(0xFFE6EDF5),
      error: CotasColors.error,
      onError: Colors.black,
      outline: Color(0xFF8AA0B8),
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: Colors.black,
      surfaceContainerLow: Color(0xFF0A0A0A),
      surfaceContainer: Color(0xFF101010),
      surfaceContainerHigh: Color(0xFF161616),
      surfaceContainerHighest: Color(0xFF1C1C1C),
    );
    final base = ThemeData(
      useMaterial3: true,
      applyElevationOverlayColor: false,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.black,
      canvasColor: Colors.black,
      cardColor: const Color(0xFF101010),
      dialogTheme: const DialogThemeData(
        backgroundColor: Color(0xFF101010),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Color(0xFF1A1A1A),
        contentTextStyle: TextStyle(color: Colors.white),
      ),
      listTileTheme: const ListTileThemeData(
        textColor: Colors.white,
        iconColor: Colors.white,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.all(Colors.white),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFF16324F);
            }
            return Colors.black;
          }),
        ),
      ),
      radioTheme: const RadioThemeData(
        fillColor: WidgetStatePropertyAll(Color(0xFF4DA3FF)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: CotasColors.surfaceHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide.none,
        ),
        labelStyle: TextStyle(color: CotasColors.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CotasColors.secondary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: CotasColors.brandBlue,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD6E8FF),
      onPrimaryContainer: Color(0xFF002B75),
      secondary: CotasColors.secondary,
      onSecondary: Colors.white,
      surface: CotasColors.lightBackground,
      onSurface: CotasColors.lightOnSurface,
      error: Color(0xFFB3261E),
      outline: Color(0xFF8A9BB0),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: CotasColors.lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: CotasColors.lightBackground,
        foregroundColor: CotasColors.lightOnSurface,
        elevation: 0,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: CotasColors.lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide.none,
        ),
        labelStyle: TextStyle(color: CotasColors.lightOnSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CotasColors.secondary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
