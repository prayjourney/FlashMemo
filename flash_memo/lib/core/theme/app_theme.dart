import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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

  // 明亮模式基础色
  static const Color lightBackground = Color(0xFFF2F2F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF000000);
  static const Color lightTextSecondary = Color(0xFF8E8E93);

  // 暗黑模式基础色（深灰背景，非纯黑）
  static const Color darkBackground = Color(0xFF1C1C1E);
  static const Color darkSurface = Color(0xFF2C2C2E);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFF8E8E93);

  /// 获取明亮模式主题
  static ThemeData lightTheme(String accentColorKey) {
    final accentColor = accentColors[accentColorKey] ?? accentColors['blue']!;

    return ThemeData(
      useMaterial3: true,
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
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: lightSurface.withOpacity(0.8),
        selectedItemColor: accentColor,
        unselectedItemColor: lightTextSecondary,
        type: BottomNavigationBarType.fixed,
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
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: darkSurface.withOpacity(0.8),
        selectedItemColor: accentColor,
        unselectedItemColor: darkTextSecondary,
        type: BottomNavigationBarType.fixed,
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
  /// 大标题使用负字间距，正文保持默认
  static TextTheme _buildTextTheme(Brightness brightness) {
    final color = brightness == Brightness.light
        ? lightTextPrimary
        : darkTextPrimary;

    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.bold,
        color: color,
        letterSpacing: -0.02,
        height: 1.05,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: color,
        letterSpacing: -0.02,
        height: 1.1,
      ),
      headlineLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: -0.01,
        height: 1.2,
      ),
      bodyLarge: TextStyle(
        fontSize: 17,
        color: color,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        color: color,
        height: 1.5,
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
        ),
      ),
    );
  }
}
