import 'package:flutter/material.dart';

class AppTheme {
  static const Color blue = Color(0xFF2864E9);
  static const Color cyan = Color(0xFF08B7D4);
  static const Color forest = Color(0xFF174F43);
  static const Color leaf = Color(0xFF347B63);
  static const Color sand = Color(0xFFF4F2E9);
  static const Color page = Color(0xFFF5F8FC);

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: page,
    colorScheme: ColorScheme.fromSeed(
      seedColor: blue,
      primary: blue,
      secondary: cyan,
      surface: Colors.white,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0xFF183B68).withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: Color(0xFFDCE5F0)),
      ),
    ),
  );

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFF0F172A),
    colorScheme: ColorScheme.fromSeed(
      seedColor: blue,
      brightness: Brightness.dark,
      primary: const Color(0xFF72A2FF),
      secondary: const Color(0xFF35D2E8),
      surface: const Color(0xFF172338),
    ),
    cardTheme: CardThemeData(
      color: const Color(0xFF172338),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: Color(0xFF293B56)),
      ),
    ),
  );
}
