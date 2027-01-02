import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 圆角尺度（全局唯一来源）
/// xs: 角标 / 极小标签   sm: 小控件   md: 输入框 / 按钮 / 小卡片
/// lg: 标准卡片   xl: 底部弹窗顶部   pill: 胶囊
class AppRadius {
  AppRadius._();

  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

/// 简约模式标记（挂在 ThemeData.extensions 上，供卡片阴影/按钮等统一读取）
class AppFlatTheme extends ThemeExtension<AppFlatTheme> {
  final bool flat;

  const AppFlatTheme({this.flat = false});

  @override
  AppFlatTheme copyWith({bool? flat}) => AppFlatTheme(flat: flat ?? this.flat);

  @override
  AppFlatTheme lerp(ThemeExtension<AppFlatTheme>? other, double t) {
    if (other is! AppFlatTheme) return this;
    return t < 0.5 ? this : other;
  }
}

/// 间距尺度（4 的倍数）
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// 应用主题配置
/// 提供明亮/暗黑模式主题，支持自定义强调色
/// 所有页面通过引用此文件保持视觉一致性
class AppTheme {
  AppTheme._();

  // ---------------------------------------------------------------------------
  // 强调色与语义色
  // ---------------------------------------------------------------------------

  /// 预设强调色
  static const Map<String, Color> accentColors = {
    'blue': Color(0xFF007AFF),
    'green': Color(0xFF34C759),
    'orange': Color(0xFFFF9500),
    'pink': Color(0xFFFF2D55),
    'purple': Color(0xFFAF52DE),
  };

  /// 语义色（与强调色解耦，表达固定含义）
  static const Color blue = Color(0xFF007AFF);
  static const Color green = Color(0xFF34C759);
  static const Color orange = Color(0xFFFF9500);
  static const Color amber = Color(0xFFFF9F0A);
  static const Color red = Color(0xFFFF3B30);
  static const Color purple = Color(0xFFAF52DE);
  static const Color indigo = Color(0xFF5856D6);
  static const Color teal = Color(0xFF5AC8FA);
  static const Color pink = Color(0xFFFF2D55);
  static const Color brown = Color(0xFFA2845E);
  static const Color yellow = Color(0xFFFFCC00);
  static const Color gray = Color(0xFF8E8E93);

  /// 获取跨平台中文字体族
  /// iOS / macOS 使用系统默认字体（PingFang SC / .SF）
  /// Android / Windows 使用思源黑体（Noto Sans SC）
  static String? getFontFamily() {
    if (Platform.isIOS || Platform.isMacOS) {
      return null;
    }
    return GoogleFonts.notoSansSc().fontFamily;
  }

  // ---------------------------------------------------------------------------
  // 基础色（三级：背景 / 卡片 / 卡片内填充）
  // ---------------------------------------------------------------------------

