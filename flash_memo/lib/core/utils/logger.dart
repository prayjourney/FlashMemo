import 'package:logger/logger.dart';

/// 全局日志实例
/// 用于记录关键操作和异常分支
final Logger appLogger = Logger(
  printer: PrettyPrinter(
    methodCount: 2,
    errorMethodCount: 8,
    lineLength: 120,
    colors: true,
    printEmojis: false,
    dateTimeFormat: DateTimeFormat.dateAndTime,
  ),
  filter: ProductionFilter(),
);

/// 日志级别枚举
enum LogLevel { debug, info, warning, error }

/// 日志工具类
/// 封装常用日志方法，统一日志输出格式
class AppLogger {
  static void d(String message, {dynamic error, StackTrace? stackTrace}) {
    appLogger.d(message, error: error, stackTrace: stackTrace);
  }

  static void i(String message, {dynamic error, StackTrace? stackTrace}) {
    appLogger.i(message, error: error, stackTrace: stackTrace);
  }

  static void w(String message, {dynamic error, StackTrace? stackTrace}) {
    appLogger.w(message, error: error, stackTrace: stackTrace);
  }

  static void e(String message, {dynamic error, StackTrace? stackTrace}) {
    appLogger.e(message, error: error, stackTrace: stackTrace);
  }
}
