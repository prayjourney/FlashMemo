import 'package:sqflite/sqflite.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/logger.dart';
import 'database_helper.dart';

/// 词典数据库管理类
/// 只读数据库，用于查询内置词典数据
class DictionaryDatabase {
  DictionaryDatabase._();

  static final DictionaryDatabase instance = DictionaryDatabase._();
  static Database? _database;

  /// 获取数据库实例
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// 初始化词典数据库
  Future<Database> _initDatabase() async {
    final path = await DatabaseHelper.instance.getDictionaryDatabasePath();

    AppLogger.i('初始化词典数据库: $path');

    return openDatabase(
      path,
      readOnly: true,
    );
  }

  /// 根据单词精确查询
  Future<Map<String, dynamic>?> queryByWord(String word) async {
    try {
      final db = await database;
      final results = await db.query(
        DatabaseConstants.tableDict,
        where: '${DatabaseFields.word} = ?',
        whereArgs: [word],
        limit: 1,
      );

      if (results.isNotEmpty) {
        return results.first;
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('词典查询失败: $word', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 前缀模糊搜索单词
  Future<List<Map<String, dynamic>>> searchWords(
    String keyword, {
    int limit = 30,
  }) async {
    try {
      final db = await database;
      final results = await db.query(
        DatabaseConstants.tableDict,
        where: '${DatabaseFields.word} LIKE ?',
        whereArgs: ['$keyword%'],
        orderBy: '${DatabaseFields.frequency} ASC',
        limit: limit,
      );

      return results;
    } catch (e, stackTrace) {
      AppLogger.e('词典搜索失败: $keyword', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 按词频取前 N 个高频单词（排除人名/地名/姓氏）
  Future<List<Map<String, dynamic>>> getTopWords(int limit) async {
    try {
      final db = await database;
      final results = await db.query(
        DatabaseConstants.tableDict,
        where: "${DatabaseFields.translation} NOT LIKE '%人名%' AND ${DatabaseFields.translation} NOT LIKE '%地名%' AND ${DatabaseFields.translation} NOT LIKE '%姓氏%'",
        orderBy: '${DatabaseFields.frequency} ASC',
        limit: limit,
      );
      return results;
    } catch (e, stackTrace) {
      AppLogger.e('获取高频词失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 按 CEFR 等级范围随机取前 N 个单词（排除人名/地名/姓氏等专有名词）
  Future<List<Map<String, dynamic>>> getTopWordsByCefrRange(
    String minCefr,
    String maxCefr, {
    int limit = 20,
  }) async {
    try {
      final db = await database;
      const translation = DatabaseFields.translation;
      final results = await db.query(
        DatabaseConstants.tableDict,
        where: "cefr_level >= ? AND cefr_level <= ?"
            " AND $translation NOT LIKE '%人名%'"
            " AND $translation NOT LIKE '%地名%'"
            " AND $translation NOT LIKE '%姓氏%'"
            " AND $translation NOT LIKE '%（男子%'"
            " AND $translation NOT LIKE '%（女子%'"
            " AND $translation NOT LIKE '%（姓%'"
            " AND $translation NOT LIKE '%（美国%'"
            " AND $translation NOT LIKE '%（英国%'"
            " AND $translation NOT LIKE '%（中国%'"
            " AND $translation NOT LIKE '%（法国%'"
            " AND $translation NOT LIKE '%（日本%'"
            " AND $translation NOT LIKE '%郡名%'"
            " AND $translation NOT LIKE '%市名%'"
            " AND $translation NOT LIKE '%州名%'"
            " AND $translation NOT LIKE '%国名%'"
            " AND $translation NOT LIKE '%省名%'"
            " AND $translation NOT LIKE '%（英格兰%'"
            " AND $translation NOT LIKE '%（苏格兰%'"
            " AND $translation NOT LIKE '%（威尔士%'"
            " AND $translation NOT LIKE '%（爱尔兰%'"
            " AND $translation NOT LIKE '%（希腊%'"
            " AND $translation NOT LIKE '%（罗马%'"
            " AND $translation NOT LIKE '%（德国%'"
            " AND $translation NOT LIKE '%（意大利%'"
            " AND $translation NOT LIKE '%（印度%'"
            " AND $translation NOT LIKE '%（俄国%'"
            " AND $translation NOT LIKE '%（西班牙%'"
            " AND $translation NOT LIKE '%（葡萄牙%'"
            " AND $translation NOT LIKE '%（圣经%'"
            " AND $translation NOT LIKE '%（基督教%'",
        whereArgs: [minCefr, maxCefr],
        orderBy: 'RANDOM()',
        limit: limit,
      );
      return results;
    } catch (e, stackTrace) {
      AppLogger.e('获取分级高频词失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 关闭数据库
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      AppLogger.i('词典数据库已关闭');
    }
  }
}
