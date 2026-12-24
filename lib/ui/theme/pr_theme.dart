import 'package:material_ui/material_ui.dart';

/// Puerto Rican marquesina-inspired color palette and theme.
class PRTheme {
  static const Color prBlue = Color(0xFF0050F0);
  static const Color prNavy = Color(0xFF0A1D37);
  static const Color prRed = Color(0xFFDA291C);
  static const Color goldAccent = Color(0xFFF4C542);
  static const Color woodDark = Color(0xFF2B1B14);
  static const Color woodWarm = Color(0xFF4A2E20);
  static const Color feltDeep = Color(0xFF0E4D36);
  static const Color feltLight = Color(0xFF166B4C);
  static const Color ivoryTile = Color(0xFFFAF5E8);
  static const Color ivoryBorder = Color(0xFFD8CCB4);
  static const Color pipInk = Color(0xFF161A20);

  static ThemeData buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: prBlue,
      brightness: Brightness.dark,
      primary: goldAccent,
      secondary: prBlue,
      error: prRed,
      surface: prNavy,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF091426),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0C1C33),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF112440),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: goldAccent,
          foregroundColor: prNavy,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
    );
  }
}
