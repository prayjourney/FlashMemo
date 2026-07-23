import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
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
  /// 首次启动时调用，若已有数据库但数据过少会自动重新拷贝
  Future<void> copyDictionaryDatabase() async {
    try {
      final dbPath = await getDictionaryDatabasePath();
      final dbFile = File(dbPath);

      bool shouldCopy = false;
      if (await dbFile.exists()) {
        // 检查现有数据库是否有效，或是否需要升级
        try {
          final db = await openDatabase(dbPath, readOnly: true);
          final tableResult = await db.rawQuery("SELECT COUNT(*) as c FROM sqlite_master WHERE type='table' AND name='dict'");
          final tableCount = (tableResult.first['c'] as num?)?.toInt() ?? 0;
          if (tableCount == 0) {
            shouldCopy = true;
            AppLogger.i('现有词典数据库缺少 dict 表，准备重新拷贝');
          } else {
            final rowResult = await db.rawQuery('SELECT COUNT(*) as c FROM dict');
            final rowCount = (rowResult.first['c'] as num?)?.toInt() ?? 0;
            if (rowCount < 500) {
              shouldCopy = true;
              AppLogger.i('现有词典数据库数据过少($rowCount)，准备重新拷贝');
            }
          }
          await db.close();

          // 额外检查：若 assets 中的数据库明显更大，说明有更新，也重新拷贝
          if (!shouldCopy) {
            try {
              final assetData = await rootBundle.load(
                'assets/${AppConstants.dictionaryDbName}',
              );
              final assetSize = assetData.lengthInBytes;
              final existingSize = await dbFile.length();
              if (assetSize > existingSize * 1.2) {
                shouldCopy = true;
                AppLogger.i('assets 词典数据库($assetSize) 大于现有($existingSize)，准备重新拷贝');
              }
            } catch (e) {
              // 无法读取 assets 大小时忽略
            }
          }
        } catch (e) {
          shouldCopy = true;
          AppLogger.i('现有词典数据库打开失败，准备重新拷贝: $e');
        }
      } else {
        shouldCopy = true;
      }

      if (!shouldCopy) {
        AppLogger.i('词典数据库已存在且有效，跳过复制');
        return;
      }

      // 删除旧文件（如果存在）
      if (await dbFile.exists()) {
        await dbFile.delete();
        AppLogger.i('已删除旧词典数据库');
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
