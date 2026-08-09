import 'package:sqflite/sqflite.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/logger.dart';
import '../database/app_database.dart';
import '../models/deck_model.dart';

/// 单词本数据仓库
/// 封装单词本的 CRUD 操作
class DeckRepository {
  final AppDatabase _appDatabase = AppDatabase.instance;

  /// 获取数据库实例
  Future<Database> get _db async => _appDatabase.database;

  /// 获取所有单词本
  /// 排序规则：按 sort_order 升序（系统单词本固定在前，自建单词本可手动调整）
  Future<List<DeckModel>> getAllDecks() async {
    try {
      final db = await _db;
      // 兼容旧数据：将名称"扩展词库"更新为"扩展单词本"
      await db.update(
        DatabaseConstants.tableDecks,
        {DatabaseFields.name: '扩展单词本'},
        where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
        whereArgs: ['扩展词库', 1],
      );
      final maps = await db.query(
        DatabaseConstants.tableDecks,
        orderBy: '${DatabaseFields.sortOrder} ASC',
      );
      return maps.map((map) => DeckModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取单词本列表失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 根据 ID 获取单词本
  Future<DeckModel?> getDeckById(int id) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return DeckModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取单词本失败: id=$id', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 获取默认单词本
  Future<DeckModel?> getDefaultDeck() async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.isDefault} = ?',
        whereArgs: [1],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return DeckModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取默认单词本失败', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 创建单词本
  Future<int> createDeck(String name, {String? description, int color = 0, bool isSystem = false}) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();

      // 分配 sort_order：系统单词本固定值，自建单词本取当前最大值 + 1
      int sortOrder;
      if (isSystem) {
        // 系统单词本由调用方或 _onCreate 指定固定 sort_order
        sortOrder = 0;
      } else {
        final result = await db.rawQuery(
          'SELECT MAX(${DatabaseFields.sortOrder}) as max_sort FROM ${DatabaseConstants.tableDecks}',
        );
        final maxSort = (result.first['max_sort'] as int?) ?? 99;
        sortOrder = maxSort + 1;
      }

      final id = await db.insert(DatabaseConstants.tableDecks, {
        DatabaseFields.name: name,
        DatabaseFields.description: description,
        DatabaseFields.color: color,
        DatabaseFields.isDefault: 0,
        DatabaseFields.isSystem: isSystem ? 1 : 0,
        DatabaseFields.wordCount: 0,
        DatabaseFields.sortOrder: sortOrder,
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      });
      AppLogger.i('创建单词本成功: id=$id, name=$name, sort_order=$sortOrder');
      return id;
    } catch (e, stackTrace) {
      AppLogger.e('创建单词本失败: name=$name', error: e, stackTrace: stackTrace);
      return -1;
    }
  }

  /// 获取扩展单词本系统单词本
  Future<DeckModel?> getExpansionDeck() async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
        whereArgs: ['扩展单词本', 1],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return DeckModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取扩展单词本失败', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 获取或创建默认用户单词本
  /// 如果没有用户自建单词本，自动创建一个「我的单词本」
  Future<DeckModel> getOrCreateDefaultUserDeck() async {
    try {
      final db = await _db;
      // 查找已有的用户自建单词本
      final maps = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.isSystem} = ? AND ${DatabaseFields.isDefault} = ?',
        whereArgs: [0, 0],
        orderBy: '${DatabaseFields.createTime} ASC',
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return DeckModel.fromMap(maps.first);
      }
      // 创建默认用户单词本
      final now = DateTime.now().toIso8601String();
      final id = await db.insert(DatabaseConstants.tableDecks, {
        DatabaseFields.name: '我的单词本',
        DatabaseFields.description: '手动添加的单词',
        DatabaseFields.color: 0,
        DatabaseFields.isDefault: 0,
        DatabaseFields.isSystem: 0,
        DatabaseFields.wordCount: 0,
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      });
      final newMap = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
        limit: 1,
      );
      AppLogger.i('自动创建默认用户单词本: id=$id');
      return DeckModel.fromMap(newMap.first);
    } catch (e, stackTrace) {
      AppLogger.e('获取或创建默认用户单词本失败', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// 获取收藏单词本
  Future<DeckModel?> getFavoriteDeck() async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
        whereArgs: ['收藏单词本', 1],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return DeckModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取收藏单词本失败', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 更新单词本
  Future<bool> updateDeck(int id, {String? name, String? description, int? color}) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final updateData = <String, dynamic>{
        DatabaseFields.updateTime: now,
      };
      if (name != null) updateData[DatabaseFields.name] = name;
      if (description != null) updateData[DatabaseFields.description] = description;
      if (color != null) updateData[DatabaseFields.color] = color;

      final count = await db.update(
        DatabaseConstants.tableDecks,
        updateData,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
      );
      AppLogger.i('更新单词本成功: id=$id');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('更新单词本失败: id=$id', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 删除单词本（假删除：标记 words.deleted_at，保留用户数据）
  Future<bool> deleteDeck(int id) async {
    try {
      final db = await _db;
      // 检查是否是系统单词本
      final deck = await getDeckById(id);
      if (deck != null && deck.isSystem) {
        AppLogger.w('不能删除系统单词本: id=$id');
        return false;
      }
      final now = DateTime.now().toIso8601String();
      // 假删除该单词本下的所有单词
      await db.update(
        DatabaseConstants.tableWords,
        {
          DatabaseFields.deletedAt: now,
          DatabaseFields.updateTime: now,
        },
        where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.deletedAt} IS NULL',
        whereArgs: [id],
      );
      // 删除单词本
      final count = await db.delete(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
      );
      AppLogger.i('删除单词本成功: id=$id');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('删除单词本失败: id=$id', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 批量更新单词本排序
  /// [orders] 为 {deckId: sortOrder} 的映射
  Future<bool> updateSortOrders(Map<int, int> orders) async {
    try {
      final db = await _db;
      await db.transaction((txn) async {
        for (final entry in orders.entries) {
          await txn.update(
            DatabaseConstants.tableDecks,
            {DatabaseFields.sortOrder: entry.value},
            where: '${DatabaseFields.id} = ?',
            whereArgs: [entry.key],
          );
        }
      });
      AppLogger.i('更新单词本排序完成: ${orders.length} 个');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('更新单词本排序失败', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 更新单词本单词数量（不含已删除）
  Future<bool> updateWordCount(int deckId) async {
    try {
      final db = await _db;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ? AND ${DatabaseFields.deletedAt} IS NULL',
        [deckId],
      );
      final count = (result.first['count'] as int?) ?? 0;

      await db.update(
        DatabaseConstants.tableDecks,
        {DatabaseFields.wordCount: count},
        where: '${DatabaseFields.id} = ?',
        whereArgs: [deckId],
      );
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('更新单词本数量失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return false;
    }
  }
}