  // 明亮模式基础色
  static const Color lightBackground = Color(0xFFF2F2F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightFill = Color(0xFFF2F2F7);
  static const Color lightTextPrimary = Color(0xFF1C1C1E);
  static const Color lightTextSecondary = Color(0xFF6E6E73);
  static const Color lightTextTertiary = Color(0xFFAEAEB2);
  static const Color lightHairline = Color(0x0F000000);

  // 暗黑模式基础色（深灰背景，非纯黑）
  static const Color darkBackground = Color(0xFF0F0F11);
  static const Color darkSurface = Color(0xFF1C1C1E);
  static const Color darkFill = Color(0xFF2C2C2E);
  static const Color darkTextPrimary = Color(0xFFF5F5F7);
  static const Color darkTextSecondary = Color(0xFF98989D);
  static const Color darkTextTertiary = Color(0xFF636366);
  static const Color darkHairline = Color(0x14FFFFFF);

  /// 统一间距基准
  /// 列表项间距 = 8px，通过 symmetric(vertical: 4) 实现
  /// 其他间距使用 8 的倍数：8(1×), 12(1.5×), 16(2×), 24(3×), 32(4×)
  static const double spacingUnit = 8.0;
  static const double spacingHalf = 4.0;

  // ---------------------------------------------------------------------------
  // 语义化取色（跟随当前亮暗模式）
  // ---------------------------------------------------------------------------

  static bool isLight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;

  static Color background(BuildContext context) =>
      isLight(context) ? lightBackground : darkBackground;

  static Color surface(BuildContext context) =>
      isLight(context) ? lightSurface : darkSurface;

  static Color fill(BuildContext context) =>
      isLight(context) ? lightFill : darkFill;

  static Color textPrimary(BuildContext context) =>
      isLight(context) ? lightTextPrimary : darkTextPrimary;

  static Color textSecondary(BuildContext context) =>
      isLight(context) ? lightTextSecondary : darkTextSecondary;

  static Color textTertiary(BuildContext context) =>
      isLight(context) ? lightTextTertiary : darkTextTertiary;

  static Color hairline(BuildContext context) =>
      isLight(context) ? lightHairline : darkHairline;

  /// 卡片投影：明亮模式极轻投影，暗黑模式不投影（靠表面色区分）
  /// 简约模式同样不投影，走扁平风格
  static List<BoxShadow> cardShadow(BuildContext context) {
    if (!isLight(context)) return const [];
    if (Theme.of(context).extension<AppFlatTheme>()?.flat ?? false) {
      return const [];
    }
    return const [
      BoxShadow(
        color: Color(0x0A000000),
        blurRadius: 16,
        offset: Offset(0, 4),
      ),
    ];
  }

  /// 强调色浅底（图标底、选中底）
  static Color tint(Color color, BuildContext context) =>
      color.withValues(alpha: isLight(context) ? 0.12 : 0.18);

  // ---------------------------------------------------------------------------
  // ThemeData
  // ---------------------------------------------------------------------------

  /// 获取明亮模式主题
  /// [minimal] 为 true 时启用简约风格（无卡片投影 + 主按钮改用浅底强调色）
  static ThemeData lightTheme(String accentColorKey, {bool minimal = false}) {
    final accentColor = accentColors[accentColorKey] ?? accentColors['blue']!;

    return ThemeData(
      useMaterial3: true,
      fontFamily: getFontFamily(),
      brightness: Brightness.light,
      extensions: minimal ? const [AppFlatTheme(flat: true)] : null,
      colorScheme: ColorScheme.light(
        primary: accentColor,
        secondary: accentColor,
        surface: lightSurface,
        onPrimary: Colors.white,
        onSurface: lightTextPrimary,
      ),
      scaffoldBackgroundColor: lightBackground,
      cardColor: lightSurface,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: _pageTransitions,
      appBarTheme: _appBarTheme(
        backgroundColor: lightBackground,
        foregroundColor: lightTextPrimary,
        titleColor: lightTextPrimary,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: lightSurface,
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
          ),
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
          ),
          side: BorderSide(color: lightHairline.withValues(alpha: 0.14), width: 1),
          foregroundColor: accentColor,
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(0, 36),
          foregroundColor: accentColor,
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
          ),
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: lightSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: accentColor, width: 1.5),
        ),
        hintStyle: TextStyle(
          fontSize: 15,
          color: lightTextSecondary.withValues(alpha: 0.6),
          fontFamily: getFontFamily(),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minLeadingWidth: 24,
        dense: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: lightHairline,
        thickness: 0.5,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1C1C1E),
        contentTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontFamily: getFontFamily(),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accentColor
              : lightTextTertiary.withValues(alpha: 0.4),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      textTheme: _buildTextTheme(Brightness.light),
      cupertinoOverrideTheme: CupertinoThemeData(
        primaryColor: accentColor,
        brightness: Brightness.light,
        scaffoldBackgroundColor: lightBackground,
        barBackgroundColor: lightSurface,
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
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: _pageTransitions,
      appBarTheme: _appBarTheme(
        backgroundColor: darkBackground,
        foregroundColor: darkTextPrimary,
        titleColor: darkTextPrimary,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
          ),
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
          ),
          side: BorderSide(color: darkHairline.withValues(alpha: 0.3), width: 1),
          foregroundColor: accentColor,
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(0, 36),
          foregroundColor: accentColor,
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
          ),
          textStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.01,
            fontFamily: getFontFamily(),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: darkSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: accentColor, width: 1.5),
        ),
        hintStyle: TextStyle(
          fontSize: 15,
          color: darkTextSecondary.withValues(alpha: 0.6),
          fontFamily: getFontFamily(),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minLeadingWidth: 24,
        dense: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: darkHairline,
        thickness: 0.5,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF2C2C2E),
        contentTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontFamily: getFontFamily(),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accentColor
              : darkTextTertiary.withValues(alpha: 0.5),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      textTheme: _buildTextTheme(Brightness.dark),
      cupertinoOverrideTheme: CupertinoThemeData(
        primaryColor: accentColor,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: darkBackground,
        barBackgroundColor: darkSurface,
      ),
    );
  }

  /// 统一的页面转场（iOS 风格滑动 + 侧滑返回，Windows 同样生效）
  static const PageTransitionsTheme _pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
    },
  );

  static AppBarTheme _appBarTheme({
    required Color backgroundColor,
    required Color foregroundColor,
    required Color titleColor,
  }) {
    return AppBarTheme(
      backgroundColor: backgroundColor,
      surfaceTintColor: Colors.transparent,
      foregroundColor: foregroundColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: titleColor,
        letterSpacing: -0.01,
        fontFamily: getFontFamily(),
      ),
      toolbarHeight: 52,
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
        fontSize: 34,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.025,
        height: 1.2,
      ),
      displayMedium: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.022,
        height: 1.2,
      ),
      // 标题层级：Section 标题、卡片标题
      headlineLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: -0.015,
        height: 1.25,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: -0.012,
        height: 1.25,
      ),
      headlineSmall: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: -0.01,
        height: 1.3,
      ),
      // 小标题层级：导航栏、按钮、列表主项
      titleLarge: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: -0.01,
        height: 1.3,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: -0.005,
        height: 1.3,
      ),
      titleSmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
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
        fontWeight: FontWeight.w600,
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
      scaffoldBackgroundColor: isLight ? lightBackground : darkBackground,
      barBackgroundColor: isLight ? lightSurface : darkSurface,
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
