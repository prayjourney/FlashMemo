import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/logger.dart';

/// 数据库帮助类
/// 管理数据库文件的创建、升级和路径获取
class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  /// 获取应用数据库路径
  Future<String> getAppDatabasePath() async {
    final directory = await getApplicationDocumentsDirectory();
    return join(directory.path, AppConstants.appDbName);
  }

  /// 获取词典数据库路径
  Future<String> getDictionaryDatabasePath() async {
    final directory = await getApplicationDocumentsDirectory();
    return join(directory.path, AppConstants.dictionaryDbName);
  }

  /// 复制 assets 中的词典数据库到应用目录
  /// 首次启动时调用
  Future<void> copyDictionaryDatabase() async {
    try {
      final dbPath = await getDictionaryDatabasePath();
      final dbFile = File(dbPath);

      // 如果数据库已存在则跳过
      if (await dbFile.exists()) {
        AppLogger.i('词典数据库已存在，跳过复制');
        return;
      }

      AppLogger.i('开始复制词典数据库...');

      // 从 assets 读取数据库文件
      final ByteData data = await rootBundle.load(
        'assets/${AppConstants.dictionaryDbName}',
      );
      final List<int> bytes = data.buffer.asUint8List();

      // 写入应用目录
      await dbFile.writeAsBytes(bytes);

      AppLogger.i('词典数据库复制完成');
    } catch (e, stackTrace) {
      AppLogger.e('复制词典数据库失败', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// 删除词典数据库（用于重新初始化）
  Future<void> deleteDictionaryDatabase() async {
    try {
      final dbPath = await getDictionaryDatabasePath();
      final dbFile = File(dbPath);
      if (await dbFile.exists()) {
        await dbFile.delete();
        AppLogger.i('词典数据库已删除');
      }
    } catch (e, stackTrace) {
      AppLogger.e('删除词典数据库失败', error: e, stackTrace: stackTrace);
    }
  }
}
