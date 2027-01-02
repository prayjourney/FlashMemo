import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/csv_utils.dart';
import '../../core/utils/logger.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/deck_repository.dart';
import '../../l10n/app_text.dart';

/// 数据统计
class DataStats {
  const DataStats({
    required this.decks,
    required this.words,
    required this.reviews,
    required this.studyLogs,
    required this.userWordMeta,
    required this.achievements,
    required this.settings,
  });

  final int decks;
  final int words;
  final int reviews;
  final int studyLogs;
  final int userWordMeta;
  final int achievements;
  final int settings;
}

/// CSV 单词导入结果
class CsvImportResult {
  const CsvImportResult({
    required this.imported,
    required this.skipped,
    required this.invalid,
  });

  final int imported;
  final int skipped;
  final int invalid;
}

/// 备份恢复结果
class BackupRestoreResult {
  const BackupRestoreResult(this.restoredRows);

  final int restoredRows;
}

/// 数据导入导出与全量备份服务
class DataTransferService {
  DataTransferService._();

  static final DataTransferService instance = DataTransferService._();

  static AppDatabase get _appDatabase => AppDatabase.instance;
  static Future<Database> get _db => _appDatabase.database;

  /// 备份包含的用户表（按外键依赖顺序排列）
  static const List<String> backupTables = [
    DatabaseConstants.tableDecks,
    DatabaseConstants.tableWords,
    DatabaseConstants.tableUserWordMeta,
    DatabaseConstants.tableReviews,
    DatabaseConstants.tableStudyLogs,
    DatabaseConstants.tableAchievements,
    DatabaseConstants.tableSettings,
  ];

  static const String _backupApp = 'FlashMemo';
  static const String _backupFormat = 'full_backup';
  static const int _backupVersion = 1;

  /// 读取当前数据统计
  Future<DataStats> getDataStats() async {
    final db = await _db;
    Future<int> count(String table) async =>
        (await db.rawQuery('SELECT COUNT(*) AS c FROM "$table"')).first['c'] as int;

    return DataStats(
      decks: await count(DatabaseConstants.tableDecks),
      words: await count(DatabaseConstants.tableWords),
      reviews: await count(DatabaseConstants.tableReviews),
      studyLogs: await count(DatabaseConstants.tableStudyLogs),
      userWordMeta: await count(DatabaseConstants.tableUserWordMeta),
      achievements: await count(DatabaseConstants.tableAchievements),
      settings: await count(DatabaseConstants.tableSettings),
    );
  }

