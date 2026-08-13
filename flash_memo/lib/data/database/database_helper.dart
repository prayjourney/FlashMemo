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

  /// 获取本地词典版本号文件路径
  Future<String> _getLocalDictVersionPath() async {
    final directory = await getApplicationDocumentsDirectory();
    return join(directory.path, 'dict_version.txt');
  }

  /// 读取 assets 中的词典版本号
  Future<int> _getAssetDictVersion() async {
    try {
      final versionString = await rootBundle.loadString('assets/data/dict_version.txt');
      return int.tryParse(versionString.trim()) ?? 1;
    } catch (e) {
      AppLogger.w('读取 assets 词典版本号失败: $e');
      return 1;
    }
  }

  /// 读取本地保存的词典版本号
  Future<int> _getLocalDictVersion() async {
    try {
      final versionFile = File(await _getLocalDictVersionPath());
      if (await versionFile.exists()) {
        final versionString = await versionFile.readAsString();
        return int.tryParse(versionString.trim()) ?? 1;
      }
    } catch (e) {
      AppLogger.w('读取本地词典版本号失败: $e');
    }
    return 0;
  }

  /// 保存词典版本号到本地
  Future<void> _saveLocalDictVersion(int version) async {
    try {
      final versionFile = File(await _getLocalDictVersionPath());
      await versionFile.writeAsString(version.toString());
    } catch (e) {
      AppLogger.w('保存本地词典版本号失败: $e');
    }
  }

  /// 复制 assets 中的词典数据库到应用目录
  /// 首次启动时调用，若已有数据库但版本过期或数据过少会自动重新拷贝
  Future<void> copyDictionaryDatabase() async {
    try {
      final dbPath = await getDictionaryDatabasePath();
      final dbFile = File(dbPath);

      bool shouldCopy = false;
      String copyReason = '';

      if (await dbFile.exists()) {
        // 1. 检查版本号
        final assetVersion = await _getAssetDictVersion();
        final localVersion = await _getLocalDictVersion();
        if (assetVersion > localVersion) {
          shouldCopy = true;
          copyReason = 'assets 词典版本($assetVersion) 高于本地($localVersion)';
        }

        // 2. 检查现有数据库是否有效
        if (!shouldCopy) {
          try {
            final db = await openDatabase(dbPath, readOnly: true);
            final tableResult = await db.rawQuery("SELECT COUNT(*) as c FROM sqlite_master WHERE type='table' AND name='dict'");
            final tableCount = (tableResult.first['c'] as num?)?.toInt() ?? 0;
            if (tableCount == 0) {
              shouldCopy = true;
              copyReason = '现有词典数据库缺少 dict 表';
            } else {
              final rowResult = await db.rawQuery('SELECT COUNT(*) as c FROM dict');
              final rowCount = (rowResult.first['c'] as num?)?.toInt() ?? 0;
              if (rowCount < 500) {
                shouldCopy = true;
                copyReason = '现有词典数据库数据过少($rowCount)';
              }
            }
            await db.close();
          } catch (e) {
            shouldCopy = true;
            copyReason = '现有词典数据库打开失败: $e';
          }
        }

        // 3. 额外检查：若 assets 中的数据库明显更大，说明有更新，也重新拷贝
        if (!shouldCopy) {
          try {
            final assetData = await rootBundle.load(
              'assets/${AppConstants.dictionaryDbName}',
            );
            final assetSize = assetData.lengthInBytes;
            final existingSize = await dbFile.length();
            if (assetSize > existingSize * 1.2) {
              shouldCopy = true;
              copyReason = 'assets 词典数据库($assetSize) 大于现有($existingSize)';
            }
          } catch (e) {
            // 无法读取 assets 大小时忽略
          }
        }
      } else {
        shouldCopy = true;
        copyReason = '本地词典数据库不存在';
      }

      if (!shouldCopy) {
        AppLogger.i('词典数据库已存在且有效，跳过复制');
        return;
      }

      AppLogger.i('准备重新拷贝词典数据库: $copyReason');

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

      // 保存版本号
      final assetVersion = await _getAssetDictVersion();
      await _saveLocalDictVersion(assetVersion);

      AppLogger.i('词典数据库复制完成 (版本 $assetVersion)');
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
