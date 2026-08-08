import 'package:sqflite/sqflite.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/logger.dart';
import '../database/app_database.dart';
import '../models/review_model.dart';

/// 复习状态数据仓库
/// 封装复习记录的 CRUD 操作及 SM-2 算法相关的查询
class ReviewRepository {
  final AppDatabase _appDatabase = AppDatabase.instance;

  Future<Database> get _db async => _appDatabase.database;

  /// 为单词创建复习记录
  Future<int> createReview(int wordId) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final id = await db.insert(DatabaseConstants.tableReviews, {
        DatabaseFields.wordId: wordId,
        DatabaseFields.interval: 0,
        DatabaseFields.repetitions: 0,
        DatabaseFields.easeFactor: AppConstants.defaultEaseFactor,
        DatabaseFields.nextReviewTime: now,
        DatabaseFields.lastReviewTime: null,
        DatabaseFields.status: 'new',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      });
      AppLogger.i('创建复习记录成功: id=$id, wordId=$wordId');
      return id;
    } catch (e, stackTrace) {
      AppLogger.e('创建复习记录失败: wordId=$wordId', error: e, stackTrace: stackTrace);
      return -1;
    }
  }

  /// 根据单词ID获取复习记录
  Future<ReviewModel?> getReviewByWordId(int wordId) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableReviews,
        where: '${DatabaseFields.wordId} = ?',
        whereArgs: [wordId],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return ReviewModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取复习记录失败: wordId=$wordId', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 根据ID获取复习记录
  Future<ReviewModel?> getReviewById(int id) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableReviews,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return ReviewModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取复习记录失败: id=$id', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 更新复习记录（SM-2 算法结果写入）
  Future<bool> updateReview({
    required int id,
    required int interval,
    required int repetitions,
    required double easeFactor,
    required String nextReviewTime,
    required String status,
  }) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final count = await db.update(
        DatabaseConstants.tableReviews,
        {
          DatabaseFields.interval: interval,
          DatabaseFields.repetitions: repetitions,
          DatabaseFields.easeFactor: easeFactor,
          DatabaseFields.nextReviewTime: nextReviewTime,
          DatabaseFields.lastReviewTime: now,
          DatabaseFields.status: status,
          DatabaseFields.updateTime: now,
        },
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
      );
      AppLogger.i('更新复习记录成功: id=$id, interval=$interval, easeFactor=$easeFactor');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('更新复习记录失败: id=$id', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 删除复习记录
  Future<bool> deleteReview(int id) async {
    try {
      final db = await _db;
      final count = await db.delete(
        DatabaseConstants.tableReviews,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
      );
      AppLogger.i('删除复习记录成功: id=$id');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('删除复习记录失败: id=$id', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 获取今日需要复习的单词ID列表
  /// 筛选条件：next_review_time <= 当前时间
  Future<List<int>> getDueWordIds({int? deckId, int limit = 100}) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();

      String whereClause = '${DatabaseFields.nextReviewTime} <= ?';
      List<dynamic> whereArgs = [now];

      if (deckId != null) {
        // 需要关联 words 表筛选 deck_id（过滤已删除单词）
        final results = await db.rawQuery('''
          SELECT r.${DatabaseFields.wordId}
          FROM ${DatabaseConstants.tableReviews} r
          INNER JOIN ${DatabaseConstants.tableWords} w
            ON r.${DatabaseFields.wordId} = w.${DatabaseFields.id}
          WHERE r.${DatabaseFields.nextReviewTime} <= ?
            AND w.${DatabaseFields.deckId} = ?
            AND w.${DatabaseFields.deletedAt} IS NULL
          ORDER BY r.${DatabaseFields.nextReviewTime} ASC
          LIMIT ?
        ''', [now, deckId, limit]);
        return results.map((r) => r[DatabaseFields.wordId] as int).toList();
      }

      final maps = await db.query(
        DatabaseConstants.tableReviews,
        columns: [DatabaseFields.wordId],
        where: whereClause,
        whereArgs: whereArgs,
        orderBy: '${DatabaseFields.nextReviewTime} ASC',
        limit: limit,
      );
      return maps.map((map) => map[DatabaseFields.wordId] as int).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取今日复习任务失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取新词（没有复习记录的单词）
  /// 支持按 CEFR 等级范围过滤
  Future<List<int>> getNewWordIds(
    int deckId, {
    int limit = 10,
    int? minCefr,
    int? maxCefr,
  }) async {
    try {
      final db = await _db;

      String whereClause = 'w.${DatabaseFields.deckId} = ? AND w.${DatabaseFields.deletedAt} IS NULL AND r.${DatabaseFields.id} IS NULL';
      List<dynamic> whereArgs = [deckId];

      if (minCefr != null) {
        whereClause += ' AND w.${DatabaseFields.wordDifficulty} >= ?';
        whereArgs.add(minCefr);
      }
      if (maxCefr != null) {
        whereClause += ' AND w.${DatabaseFields.wordDifficulty} <= ?';
        whereArgs.add(maxCefr);
      }

      final results = await db.rawQuery('''
        SELECT w.${DatabaseFields.id}
        FROM ${DatabaseConstants.tableWords} w
        LEFT JOIN ${DatabaseConstants.tableReviews} r
          ON w.${DatabaseFields.id} = r.${DatabaseFields.wordId}
        WHERE $whereClause
        ORDER BY w.${DatabaseFields.createTime} ASC
        LIMIT ?
      ''', [...whereArgs, limit]);
      return results.map((r) => r[DatabaseFields.id] as int).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取新词失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取某单词本下所有复习记录
  Future<List<ReviewModel>> getReviewsByDeckId(int deckId) async {
    try {
      final db = await _db;
      final results = await db.rawQuery('''
        SELECT r.*
        FROM ${DatabaseConstants.tableReviews} r
        INNER JOIN ${DatabaseConstants.tableWords} w
          ON r.${DatabaseFields.wordId} = w.${DatabaseFields.id}
        WHERE w.${DatabaseFields.deckId} = ?
          AND w.${DatabaseFields.deletedAt} IS NULL
        ORDER BY r.${DatabaseFields.nextReviewTime} ASC
      ''', [deckId]);
      return results.map((map) => ReviewModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取复习记录列表失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取某单词本的待复习数量
  Future<int> getDueCount(int deckId) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final results = await db.rawQuery('''
        SELECT COUNT(*) as count
        FROM ${DatabaseConstants.tableReviews} r
        INNER JOIN ${DatabaseConstants.tableWords} w
          ON r.${DatabaseFields.wordId} = w.${DatabaseFields.id}
        WHERE w.${DatabaseFields.deckId} = ?
          AND w.${DatabaseFields.deletedAt} IS NULL
          AND r.${DatabaseFields.nextReviewTime} <= ?
      ''', [deckId, now]);
      return (results.first['count'] as int?) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.e('获取待复习数量失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 获取某单词本的新词数量（无复习记录）
  /// 支持按 CEFR 等级范围过滤
  Future<int> getNewWordCount(
    int deckId, {
    int? minCefr,
    int? maxCefr,
  }) async {
    try {
      final db = await _db;

      String whereClause = 'w.${DatabaseFields.deckId} = ? AND w.${DatabaseFields.deletedAt} IS NULL AND r.${DatabaseFields.id} IS NULL';
      List<dynamic> whereArgs = [deckId];

      if (minCefr != null) {
        whereClause += ' AND w.${DatabaseFields.wordDifficulty} >= ?';
        whereArgs.add(minCefr);
      }
      if (maxCefr != null) {
        whereClause += ' AND w.${DatabaseFields.wordDifficulty} <= ?';
        whereArgs.add(maxCefr);
      }

      final results = await db.rawQuery('''
        SELECT COUNT(*) as count
        FROM ${DatabaseConstants.tableWords} w
        LEFT JOIN ${DatabaseConstants.tableReviews} r
          ON w.${DatabaseFields.id} = r.${DatabaseFields.wordId}
        WHERE $whereClause
      ''', whereArgs);
      return (results.first['count'] as int?) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.e('获取新词数量失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 获取单词掌握度分布（按 review status 分组）
  Future<Map<String, int>> getStatusDistribution() async {
    try {
      final db = await _db;
      final results = await db.rawQuery('''
        SELECT ${DatabaseFields.status}, COUNT(*) as count
        FROM ${DatabaseConstants.tableReviews}
        GROUP BY ${DatabaseFields.status}
      ''');
      final Map<String, int> distribution = {};
      for (final row in results) {
        final status = row[DatabaseFields.status] as String? ?? 'unknown';
        final count = row['count'] as int? ?? 0;
        distribution[status] = count;
      }
      return distribution;
    } catch (e, stackTrace) {
      AppLogger.e('获取掌握度分布失败', error: e, stackTrace: stackTrace);
      return {};
    }
  }

  /// 获取按 interval 分组的单词数量
  Future<Map<String, int>> getIntervalDistribution() async {
    try {
      final db = await _db;
      final results = await db.rawQuery('''
        SELECT
          CASE
            WHEN ${DatabaseFields.interval} = 0 THEN 'new'
            WHEN ${DatabaseFields.interval} <= 1 THEN '1d'
            WHEN ${DatabaseFields.interval} <= 7 THEN '7d'
            WHEN ${DatabaseFields.interval} <= 30 THEN '30d'
            ELSE '30d+'
          END as bucket,
          COUNT(*) as count
        FROM ${DatabaseConstants.tableReviews}
        GROUP BY bucket
      ''');
      final Map<String, int> distribution = {};
      for (final row in results) {
        final bucket = row['bucket'] as String? ?? 'unknown';
        final count = row['count'] as int? ?? 0;
        distribution[bucket] = count;
      }
      return distribution;
    } catch (e, stackTrace) {
      AppLogger.e('获取间隔分布失败', error: e, stackTrace: stackTrace);
      return {};
    }
  }

  /// 获取所有复习记录（带单词信息）
  Future<List<Map<String, dynamic>>> getAllReviewsWithWords() async {
    try {
      final db = await _db;
      final results = await db.rawQuery('''
        SELECT r.*, w.${DatabaseFields.term}, w.${DatabaseFields.deckId}
        FROM ${DatabaseConstants.tableReviews} r
        INNER JOIN ${DatabaseConstants.tableWords} w
          ON r.${DatabaseFields.wordId} = w.${DatabaseFields.id}
        WHERE w.${DatabaseFields.deletedAt} IS NULL
        ORDER BY r.${DatabaseFields.interval} DESC
      ''');
      return results;
    } catch (e, stackTrace) {
      AppLogger.e('获取复习记录失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取复习统计数据
  Future<Map<String, dynamic>> getReviewStats() async {
    try {
      final db = await _db;
      final results = await db.rawQuery('''
        SELECT
          COUNT(*) as total_words,
          AVG(${DatabaseFields.easeFactor}) as avg_ease_factor,
          AVG(${DatabaseFields.interval}) as avg_interval,
          AVG(${DatabaseFields.repetitions}) as avg_repetitions,
          MAX(${DatabaseFields.interval}) as max_interval,
          SUM(CASE WHEN ${DatabaseFields.status} = 'review' THEN 1 ELSE 0 END) as mature_words
        FROM ${DatabaseConstants.tableReviews}
      ''');
      if (results.isNotEmpty) {
        return results.first;
      }
      return {};
    } catch (e, stackTrace) {
      AppLogger.e('获取复习统计失败', error: e, stackTrace: stackTrace);
      return {};
    }
  }
}
