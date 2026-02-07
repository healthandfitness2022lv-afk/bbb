import 'package:flutter/material.dart';

class AppTheme {
  // ================================
  // 🌞 LIGHT THEME
  // ================================
  static ThemeData light = ThemeData(
    brightness: Brightness.light,
    useMaterial3: true,

    primaryColor: const Color(0xFF003366),
    scaffoldBackgroundColor: const Color(0xFFF5F6FA),

    colorScheme: const ColorScheme.light(
      primary: Color(0xFF003366),
      secondary: Color(0xFF0077B6),
      surface: Colors.white,
      onSurface: Colors.black,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
    ),

    fontFamily: "Roboto",

    // 🔥 FIX: Texto global visible
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Colors.black87, fontSize: 16),
      bodyMedium: TextStyle(color: Colors.black87, fontSize: 14),
      bodySmall: TextStyle(color: Colors.black87, fontSize: 12),
      titleLarge: TextStyle(color: Colors.black87),
      titleMedium: TextStyle(color: Colors.black87),
      titleSmall: TextStyle(color: Colors.black87),
    ),

    appBarTheme: const AppBarTheme(
      elevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.black,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Colors.black,
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Color(0xFF003366),
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      hintStyle: TextStyle(color: Colors.grey.shade600),
      labelStyle: const TextStyle(color: Colors.black87),
    ),

    cardTheme: CardThemeData(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: Colors.white,
      shadowColor: Colors.black.withOpacity(0.05),
    ),

    listTileTheme: const ListTileThemeData(
      iconColor: Color(0xFF003366),
      titleTextStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black,
      ),
      subtitleTextStyle: TextStyle(
        fontSize: 14,
        color: Colors.black54,
      ),
    ),
  );

  // ================================
  // 🌙 DARK THEME
  // ================================
  static ThemeData dark = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,

    primaryColor: const Color(0xFF00A8E8),
    scaffoldBackgroundColor: const Color(0xFF0F1115),

    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF00A8E8),
      secondary: Color(0xFF0077B6),
      surface: Color(0xFF1A1D22),
      onSurface: Colors.white,
      onPrimary: Colors.black,
      onSecondary: Colors.black,
    ),

    fontFamily: "Roboto",

    // 🔥 FIX: Texto blanco consistente
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Colors.white, fontSize: 16),
      bodyMedium: TextStyle(color: Colors.white70, fontSize: 14),
      bodySmall: TextStyle(color: Colors.white70, fontSize: 12),
      titleLarge: TextStyle(color: Colors.white),
      titleMedium: TextStyle(color: Colors.white),
      titleSmall: TextStyle(color: Colors.white),
    ),

    appBarTheme: const AppBarTheme(
      elevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Color(0xFF00A8E8),
        foregroundColor: Colors.black,
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),

    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Color(0xFF1A1D22),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide.none,
      ),
      hintStyle: TextStyle(color: Colors.white54),
      labelStyle: TextStyle(color: Colors.white),
    ),

    cardTheme: CardThemeData(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: const Color(0xFF1A1D22),
      shadowColor: Colors.black.withOpacity(0.3),
    ),

    listTileTheme: const ListTileThemeData(
      iconColor: Color(0xFF00A8E8),
      titleTextStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      subtitleTextStyle: TextStyle(
        fontSize: 14,
        color: Colors.white70,
      ),
    ),
  );
}
