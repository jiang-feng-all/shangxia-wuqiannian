import 'package:flutter/material.dart';

/// 全局主题：竹青 + 朱红，贴合"上下五千年"古风但保持明快。
class AppTheme {
  static const bamboo = Color(0xFF6E8F7D);   // 竹青：主色
  static const cinnabar = Color(0xFFB23A2B); // 朱红：强调色
  static const rice = Color(0xFFF7F3E8);     // 米白：背景
  static const ink = Color(0xFF2B2B2B);      // 墨色：正文

  /// 英雄品质背景色：普通/常见淡绿、稀有淡蓝、史诗淡紫、传说淡橙。
  /// 用于英雄卡底色与插画画框衬底，保持淡雅不压住插画。
  static Color tierBackground(String tier) {
    switch (tier) {
      case '传说':
        return const Color(0xFFFDEBD6); // 淡橙
      case '史诗':
        return const Color(0xFFF0E6F7); // 淡紫
      case '稀有':
        return const Color(0xFFE4F0F8); // 淡蓝
      default:
        return const Color(0xFFE7F2E4); // 淡绿（常见/普通）
    }
  }

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.light(
      primary: bamboo,
      onPrimary: Colors.white,
      secondary: cinnabar,
      onSecondary: Colors.white,
      surface: rice,
      onSurface: ink,
    ),
    scaffoldBackgroundColor: rice,
    // 全局卡片统一圆角 + 米白宣纸底，呼应水墨国风（自动适配 SDK 的 CardTheme 类型）
    cardTheme: ThemeData.light().cardTheme.copyWith(
          elevation: 1,
          color: const Color(0xFFFDFBF4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: cinnabar,
      foregroundColor: Colors.white,
      centerTitle: true,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: cinnabar,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textTheme: const TextTheme(
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
      bodyMedium: TextStyle(fontSize: 14, height: 1.6),
    ),
  );
}
