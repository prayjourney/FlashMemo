import 'package:sqflite/sqflite.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/logger.dart';
import '../database/app_database.dart';

/// 设置数据仓库
/// 封装应用设置的 CRUD 操作
class SettingsRepository {
  final AppDatabase _appDatabase = AppDatabase.instance;

  Future<Database> get _db async => _appDatabase.database;

  /// 获取设置值
  Future<String?> getSetting(String key) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableSettings,
        columns: [DatabaseFields.settingValue],
        where: '${DatabaseFields.settingKey} = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return maps.first[DatabaseFields.settingValue] as String?;
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取设置失败: key=$key', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 获取设置值（带默认值回退）
  Future<String> getSettingWithDefault(String key) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableSettings,
        columns: [DatabaseFields.settingValue, DatabaseFields.defaultValue],
        where: '${DatabaseFields.settingKey} = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return maps.first[DatabaseFields.settingValue] as String?
            ?? maps.first[DatabaseFields.defaultValue] as String? 
            ?? '';
      }
      return '';
    } catch (e, stackTrace) {
      AppLogger.e('获取设置失败: key=$key', error: e, stackTrace: stackTrace);
      return '';
    }
  }

  /// 更新设置值（不存在则插入）
  Future<bool> setSetting(String key, String value) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final count = await db.update(
        DatabaseConstants.tableSettings,
        {
          DatabaseFields.settingValue: value,
          DatabaseFields.updateTime: now,
        },
        where: '${DatabaseFields.settingKey} = ?',
        whereArgs: [key],
      );
      if (count > 0) {
        AppLogger.i('更新设置成功: key=$key, value=$value');
        return true;
      }
      // key 不存在，插入新记录
      await db.insert(DatabaseConstants.tableSettings, {
        DatabaseFields.settingKey: key,
        DatabaseFields.settingValue: value,
        DatabaseFields.defaultValue: value,
        DatabaseFields.description: '',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      });
      AppLogger.i('插入设置成功: key=$key, value=$value');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('更新设置失败: key=$key', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 恢复默认设置
  Future<bool> resetToDefault(String key) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableSettings,
        columns: [DatabaseFields.defaultValue],
        where: '${DatabaseFields.settingKey} = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        final defaultValue = maps.first[DatabaseFields.defaultValue] as String?;
        if (defaultValue != null) {
          return await setSetting(key, defaultValue);
        }
      }
      return false;
    } catch (e, stackTrace) {
      AppLogger.e('恢复默认设置失败: key=$key', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 获取所有设置
  Future<Map<String, String>> getAllSettings() async {
    try {
      final db = await _db;
      final maps = await db.query(DatabaseConstants.tableSettings);
      return {
        for (var map in maps)
          map[DatabaseFields.settingKey] as String: map[DatabaseFields.settingValue] as String? ?? ''
      };
    } catch (e, stackTrace) {
      AppLogger.e('获取所有设置失败', error: e, stackTrace: stackTrace);
      return {};
    }
  }
}
