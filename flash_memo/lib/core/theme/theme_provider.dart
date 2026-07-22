import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_theme.dart';

/// 主题模式状态
enum AppThemeMode { light, dark, system }

/// 主题状态类
class ThemeState {
  final AppThemeMode themeMode;
  final String accentColor;

  const ThemeState({
    this.themeMode = AppThemeMode.system,
    this.accentColor = 'blue',
  });

  ThemeState copyWith({
    AppThemeMode? themeMode,
    String? accentColor,
  }) {
    return ThemeState(
      themeMode: themeMode ?? this.themeMode,
      accentColor: accentColor ?? this.accentColor,
    );
  }
}

/// 主题状态管理器
class ThemeNotifier extends StateNotifier<ThemeState> {
  ThemeNotifier() : super(const ThemeState());

  /// 切换主题模式
  void setThemeMode(AppThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  /// 切换强调色
  void setAccentColor(String color) {
    state = state.copyWith(accentColor: color);
  }

  /// 获取当前 Brightness
  Brightness getBrightness(BuildContext context) {
    switch (state.themeMode) {
      case AppThemeMode.light:
        return Brightness.light;
      case AppThemeMode.dark:
        return Brightness.dark;
      case AppThemeMode.system:
        return MediaQuery.platformBrightnessOf(context);
    }
  }

  /// 获取当前 ThemeData
  ThemeData getThemeData(BuildContext context) {
    final brightness = getBrightness(context);
    if (brightness == Brightness.dark) {
      return AppTheme.darkTheme(state.accentColor);
    }
    return AppTheme.lightTheme(state.accentColor);
  }

  /// 获取当前 CupertinoThemeData
  CupertinoThemeData getCupertinoTheme(BuildContext context) {
    final brightness = getBrightness(context);
    return AppTheme.cupertinoTheme(brightness, state.accentColor);
  }
}

/// 主题 Provider
final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeState>(
  (ref) => ThemeNotifier(),
);
