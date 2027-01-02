import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'l10n/app_text.dart';
import 'l10n/generated/app_localizations.dart';
import 'presentation/screens/home_screen.dart';

/// 根导航器 Key，供通知点击等全局跳转使用
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// 应用显示名：按系统环境语言切换
/// 简中「闪卡单词」/ 繁中「閃卡單字」/ 其他语言「Flash Memo」
/// 主要用于 Windows 桌面窗口标题；Android/iOS 由系统本地化资源接管
String get systemAppName {
  // Platform.localeName 形如 zh_CN / zh-Hant-TW / en_US
  final l = Platform.localeName.replaceAll('_', '-').toLowerCase();
  if (l.startsWith('zh')) {
    final isTraditional = l.contains('hant') ||
        l.startsWith('zh-tw') ||
        l.startsWith('zh-hk') ||
        l.startsWith('zh-mo');
    return isTraditional ? '閃卡單字' : '闪卡单词';
  }
  return 'Flash Memo';
}

/// 应用根组件
/// 配置主题、国际化和路由
class FlashMemoApp extends ConsumerWidget {
  const FlashMemoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final themeNotifier = ref.read(themeProvider.notifier);

    // 根据当前主题模式获取 ThemeData
    final themeData = themeNotifier.getThemeData(context);
    final cupertinoTheme = themeNotifier.getCupertinoTheme(context);

    return MaterialApp(
      title: systemAppName,
      debugShowCheckedModeBanner: false,
      navigatorKey: rootNavigatorKey,
      theme: themeData,
      darkTheme: AppTheme.darkTheme(themeState.accentColor),
      themeMode: _mapToThemeMode(themeState.themeMode),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: (locale, supportedLocales) => _resolveLocale(locale),
      localeListResolutionCallback: (locales, supportedLocales) {
        if (locales == null || locales.isEmpty) return const Locale('zh');
        return _resolveLocale(locales.first);
      },
      // Windows 桌面端小窗口：降低 devicePixelRatio 使内容整体缩小约 10%
      // 物理窗口 390px 对应逻辑宽度约 433px，按钮/文字等组件自然变小
      builder: (context, child) {
        // 跟随系统语言：简中 / 繁中 / 其他语言（英文）
        AppText.setLocale(
          Localizations.maybeLocaleOf(context) ??
              WidgetsBinding.instance.platformDispatcher.locale,
        );
        final mq = MediaQuery.of(context);
        if (Platform.isWindows) {
          const scale = 0.9;
          return MediaQuery(
            data: mq.copyWith(
              devicePixelRatio: mq.devicePixelRatio * scale,
            ),
            child: child!,
          );
        }
        return child!;
      },
      home: CupertinoTheme(
        data: cupertinoTheme,
        child: const HomeScreen(),
      ),
    );
  }

  /// 按系统语言解析界面语言：繁中（TW/HK/MO/Hant）→ 繁体，中文 → 简体，其他 → 英文
  Locale _resolveLocale(Locale? locale) {
    if (locale == null) return const Locale('zh');
    if (locale.languageCode == 'zh') {
      final isTraditional = locale.scriptCode == 'Hant' ||
          const ['TW', 'HK', 'MO'].contains(locale.countryCode);
      return isTraditional
          ? const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
          : const Locale('zh');
    }
    return const Locale('en');
  }

  /// 将自定义主题模式映射为 Flutter ThemeMode
  ThemeMode _mapToThemeMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.minimal:
        return ThemeMode.light;
    }
  }
}
