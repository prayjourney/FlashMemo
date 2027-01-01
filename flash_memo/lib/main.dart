import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';
import 'core/providers/home_tab_provider.dart';
import 'core/utils/error_handler.dart';
import 'core/utils/logger.dart';
import 'data/database/database_helper.dart';
import 'domain/services/notification_service.dart';
import 'domain/services/tts_service.dart';

/// 应用入口函数
/// 初始化必要的系统配置和数据库
void main() {
  AppErrorHandler.runGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // 安装全局异常捕获（框架异常 / 平台异常 / 异步未处理异常）
    AppErrorHandler.install();

    // 初始化日志
    AppLogger.i('FlashMemo 应用启动');

    // 设置首选屏幕方向
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // 设置系统UI样式（状态栏透明，图标亮度由运行时主题决定）
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                    Brightness.dark
                ? Brightness.light
                : Brightness.dark,
      ),
    );

    // 桌面端初始化 sqflite FFI
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      AppLogger.i('sqflite FFI 已初始化（桌面端）');
    }

    // 复制词典数据库到应用目录（首次启动）
    try {
      await DatabaseHelper.instance.copyDictionaryDatabase();
    } catch (e, stackTrace) {
      AppLogger.e('词典数据库初始化失败', error: e, stackTrace: stackTrace);
    }

    // 桌面端设置窗口最小尺寸
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      // 使用 window_manager 包设置最小窗口尺寸
      // 如需启用，取消下面注释并添加 window_manager 依赖
      // await windowManager.ensureInitialized();
      // await windowManager.setMinimumSize(
      //   const Size(AppConstants.minWindowWidth, AppConstants.minWindowHeight),
      // );
    }

    // 初始化 TTS 服务
    await TtsService.instance.initialize();

    // 初始化本地通知
    final notificationService = NotificationService();
    await notificationService.initialize();

    // 冷启动：应用由点击每日提醒通知拉起时，直接进入学习页
    final launchPayload = await notificationService.getLaunchPayload();

    // 全局 ProviderContainer：供通知点击等应用外事件触发状态切换
    final container = ProviderContainer();
    if (launchPayload == NotificationService.studyPayload) {
      container.read(homeTabProvider.notifier).state = homeTabStudy;
    }

    // 热启动：点击通知 → 关闭上层页面并切回学习 Tab
    notificationService.onNotificationTap = (payload) {
      if (payload != null && payload != NotificationService.studyPayload) {
        return;
      }
      AppLogger.i('通知点击：跳转学习页');
      rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
      container.read(homeTabProvider.notifier).state = homeTabStudy;
    };

    runApp(
      UncontrolledProviderScope(
        container: container,
        child: const FlashMemoApp(),
      ),
    );

    // 根据设置刷新通知调度（Windows 端依赖启动时重新调度）
    // 放在 runApp 之后，避免精确闹钟权限异常阻塞 UI 渲染
    try {
      await NotificationService().refreshNotification();
    } catch (e, stackTrace) {
      AppLogger.e('刷新通知调度失败', error: e, stackTrace: stackTrace);
    }
  });
}