  /// 导出未删除单词为 CSV
  /// 前四列与 CsvUtils.parseWordImport 兼容：term,phonetic,definition,example
  Future<String> exportWordsCsv() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT w.${DatabaseFields.term} AS term,
             w.${DatabaseFields.phonetic} AS phonetic,
             w.${DatabaseFields.definition} AS definition,
             COALESCE(m.${DatabaseFields.customExample}, w.${DatabaseFields.exampleSentence}, '') AS example,
             w.${DatabaseFields.phoneticUs} AS phonetic_us,
             d.${DatabaseFields.name} AS deck,
             COALESCE(m.${DatabaseFields.note}, '') AS note,
             COALESCE(m.${DatabaseFields.tag}, '') AS tag,
             COALESCE(m.${DatabaseFields.isStarred}, 0) AS is_starred,
             COALESCE(w.${DatabaseFields.wordDifficulty}, 2) AS word_difficulty
      FROM ${DatabaseConstants.tableWords} w
      LEFT JOIN ${DatabaseConstants.tableDecks} d
        ON w.${DatabaseFields.deckId} = d.${DatabaseFields.id}
      LEFT JOIN ${DatabaseConstants.tableUserWordMeta} m
        ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
      WHERE w.${DatabaseFields.deletedAt} IS NULL
      ORDER BY d.${DatabaseFields.id}, w.${DatabaseFields.id}
    ''');

    final csvRows = <List<String>>[
      [
        'term',
        'phonetic',
        'definition',
        'example',
        'phonetic_us',
        'deck',
        'note',
        'tag',
        'is_starred',
        'word_difficulty',
      ],
    ];

    for (final row in rows) {
      csvRows.add([
        _str(row['term']),
        _str(row['phonetic']),
        _str(row['definition']),
        _str(row['example']),
        _str(row['phonetic_us']),
        _str(row['deck']),
        _str(row['note']),
        _str(row['tag']),
        _str(row['is_starred']),
        _str(row['word_difficulty']),
      ]);
    }

    AppLogger.i('导出 CSV 单词: ${rows.length} 条');
    return '\uFEFF${CsvUtils.encode(csvRows)}';
  }

  /// 导入 CSV 单词
  /// [targetDeckId] 为空时优先按 CSV 的 deck 列匹配已有单词本，否则使用默认单词本
  Future<CsvImportResult> importWordsCsv(
    String csvString, {
    int? targetDeckId,
  }) async {
    final db = await _db;
    final decks = await DeckRepository().getAllDecks();
    final deckByName = {
      for (final d in decks) d.name.toLowerCase(): d.id,
    };

    int? fallbackDeckId = targetDeckId;
    if (fallbackDeckId == null) {
      for (final d in decks) {
        if (d.isDefault) {
          fallbackDeckId = d.id;
          break;
        }
      }
      fallbackDeckId ??= decks.isNotEmpty ? decks.first.id : null;
    }
    if (fallbackDeckId == null) {
      throw FormatException(tr('没有可用的单词本，请先创建单词本'));
    }

    final cleanCsv = csvString.startsWith('\uFEFF')
        ? csvString.substring(1)
        : csvString;
    final rawRows = CsvUtils.decode(cleanCsv);
    if (rawRows.isEmpty) {
      return const CsvImportResult(imported: 0, skipped: 0, invalid: 0);
    }

    final header = rawRows.first
        .map((e) => e.toString().trim().toLowerCase())
        .toList();
    final hasHeader = header.contains('term') ||
        header.contains('word') ||
        header.contains('单词');
    final deckColumn = hasHeader ? header.indexOf('deck') : -1;
    final noteColumn = hasHeader ? header.indexOf('note') : -1;
    final tagColumn = hasHeader ? header.indexOf('tag') : -1;
    final starColumn = hasHeader ? header.indexOf('is_starred') : -1;
    final startIndex = hasHeader ? 1 : 0;

    final now = DateTime.now().toIso8601String();
    final touchedDecks = <int>{};
    var imported = 0;
    var skipped = 0;
    var invalid = 0;

    await db.transaction((txn) async {
      for (var i = startIndex; i < rawRows.length; i++) {
        final row = rawRows[i];
        final term = row.isNotEmpty ? row[0].toString().trim() : '';
        if (term.isEmpty) {
          invalid++;
          continue;
        }

        var deckId = fallbackDeckId!;
        if (deckColumn >= 0 && deckColumn < row.length) {
          final deckName = row[deckColumn].toString().trim().toLowerCase();
          final matched = deckByName[deckName];
          if (matched != null) deckId = matched;
        }

        final exists = await txn.rawQuery(
          'SELECT 1 FROM ${DatabaseConstants.tableWords} '
          'WHERE ${DatabaseFields.deckId} = ? '
          'AND ${DatabaseFields.term} = ? COLLATE NOCASE '
          'AND ${DatabaseFields.deletedAt} IS NULL LIMIT 1',
          [deckId, term],
        );
        if (exists.isNotEmpty) {
          skipped++;
          continue;
        }

        final definition = row.length > 2 ? row[2].toString().trim() : '';
        final phonetic = row.length > 1 ? row[1].toString().trim() : '';
        final example = row.length > 3 ? row[3].toString().trim() : '';
        final phoneticUs = header.contains('phonetic_us') &&
                header.indexOf('phonetic_us') < row.length
            ? row[header.indexOf('phonetic_us')].toString().trim()
            : '';

        final wordId = await txn.insert(DatabaseConstants.tableWords, {
          DatabaseFields.deckId: deckId,
          DatabaseFields.term: term,
          DatabaseFields.phonetic: phonetic.isEmpty ? null : phonetic,
          DatabaseFields.phoneticUs: phoneticUs.isEmpty ? null : phoneticUs,
          DatabaseFields.definition: definition,
          DatabaseFields.exampleSentence: example.isEmpty ? null : example,
          DatabaseFields.source: 1,
          DatabaseFields.wordDifficulty: 2,
          DatabaseFields.createTime: now,
          DatabaseFields.updateTime: now,
        });

        final note = noteColumn >= 0 && noteColumn < row.length
            ? row[noteColumn].toString().trim()
            : '';
        final tag = tagColumn >= 0 && tagColumn < row.length
            ? row[tagColumn].toString().trim()
            : '';
        final isStarred = starColumn >= 0 && starColumn < row.length &&
            (row[starColumn].toString().trim() == '1' ||
                row[starColumn].toString().trim().toLowerCase() == 'true');
        if (note.isNotEmpty || tag.isNotEmpty || isStarred) {
          await _upsertMeta(
            txn,
            term,
            note: note.isEmpty ? null : note,
            tag: tag.isEmpty ? null : tag,
            isStarred: isStarred,
            now: now,
          );
        }

        await txn.insert(DatabaseConstants.tableReviews, {
          DatabaseFields.wordId: wordId,
          DatabaseFields.interval: 0,
          DatabaseFields.repetitions: 0,
          DatabaseFields.easeFactor: AppConstants.defaultEaseFactor,
          DatabaseFields.status: 'new',
          DatabaseFields.createTime: now,
          DatabaseFields.updateTime: now,
        });

        touchedDecks.add(deckId);
        imported++;
      }
    });

    for (final deckId in touchedDecks) {
      await DeckRepository().updateWordCount(deckId);
    }

    AppLogger.i('导入 CSV 完成: 新增 $imported, 跳过 $skipped, 无效 $invalid');
    return CsvImportResult(
      imported: imported,
      skipped: skipped,
      invalid: invalid,
    );
  }

  /// 导出全量 JSON 备份
  Future<String> exportBackupJson() async {
    final db = await _db;
    final tables = <String, List<Map<String, dynamic>>>{};
    for (final table in backupTables) {
      final rows = await db.query(table);
      tables[table] = rows;
    }

    final payload = {
      'app': _backupApp,
      'format': _backupFormat,
      'version': _backupVersion,
      'dbVersion': AppConstants.databaseVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'tables': tables,
    };

    AppLogger.i('导出全量备份: ${tables.values.fold<int>(0, (sum, r) => sum + r.length)} 行');
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// 从 JSON 备份恢复（会覆盖当前全部用户数据）
  Future<BackupRestoreResult> restoreBackupJson(String jsonString) async {
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonString);
    } catch (e) {
      throw FormatException(tr('备份文件不是有效的 JSON'));
    }
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(tr('备份文件格式不正确'));
    }
    if (decoded['app'] != _backupApp || decoded['format'] != _backupFormat) {
      throw FormatException(tr('不是 FlashMemo 全量备份文件'));
    }
    final tables = decoded['tables'];
    if (tables is! Map<String, dynamic>) {
      throw FormatException(tr('备份文件缺少数据表'));
    }
    for (final table in backupTables) {
      final rows = tables[table];
      if (rows is! List || rows.any((r) => r is! Map<String, dynamic>)) {
        throw FormatException(tr('备份文件数据表 {table} 格式不正确', {'table': '$table'}));
      }
    }

    final db = await _db;
    var restoredRows = 0;

    await db.transaction((txn) async {
      // 按外键依赖逆序清空
      for (final table in backupTables.reversed) {
        await txn.delete(table);
      }
      // 按依赖顺序恢复并保留原主键
      for (final table in backupTables) {
        final rows = tables[table] as List<dynamic>;
        for (final row in rows) {
          await txn.insert(table, row as Map<String, dynamic>);
          restoredRows++;
        }
      }
      // 同步自增序列，避免恢复后新记录主键冲突
      for (final table in backupTables) {
        final maxId = await txn.rawQuery('SELECT COALESCE(MAX(id), 0) AS m FROM "$table"');
        final seq = maxId.first['m'] as int;
        await txn.execute(
          'INSERT OR REPLACE INTO sqlite_sequence(name, seq) VALUES (?, ?)',
          [table, seq],
        );
      }
      // 同步单词本词数
      await txn.execute('''
        UPDATE ${DatabaseConstants.tableDecks}
        SET ${DatabaseFields.wordCount} = (
          SELECT COUNT(*) FROM ${DatabaseConstants.tableWords}
          WHERE ${DatabaseConstants.tableWords}.${DatabaseFields.deckId} = ${DatabaseConstants.tableDecks}.${DatabaseFields.id}
            AND ${DatabaseConstants.tableWords}.${DatabaseFields.deletedAt} IS NULL
        )
      ''');
    });

    AppLogger.i('从备份恢复完成: $restoredRows 行');
    return BackupRestoreResult(restoredRows);
  }

  /// 更新或插入用户全局词条元数据
  Future<void> _upsertMeta(
    Transaction txn,
    String term, {
    String? note,
    String? tag,
    required bool isStarred,
    required String now,
  }) async {
    final existing = await txn.query(
      DatabaseConstants.tableUserWordMeta,
      where: '${DatabaseFields.term} = ?',
      whereArgs: [term],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      await txn.update(
        DatabaseConstants.tableUserWordMeta,
        {
          if (note != null) DatabaseFields.note: note,
          if (tag != null) DatabaseFields.tag: tag,
          DatabaseFields.isStarred: isStarred ? 1 : 0,
          DatabaseFields.updateTime: now,
        },
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      await txn.insert(DatabaseConstants.tableUserWordMeta, {
        DatabaseFields.term: term,
        DatabaseFields.note: note,
        DatabaseFields.tag: tag,
        DatabaseFields.isStarred: isStarred ? 1 : 0,
        DatabaseFields.status: 0,
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      });
    }
  }

  static String _str(Object? value) => value == null ? '' : value.toString();
}
