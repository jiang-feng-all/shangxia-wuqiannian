import 'package:flutter/material.dart';

/// 富甲天下4 复刻 —— 主题（朱红+墨色国风）
class AppTheme {
  static const cinnabar = Color(0xFFB03A2E); // 朱红
  static const bamboo = Color(0xFF6E8F7D);   // 竹青
  static const ink = Color(0xFF2B2B2B);      // 墨色
  static const parchment = Color(0xFFF5EFE1); // 米白宣纸

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: cinnabar,
      primary: cinnabar,
      secondary: bamboo,
      surface: parchment,
    ),
    scaffoldBackgroundColor: parchment,
    appBarTheme: const AppBarTheme(
      backgroundColor: cinnabar,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: cinnabar,
        foregroundColor: Colors.white,
      ),
    ),
  );
}
