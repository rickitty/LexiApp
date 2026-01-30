import 'package:flutter/material.dart';

class AppTheme {
  static const pink = Color(0xFFC11C84);

  static ThemeData light() {
    final cs = ColorScheme.fromSeed(
      seedColor: pink,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: const Color(0xFFFFF0F6),

      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFFFF0F6),
        elevation: 0,
      ),

      // ✅ ВАЖНО: CardThemeData
      cardTheme: const CardThemeData(
        color: Colors.white,
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFFFFF0F6),
      ),
    );
  }

  static ThemeData dark() {
    final cs = ColorScheme.fromSeed(
      seedColor: pink,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: const Color(0xFF0E0E10),

      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0E0E10),
        elevation: 0,
      ),

      cardTheme: const CardThemeData(
        color: Color(0xFF151515),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF151515),
      ),
    );
  }
}
