import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/settings_repository.dart';
import '../../core/utils/logger.dart';
import 'app_theme.dart';

/// 主题模式状态
enum AppThemeMode { light, dark, system, minimal }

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
  final SettingsRepository _settingsRepository = SettingsRepository();

  ThemeNotifier() : super(const ThemeState()) {
    _loadSavedTheme();
  }

  /// 从数据库加载保存的主题设置
  Future<void> _loadSavedTheme() async {
    try {
      final modeStr = await _settingsRepository.getSetting('app_theme_mode');
      final accentStr = await _settingsRepository.getSetting('app_accent_color');

      AppThemeMode? loadedMode;
      if (modeStr != null) {
        switch (modeStr) {
          case 'light':
            loadedMode = AppThemeMode.light;
            break;
          case 'dark':
            loadedMode = AppThemeMode.dark;
            break;
          case 'system':
            loadedMode = AppThemeMode.system;
            break;
          case 'minimal':
            loadedMode = AppThemeMode.minimal;
            break;
        }
      }

      final loadedAccent = accentStr;

      if (loadedMode != null || loadedAccent != null) {
        state = ThemeState(
          themeMode: loadedMode ?? state.themeMode,
          accentColor: loadedAccent ?? state.accentColor,
        );
      }
    } catch (e, stackTrace) {
      AppLogger.e('加载主题设置失败', error: e, stackTrace: stackTrace);
    }
  }

  /// 切换主题模式
  Future<void> setThemeMode(AppThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final modeStr = switch (mode) {
      AppThemeMode.light => 'light',
      AppThemeMode.dark => 'dark',
      AppThemeMode.system => 'system',
      AppThemeMode.minimal => 'minimal',
    };
    await _settingsRepository.setSetting('app_theme_mode', modeStr);
  }

  /// 切换强调色
  Future<void> setAccentColor(String color) async {
    state = state.copyWith(accentColor: color);
    await _settingsRepository.setSetting('app_accent_color', color);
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
      case AppThemeMode.minimal:
        return Brightness.light;
    }
  }

  /// 获取当前 ThemeData
  ThemeData getThemeData(BuildContext context) {
    final brightness = getBrightness(context);
    if (brightness == Brightness.dark) {
      return AppTheme.darkTheme(state.accentColor);
    }
    return AppTheme.lightTheme(
      state.accentColor,
      minimal: state.themeMode == AppThemeMode.minimal,
    );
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
