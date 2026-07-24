import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../core/utils/logger.dart';
import '../../data/repositories/settings_repository.dart';

/// 本地通知服务
/// 封装 flutter_local_notifications，提供每日学习提醒的调度与取消
/// 支持 Android / iOS / macOS，Windows 平台直接跳过
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final SettingsRepository _settingsRepository = SettingsRepository();

  static const String _channelId = 'daily_study_reminder';
  static const String _channelName = '每日学习提醒';
  static const String _channelDesc = '定时提醒用户复习单词';
  static const int _notificationId = 0;

  /// 初始化通知插件
  Future<void> initialize() async {
    if (Platform.isWindows) {
      AppLogger.i('Windows 平台跳过本地通知初始化');
      return;
    }

    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        AppLogger.i('用户点击通知: payload=${response.payload}');
      },
    );

    AppLogger.i('本地通知插件初始化完成');
  }

  /// 请求通知权限（iOS / Android 13+）
  Future<bool> requestPermission() async {
    if (Platform.isWindows) return false;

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
    if (Platform.isWindows) return;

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

  /// 调度每日学习提醒（固定时间点，重复每天）
  Future<void> scheduleDailyNotification(String time) async {
    if (Platform.isWindows) return;

    await cancelAll();

    final parts = time.split(':');
    if (parts.length != 2) return;

    final hour = int.tryParse(parts[0]) ?? 20;
    final minute = int.tryParse(parts[1]) ?? 0;

    final scheduledDate = _nextInstanceOfTime(hour, minute);

    await _plugin.zonedSchedule(
      _notificationId,
      'FlashMemo',
      '今天还有单词要复习，快来学习吧！',
      scheduledDate,
      const NotificationDetails(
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
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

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
