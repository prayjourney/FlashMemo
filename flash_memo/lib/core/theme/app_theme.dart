import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 应用主题配置
/// 提供明亮/暗黑模式主题，支持自定义强调色
/// 所有页面通过引用此文件保持视觉一致性
class AppTheme {
  AppTheme._();

  // 预设强调色
  static const Map<String, Color> accentColors = {
    'blue': Color(0xFF007AFF),
    'green': Color(0xFF34C759),
    'orange': Color(0xFFFF9500),
    'pink': Color(0xFFFF2D55),
    'purple': Color(0xFFAF52DE),
  };

  /// 获取跨平台中文字体族
  /// iOS / macOS 使用系统默认字体（PingFang SC / .SF）
  /// Android / Windows 使用思源黑体（Noto Sans SC）
  static String? getFontFamily() {
    if (Platform.isIOS || Platform.isMacOS) {
      return null;
    }
    return GoogleFonts.notoSansSc().fontFamily;
  }

  // 明亮模式基础色
  static const Color lightBackground = Color(0xFFF5F5F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF1D1D1F);
  static const Color lightTextSecondary = Color(0xFF86868B);
  static const Color lightTextTertiary = Color(0xFFABABAB);

  // 暗黑模式基础色（深灰背景，非纯黑）
  static const Color darkBackground = Color(0xFF121214);
  static const Color darkSurface = Color(0xFF1E1E20);
  static const Color darkTextPrimary = Color(0xFFF5F5F7);
  static const Color darkTextSecondary = Color(0xFF8E8E93);
  static const Color darkTextTertiary = Color(0xFF636366);

  /// 统一间距基准
  /// 列表项间距 = 8px，通过 symmetric(vertical: 4) 实现
  /// 其他间距使用 8 的倍数：8(1×), 12(1.5×), 16(2×), 24(3×), 32(4×)
  static const double spacingUnit = 8.0;
  static const double spacingHalf = 4.0;

