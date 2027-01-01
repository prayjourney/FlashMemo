import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'logger.dart';

/// 全局异常捕获与错误日志落盘
///
/// 负责三类未捕获异常：
/// 1. Flutter 框架层异常（`FlutterError.onError`）
/// 2. 平台/引擎回调异常（`PlatformDispatcher.onError`）
/// 3. 异步代码的未处理异常（`runZonedGuarded`）
///
/// 所有异常统一输出到 `AppLogger`，并追加写入 `文档/FlashMemo/logs/error.log`，
/// 落盘失败时静默降级，避免异常处理本身引发崩溃循环。
class AppErrorHandler {
  AppErrorHandler._();

  static const String _logFileName = 'error.log';
  static const int _maxLogBytes = 512 * 1024;

  static bool _installed = false;

  /// 安装框架层与平台层异常捕获（需在 `WidgetsFlutterBinding.ensureInitialized()` 之后调用）
  static void install() {
    if (_installed) return;
    _installed = true;

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      record(
        details.exception,
        details.stack,
        source: details.library ?? 'FlutterError',
      );
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      record(error, stack, source: 'PlatformDispatcher');
      return true;
    };
  }

  /// 在受保护的 Zone 中执行启动逻辑，捕获异步未处理异常
  static void runGuarded(Future<void> Function() body) {
    runZonedGuarded(body, (error, stack) {
      record(error, stack, source: 'Zone');
    });
  }

  /// 记录一条未捕获异常：写入日志并追加到磁盘错误日志
  static void record(
    Object error,
    StackTrace? stack, {
    String source = 'unknown',
  }) {
    AppLogger.e('未捕获异常[$source]', error: error, stackTrace: stack);
    unawaited(_persist(error, stack, source));
  }

  /// 追加写入磁盘错误日志；超过上限时先清空再写入，防止无限增长
  static Future<void> _persist(
    Object error,
    StackTrace? stack,
    String source,
  ) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final logDir = Directory(p.join(dir.path, 'FlashMemo', 'logs'));
      if (!await logDir.exists()) {
        await logDir.create(recursive: true);
      }
      final file = File(p.join(logDir.path, _logFileName));
      if (await file.exists() && await file.length() > _maxLogBytes) {
        await file.writeAsString('', mode: FileMode.write);
      }
      await file.writeAsString(
        formatEntry(error, stack, source: source),
        mode: FileMode.append,
        flush: true,
      );
    } catch (_) {
      // 落盘失败时不抛出，避免异常处理本身导致崩溃循环
    }
  }

  /// 格式化错误日志条目：
  /// `[2027-01-01 22:10:11][Zone] Exception: boom` + 堆栈
  static String formatEntry(
    Object error,
    StackTrace? stack, {
    String source = 'unknown',
  }) {
    final now = DateTime.now();
    final ts = '${now.year}-${_pad2(now.month)}-${_pad2(now.day)} '
        '${_pad2(now.hour)}:${_pad2(now.minute)}:${_pad2(now.second)}';
    final buffer = StringBuffer()..writeln('[$ts][$source] $error');
    if (stack != null) {
      buffer.writeln(stack.toString().trimRight());
    }
    return buffer.toString();
  }

  static String _pad2(int value) => value.toString().padLeft(2, '0');
}
