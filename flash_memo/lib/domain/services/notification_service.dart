import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../core/utils/logger.dart';
import '../../data/repositories/settings_repository.dart';
import '../../../l10n/app_text.dart';

/// 本地通知服务
/// 封装 flutter_local_notifications，提供每日学习提醒的调度与取消
/// 支持 Android / iOS / macOS / Windows
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final SettingsRepository _settingsRepository = SettingsRepository();

  static const String _channelId = 'daily_study_reminder';
  static String get _channelName => tr('每日学习提醒');
  static String get _channelDesc => tr('定时提醒用户复习单词');
  static const int _notificationId = 0;

  /// 学习页跳转 payload：点击每日提醒通知后打开学习页
  static const String studyPayload = 'study';

  /// 通知点击回调；由应用入口注入，用于跳转学习页
  void Function(String? payload)? onNotificationTap;

  /// 初始化通知插件
  Future<void> initialize() async {
    tz_data.initializeTimeZones();
    await _setLocalTimezone();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const windowsInit = WindowsInitializationSettings(
      appName: 'FlashMemo',
      appUserModelId: 'com.example.flash_memo',
      guid: 'f7a3b2c1-d4e5-4f6a-9b7c-8d9e0f1a2b3c',
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
      windows: windowsInit,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    AppLogger.i('本地通知插件初始化完成');
  }

  /// 设置设备本地时区
  /// timezone 包默认 tz.local 为 UTC，不设置会导致每日提醒按 UTC 时间触发
  /// （例如北京时间 20:00 的提醒会变成凌晨 04:00）
  Future<void> _setLocalTimezone() async {
    try {
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
      AppLogger.i('本地时区已设置: ${local.identifier}');
    } catch (e, stackTrace) {
      AppLogger.e('设置本地时区失败，通知将按 UTC 时间触发', error: e, stackTrace: stackTrace);
    }
  }

  /// 通知被点击（应用运行中或从后台恢复时触发）
  void _onNotificationResponse(NotificationResponse response) {
    AppLogger.i('用户点击通知: payload=${response.payload}');
    onNotificationTap?.call(response.payload);
  }

  /// 冷启动场景：应用由点击通知拉起时返回对应 payload，否则返回 null
  Future<String?> getLaunchPayload() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      final payload = details.notificationResponse?.payload;
      AppLogger.i('应用由通知点击启动: payload=$payload');
      return payload;
    } catch (e, stackTrace) {
      AppLogger.e('读取通知启动参数失败', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 请求通知权限（iOS / Android 13+）
  /// Windows 不需要运行时权限请求
  Future<bool> requestPermission() async {
    if (Platform.isWindows) return true;

    if (Platform.isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidPlugin?.requestNotificationsPermission();
      return granted ?? false;
    }

    if (Platform.isIOS || Platform.isMacOS) {
      final darwinPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await darwinPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return false;
  }

  /// 根据数据库设置刷新通知调度
  Future<void> refreshNotification() async {
    final enabled =
        await _settingsRepository.getSettingWithDefault('notification_enabled');
    final timeStr =
        await _settingsRepository.getSettingWithDefault('notification_time');

    if (enabled == '1') {
      await scheduleDailyNotification(timeStr);
    } else {
      await cancelAll();
    }
  }

  /// 调度每日学习提醒
  /// 手机端使用 matchDateTimeComponents 实现每日重复
  /// Windows 端只调度下一次通知（应用启动时重新调度）
  Future<void> scheduleDailyNotification(String time) async {
    await cancelAll();

    final parts = time.split(':');
    if (parts.length != 2) return;

    final hour = int.tryParse(parts[0]) ?? 20;
    final minute = int.tryParse(parts[1]) ?? 0;

    final scheduledDate = _nextInstanceOfTime(hour, minute);

    if (Platform.isWindows) {
      await _plugin.zonedSchedule(
        _notificationId,
        'FlashMemo',
        tr('今天还有单词要复习，快来学习吧！'),
        scheduledDate,
        NotificationDetails(
          windows: WindowsNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: studyPayload,
      );
    } else {
      await _plugin.zonedSchedule(
        _notificationId,
        'FlashMemo',
        tr('今天还有单词要复习，快来学习吧！'),
        scheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: studyPayload,
      );
    }

    AppLogger.i('每日提醒已调度: $time');
  }

  /// 取消所有通知
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
    AppLogger.i('所有通知已取消');
  }

  /// 计算下一个触发时间点（如果今天已过则排到明天）
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