  /// 获取明亮模式主题
  static ThemeData lightTheme(String accentColorKey) {
    final accentColor = accentColors[accentColorKey] ?? accentColors['blue']!;

    return ThemeData(
      useMaterial3: true,
      fontFamily: getFontFamily(),
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: accentColor,
        secondary: accentColor,
        surface: lightSurface,
        onPrimary: Colors.white,
        onSurface: lightTextPrimary,
      ),
      scaffoldBackgroundColor: lightBackground,
      cardColor: lightSurface,
      appBarTheme: AppBarTheme(
        backgroundColor: lightSurface.withOpacity(0.8),
        foregroundColor: lightTextPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: lightTextPrimary,
          letterSpacing: -0.01,
          fontFamily: getFontFamily(),
        ),
        toolbarHeight: 48,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: lightSurface.withOpacity(0.8),
        selectedItemColor: accentColor,
        unselectedItemColor: lightTextSecondary,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: TextStyle(fontSize: 11, fontFamily: getFontFamily()),
        unselectedLabelStyle: TextStyle(fontSize: 11, fontFamily: getFontFamily()),
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          side: BorderSide(color: accentColor.withOpacity(0.3), width: 1),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(0, 36),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: lightSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightBackground,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: accentColor, width: 1.5),
        ),
        hintStyle: TextStyle(
          fontSize: 15,
          color: lightTextSecondary.withOpacity(0.6),
          fontFamily: getFontFamily(),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minLeadingWidth: 24,
        dense: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: lightTextSecondary.withOpacity(0.15),
        thickness: 0.5,
        space: 1,
      ),
      textTheme: _buildTextTheme(Brightness.light),
      cupertinoOverrideTheme: CupertinoThemeData(
        primaryColor: accentColor,
        brightness: Brightness.light,
        scaffoldBackgroundColor: lightBackground,
      ),
    );
  }

  /// 获取暗黑模式主题
  static ThemeData darkTheme(String accentColorKey) {
    final accentColor = accentColors[accentColorKey] ?? accentColors['blue']!;

    return ThemeData(
      useMaterial3: true,
      fontFamily: getFontFamily(),
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: accentColor,
        secondary: accentColor,
        surface: darkSurface,
        onPrimary: Colors.white,
        onSurface: darkTextPrimary,
      ),
      scaffoldBackgroundColor: darkBackground,
      cardColor: darkSurface,
      appBarTheme: AppBarTheme(
        backgroundColor: darkSurface.withOpacity(0.8),
        foregroundColor: darkTextPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: darkTextPrimary,
          letterSpacing: -0.01,
          fontFamily: getFontFamily(),
        ),
        toolbarHeight: 48,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: darkSurface.withOpacity(0.8),
        selectedItemColor: accentColor,
        unselectedItemColor: darkTextSecondary,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: TextStyle(fontSize: 11, fontFamily: getFontFamily()),
        unselectedLabelStyle: TextStyle(fontSize: 11, fontFamily: getFontFamily()),
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          side: BorderSide(color: accentColor.withOpacity(0.3), width: 1),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(0, 36),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: darkSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: accentColor, width: 1.5),
        ),
        hintStyle: TextStyle(
          fontSize: 15,
          color: darkTextSecondary.withOpacity(0.6),
          fontFamily: getFontFamily(),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minLeadingWidth: 24,
        dense: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: darkTextSecondary.withOpacity(0.15),
        thickness: 0.5,
        space: 1,
      ),
      textTheme: _buildTextTheme(Brightness.dark),
      cupertinoOverrideTheme: CupertinoThemeData(
        primaryColor: accentColor,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: darkBackground,
      ),
    );
  }

  /// 构建文字主题
  /// 遵循 Apple iOS 字体层级规范：
  /// - 大标题使用负字间距、较紧行高
  /// - 正文使用默认字间距、舒适行高
  /// - 辅助文字使用次要色
  static TextTheme _buildTextTheme(Brightness brightness) {
    final color = brightness == Brightness.light
        ? lightTextPrimary
        : darkTextPrimary;
    final secondaryColor = brightness == Brightness.light
        ? lightTextSecondary
        : darkTextSecondary;

    return TextTheme(
      // 展示层级：大数字、页面主标题
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.02,
        height: 1.2,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.02,
        height: 1.2,
      ),
      // 标题层级：Section 标题、卡片标题
      headlineLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w500,
        color: color,
        letterSpacing: -0.01,
        height: 1.25,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: color,
        letterSpacing: -0.01,
        height: 1.25,
      ),
      headlineSmall: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: color,
        letterSpacing: -0.01,
        height: 1.3,
      ),
      // 小标题层级：导航栏、按钮、列表主项
      titleLarge: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w500,
        color: color,
        letterSpacing: -0.01,
        height: 1.3,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: color,
        letterSpacing: -0.01,
        height: 1.3,
      ),
      titleSmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: color,
        letterSpacing: 0,
        height: 1.3,
      ),
      // 正文层级
      bodyLarge: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w400,
        color: color,
        letterSpacing: 0,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: color,
        letterSpacing: 0,
        height: 1.5,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondaryColor,
        letterSpacing: 0,
        height: 1.4,
      ),
      // 标签层级：数据、标签、图表
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: color,
        letterSpacing: 0,
        height: 1.4,
      ),
      labelMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: secondaryColor,
        letterSpacing: 0,
        height: 1.4,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondaryColor,
        letterSpacing: 0,
        height: 1.3,
      ),
    );
  }

  /// 获取 Cupertino 风格主题数据
  static CupertinoThemeData cupertinoTheme(
    Brightness brightness,
    String accentColorKey,
  ) {
    final accentColor = accentColors[accentColorKey] ?? accentColors['blue']!;
    final isLight = brightness == Brightness.light;

    return CupertinoThemeData(
      brightness: brightness,
      primaryColor: accentColor,
      scaffoldBackgroundColor:
          isLight ? lightBackground : darkBackground,
      barBackgroundColor:
          (isLight ? lightSurface : darkSurface).withOpacity(0.8),
      textTheme: CupertinoTextThemeData(
        primaryColor: accentColor,
        textStyle: TextStyle(
          fontSize: 17,
          color: isLight ? lightTextPrimary : darkTextPrimary,
          fontFamily: getFontFamily(),
        ),
      ),
    );
  }
}
