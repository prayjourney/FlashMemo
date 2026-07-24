import 'package:sqflite/sqflite.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/logger.dart';
import '../database/app_database.dart';
import '../models/study_log_model.dart';

/// 学习日志数据仓库
/// 封装学习日志的 CRUD 操作及统计查询
class StudyLogRepository {
  final AppDatabase _appDatabase = AppDatabase.instance;

  Future<Database> get _db async => _appDatabase.database;

  /// 创建学习日志
  Future<int> createStudyLog({
    required String studyDate,
    int? deckId,
    int wordsNew = 0,
    int wordsReviewed = 0,
    int durationSeconds = 0,
  }) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final id = await db.insert(DatabaseConstants.tableStudyLogs, {
        DatabaseFields.studyDate: studyDate,
        DatabaseFields.deckId: deckId,
        DatabaseFields.wordsNew: wordsNew,
        DatabaseFields.wordsReviewed: wordsReviewed,
        DatabaseFields.durationSeconds: durationSeconds,
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      });
      AppLogger.i('创建学习日志成功: id=$id, date=$studyDate');
      return id;
    } catch (e, stackTrace) {
      AppLogger.e('创建学习日志失败: date=$studyDate', error: e, stackTrace: stackTrace);
      return -1;
    }
  }

  /// 获取指定日期的学习日志
  Future<StudyLogModel?> getStudyLogByDate(String studyDate, {int? deckId}) async {
    try {
      final db = await _db;
      String whereClause = '${DatabaseFields.studyDate} = ?';
      List<dynamic> whereArgs = [studyDate];

      if (deckId != null) {
        whereClause += ' AND ${DatabaseFields.deckId} = ?';
        whereArgs.add(deckId);
      }

      final maps = await db.query(
        DatabaseConstants.tableStudyLogs,
        where: whereClause,
        whereArgs: whereArgs,
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return StudyLogModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取学习日志失败: date=$studyDate', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 更新学习日志
  Future<bool> updateStudyLog({
    required int id,
    int? wordsNew,
    int? wordsReviewed,
    int? durationSeconds,
  }) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final updateData = <String, dynamic>{
        DatabaseFields.updateTime: now,
      };
      if (wordsNew != null) updateData[DatabaseFields.wordsNew] = wordsNew;
      if (wordsReviewed != null) updateData[DatabaseFields.wordsReviewed] = wordsReviewed;
      if (durationSeconds != null) updateData[DatabaseFields.durationSeconds] = durationSeconds;

      final count = await db.update(
        DatabaseConstants.tableStudyLogs,
        updateData,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
      );
      AppLogger.i('更新学习日志成功: id=$id');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('更新学习日志失败: id=$id', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 增加学习数据（如果不存在则创建）
  Future<bool> incrementStudyData({
    required String studyDate,
    int? deckId,
    int wordsNew = 0,
    int wordsReviewed = 0,
    int durationSeconds = 0,
  }) async {
    try {
      final existing = await getStudyLogByDate(studyDate, deckId: deckId);
      if (existing == null) {
        final id = await createStudyLog(
          studyDate: studyDate,
          deckId: deckId,
          wordsNew: wordsNew,
          wordsReviewed: wordsReviewed,
          durationSeconds: durationSeconds,
        );
        return id > 0;
      }

      return await updateStudyLog(
        id: existing.id,
        wordsNew: existing.wordsNew + wordsNew,
        wordsReviewed: existing.wordsReviewed + wordsReviewed,
        durationSeconds: existing.durationSeconds + durationSeconds,
      );
    } catch (e, stackTrace) {
      AppLogger.e('累加学习数据失败: date=$studyDate', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 获取最近N天的学习日志
  Future<List<StudyLogModel>> getRecentLogs({int days = 30, int? deckId}) async {
    try {
      final db = await _db;
      final endDate = DateTime.now();
      final startDate = endDate.subtract(Duration(days: days));
      final startDateStr = _formatDate(startDate);

      String whereClause = '${DatabaseFields.studyDate} >= ?';
      List<dynamic> whereArgs = [startDateStr];

      if (deckId != null) {
        whereClause += ' AND ${DatabaseFields.deckId} = ?';
        whereArgs.add(deckId);
      }

      final maps = await db.query(
        DatabaseConstants.tableStudyLogs,
        where: whereClause,
        whereArgs: whereArgs,
        orderBy: '${DatabaseFields.studyDate} DESC',
      );
      return maps.map((map) => StudyLogModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取近期学习日志失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取指定日期范围的学习日志
  Future<List<StudyLogModel>> getLogsByDateRange(String startDate, String endDate, {int? deckId}) async {
    try {
      final db = await _db;
      String whereClause = '${DatabaseFields.studyDate} >= ? AND ${DatabaseFields.studyDate} <= ?';
      List<dynamic> whereArgs = [startDate, endDate];

      if (deckId != null) {
        whereClause += ' AND ${DatabaseFields.deckId} = ?';
        whereArgs.add(deckId);
      }

      final maps = await db.query(
        DatabaseConstants.tableStudyLogs,
        where: whereClause,
        whereArgs: whereArgs,
        orderBy: '${DatabaseFields.studyDate} ASC',
      );
      return maps.map((map) => StudyLogModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取日期范围学习日志失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取总学习天数（有学习记录的日期数）
  Future<int> getTotalStudyDays({int? deckId}) async {
    try {
      final db = await _db;
      String whereClause = '';
      List<dynamic> whereArgs = [];

      if (deckId != null) {
        whereClause = 'WHERE ${DatabaseFields.deckId} = ?';
        whereArgs = [deckId];
      }

      final results = await db.rawQuery('''
        SELECT COUNT(DISTINCT ${DatabaseFields.studyDate}) as count
        FROM ${DatabaseConstants.tableStudyLogs}
        $whereClause
      ''', whereArgs);
      return (results.first['count'] as int?) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.e('获取总学习天数失败', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 获取连续打卡天数
  Future<int> getStreakDays() async {
    try {
      final logs = await getRecentLogs(days: 365);
      if (logs.isEmpty) return 0;

      final studyDates = logs.map((l) => l.studyDate).toSet();
      final today = _formatDate(DateTime.now());
      final yesterday = _formatDate(DateTime.now().subtract(const Duration(days: 1)));

      // 如果今天和昨天都没学习，连续天数为0
      if (!studyDates.contains(today) && !studyDates.contains(yesterday)) {
        return 0;
      }

      int streak = 0;
      DateTime checkDate = DateTime.now();

      // 如果今天没有学习，从昨天开始算
      if (!studyDates.contains(today)) {
        checkDate = checkDate.subtract(const Duration(days: 1));
      }

      while (studyDates.contains(_formatDate(checkDate))) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }

      return streak;
    } catch (e, stackTrace) {
      AppLogger.e('获取连续打卡天数失败', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 获取今日是否已学习
  Future<bool> hasStudiedToday() async {
    final today = _formatDate(DateTime.now());
    final log = await getStudyLogByDate(today);
    return log != null && (log.wordsNew > 0 || log.wordsReviewed > 0);
  }

  /// 获取总学习时长（秒）
  Future<int> getTotalStudyDuration() async {
    try {
      final db = await _db;
      final results = await db.rawQuery('''
        SELECT SUM(${DatabaseFields.durationSeconds}) as total
        FROM ${DatabaseConstants.tableStudyLogs}
      ''');
      return (results.first['total'] as int?) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.e('获取总学习时长失败', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 获取总学习单词数
  Future<int> getTotalWordsStudied() async {
    try {
      final db = await _db;
      final results = await db.rawQuery('''
        SELECT SUM(${DatabaseFields.wordsNew}) as total_new,
               SUM(${DatabaseFields.wordsReviewed}) as total_reviewed
        FROM ${DatabaseConstants.tableStudyLogs}
      ''');
      final newWords = (results.first['total_new'] as int?) ?? 0;
      final reviewed = (results.first['total_reviewed'] as int?) ?? 0;
      return newWords + reviewed;
    } catch (e, stackTrace) {
      AppLogger.e('获取总学习单词数失败', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 格式化日期为 YYYY-MM-DD
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// 获取最近N天的每日学习统计（自动补0）
  /// 返回按日期升序排列的列表
  Future<List<DailyStudyStat>> getDailyStats({required int days, int? deckId}) async {
    try {
      final logs = await getRecentLogs(days: days, deckId: deckId);
      final logMap = {for (var log in logs) log.studyDate: log};

      final List<DailyStudyStat> result = [];
      final now = DateTime.now();
      for (int i = days - 1; i >= 0; i--) {
        final date = now.subtract(Duration(days: i));
        final dateStr = _formatDate(date);
        final log = logMap[dateStr];
        result.add(DailyStudyStat(
          date: dateStr,
          label: '${date.month}/${date.day}',
          wordsNew: log?.wordsNew ?? 0,
          wordsReviewed: log?.wordsReviewed ?? 0,
          durationSeconds: log?.durationSeconds ?? 0,
        ));
      }
      return result;
    } catch (e, stackTrace) {
      AppLogger.e('获取每日统计失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }
}

/// 每日学习统计
class DailyStudyStat {
  final String date;
  final String label;
  final int wordsNew;
  final int wordsReviewed;
  final int durationSeconds;

  DailyStudyStat({
    required this.date,
    required this.label,
    required this.wordsNew,
    required this.wordsReviewed,
    required this.durationSeconds,
  });

  int get totalWords => wordsNew + wordsReviewed;
}
