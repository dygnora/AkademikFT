import 'package:flutter/material.dart';

/// Material 3 light & dark theme configuration for AkademikFT.
///
/// Uses a deep academic sapphire-cobalt blue paired with warm amber accents
/// so it harmonizes naturally as a sibling app to AkademikQ.
class AppTheme {
  const AppTheme._();

  // Deep sapphire-cobalt primary + warm amber secondary accent
  static const Color primaryColor = Color(0xFF1E40AF);
  static const Color secondaryColor = Color(0xFFD97706);
  static const Color amberHighlight = Color(0xFFFDE68A);
  static const Color surfaceColor = Color(0xFFF8FAFC);
  static const Color darkSurfaceColor = Color(0xFF0B1120);
  static const Color darkCardColor = Color(0xFF151E32);
  static const Color errorColor = Color(0xFFB3261E);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: secondaryColor,
      surface: surfaceColor,
      error: errorColor,
      brightness: Brightness.light,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: surfaceColor,
      cardColor: Colors.white,
      borderColor: const Color(0xFFE2E8F0),
      appBarBackground: const Color(0xFF1E3A8A),
      appBarForeground: Colors.white,
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      secondary: const Color(0xFFF59E0B),
      surface: darkSurfaceColor,
      brightness: Brightness.dark,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: darkSurfaceColor,
      cardColor: darkCardColor,
      borderColor: Colors.white12,
      appBarBackground: const Color(0xFF172554),
      appBarForeground: Colors.white,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackground,
    required Color cardColor,
    required Color borderColor,
    required Color appBarBackground,
    required Color appBarForeground,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBackground,
        foregroundColor: appBarForeground,
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(88, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(88, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
