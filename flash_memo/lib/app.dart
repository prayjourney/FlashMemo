import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'presentation/screens/home_screen.dart';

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
      title: 'FlashMemo',
      debugShowCheckedModeBanner: false,
      theme: themeData,
      darkTheme: AppTheme.darkTheme(themeState.accentColor),
      themeMode: _mapToThemeMode(themeState.themeMode),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('zh'),
        Locale('zh', 'Hant'),
        Locale('en'),
      ],
      locale: const Locale('zh'),
      home: CupertinoTheme(
        data: cupertinoTheme,
        child: const HomeScreen(),
      ),
    );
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
    }
  }
}
