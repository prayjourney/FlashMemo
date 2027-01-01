import 'package:sqflite/sqflite.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/logger.dart';
import '../database/app_database.dart';
import '../models/user_word_meta_model.dart';
import '../models/word_model.dart';
import 'deck_repository.dart';
import 'dictionary_repository.dart';

/// 单词数据仓库
/// 封装单词的 CRUD 操作
class WordRepository {
  final AppDatabase _appDatabase = AppDatabase.instance;

  Future<Database> get _db async => _appDatabase.database;

  /// 获取单词本下的所有单词（自动 JOIN user_word_meta 填充用户数据）
  Future<List<WordModel>> getWordsByDeckId(int deckId, {int? limit}) async {
    try {
      final db = await _db;
      final sql = '''
        SELECT w.*, m.note, m.tag, m.is_starred, m.difficulty,
               m.custom_example as example_sentence
        FROM ${DatabaseConstants.tableWords} w
        LEFT JOIN ${DatabaseConstants.tableUserWordMeta} m ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE w.${DatabaseFields.deckId} = ? AND w.${DatabaseFields.deletedAt} IS NULL
        ORDER BY w.${DatabaseFields.createTime} DESC
        ${limit != null ? 'LIMIT $limit' : ''}
      ''';
      final maps = await db.rawQuery(sql, [deckId]);
      final words = maps.map((map) => WordModel.fromMap(map)).toList();
      // 字段为空时回查词典补全
      for (var i = 0; i < words.length; i++) {
        final word = words[i];
        if (word.definition.isNotEmpty != true ||
            word.phonetic?.isNotEmpty != true) {
          final dictInfo = await DictionaryRepository().getQuickInfo(word.term);
          words[i] = word.copyWith(
            definition: word.definition.isNotEmpty == true
                ? word.definition
                : (dictInfo['definition']?.isNotEmpty == true
                    ? dictInfo['definition']
                    : word.definition),
            phonetic: word.phonetic?.isNotEmpty == true
                ? word.phonetic
                : (dictInfo['phonetic']?.isNotEmpty == true
                    ? dictInfo['phonetic']
                    : word.phonetic),
          );
        }
      }
      return words;
    } catch (e, stackTrace) {
      AppLogger.e('获取单词列表失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 根据 ID 获取单词（自动 JOIN user_word_meta，例句为空时回查 dict）
  Future<WordModel?> getWordById(int id) async {
    try {
      final db = await _db;
      final maps = await db.rawQuery('''
        SELECT w.*, m.note, m.tag, m.is_starred, m.difficulty,
               m.custom_example as example_sentence
        FROM ${DatabaseConstants.tableWords} w
        LEFT JOIN ${DatabaseConstants.tableUserWordMeta} m ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE w.${DatabaseFields.id} = ? AND w.${DatabaseFields.deletedAt} IS NULL
        LIMIT 1
      ''', [id]);
      if (maps.isNotEmpty) {
        var word = WordModel.fromMap(maps.first);
        // 字段为空时回查词典补全
        if (word.definition.isNotEmpty != true ||
            word.phonetic?.isNotEmpty != true ||
            word.exampleSentence?.isNotEmpty != true) {
          final dictInfo = await DictionaryRepository().getQuickInfo(word.term);
          word = word.copyWith(
            definition: word.definition.isNotEmpty == true
                ? word.definition
                : (dictInfo['definition']?.isNotEmpty == true
                    ? dictInfo['definition']
                    : word.definition),
            phonetic: word.phonetic?.isNotEmpty == true
                ? word.phonetic
                : (dictInfo['phonetic']?.isNotEmpty == true
                    ? dictInfo['phonetic']
                    : word.phonetic),
            exampleSentence: word.exampleSentence?.isNotEmpty == true
                ? word.exampleSentence
                : (dictInfo['example']?.isNotEmpty == true
                    ? dictInfo['example']
                    : word.exampleSentence),
          );
        }
        return word;
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取单词失败: id=$id', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 创建单词（只写入 words 表，用户数据通过 user_word_meta 管理）
  Future<int> createWord({
    required int deckId,
    required String term,
    String? phonetic,
    String? phoneticUs,
    required String definition,
    int source = 0,
    int? wordDifficulty,
  }) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final id = await db.insert(DatabaseConstants.tableWords, {
        DatabaseFields.deckId: deckId,
        DatabaseFields.term: term,
        DatabaseFields.phonetic: phonetic,
        DatabaseFields.phoneticUs: phoneticUs,
        DatabaseFields.definition: definition,
        DatabaseFields.source: source,
        DatabaseFields.wordDifficulty: wordDifficulty ?? 2,
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      });
      AppLogger.i('创建单词成功: id=$id, term=$term');
      return id;
    } catch (e, stackTrace) {
      AppLogger.e('创建单词失败: term=$term', error: e, stackTrace: stackTrace);
      return -1;
    }
  }

  /// 更新单词（只更新 words 表字段，用户数据通过 user_word_meta 管理）
  Future<bool> updateWord(int id, {
    String? term,
    String? phonetic,
    String? definition,
  }) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final updateData = <String, dynamic>{
        DatabaseFields.updateTime: now,
      };
      if (term != null) updateData[DatabaseFields.term] = term;
      if (phonetic != null) updateData[DatabaseFields.phonetic] = phonetic;
      if (definition != null) updateData[DatabaseFields.definition] = definition;

      final count = await db.update(
        DatabaseConstants.tableWords,
        updateData,
        where: '${DatabaseFields.id} = ? AND ${DatabaseFields.deletedAt} IS NULL',
        whereArgs: [id],
      );
      AppLogger.i('更新单词成功: id=$id');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('更新单词失败: id=$id', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 删除单词（假删除：标记 deleted_at，保留复习记录供恢复）
  Future<bool> deleteWord(int id) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final count = await db.update(
        DatabaseConstants.tableWords,
        {
          DatabaseFields.deletedAt: now,
          DatabaseFields.updateTime: now,
        },
        where: '${DatabaseFields.id} = ? AND ${DatabaseFields.deletedAt} IS NULL',
        whereArgs: [id],
      );
      AppLogger.i('假删除单词成功: id=$id');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('删除单词失败: id=$id', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 更新单词笔记（操作 user_word_meta 表，全局共享）
  Future<bool> updateNote(String term, String? note) async {
    try {
      final db = await _db;
      await _upsertUserWordMeta(db, term, note: note);
      AppLogger.i('更新笔记成功: term=$term');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('更新笔记失败: term=$term', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 切换单词标星状态（双写：user_word_meta + 收藏单词本）
  Future<bool> toggleStar(int wordId, bool isStarred) async {
    try {
      final db = await _db;
      final word = await getWordById(wordId);
      if (word == null) return false;

      // 1. 更新 user_word_meta
      await _upsertUserWordMeta(db, word.term, isStarred: isStarred);

      // 2. 同步到收藏单词本
      final deckRepo = DeckRepository();
      final favoriteDeck = await deckRepo.getFavoriteDeck();
      if (favoriteDeck != null) {
        if (isStarred) {
          final existing = await db.query(
            DatabaseConstants.tableWords,
            where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ? AND ${DatabaseFields.deletedAt} IS NULL',
            whereArgs: [favoriteDeck.id, word.term],
            limit: 1,
          );
          if (existing.isEmpty) {
            final now = DateTime.now().toIso8601String();
            await db.insert(DatabaseConstants.tableWords, {
              DatabaseFields.deckId: favoriteDeck.id,
              DatabaseFields.term: word.term,
              DatabaseFields.phonetic: word.phonetic,
              DatabaseFields.phoneticUs: word.phoneticUs,
              DatabaseFields.definition: word.definition,
              DatabaseFields.source: word.source,
              DatabaseFields.wordDifficulty: word.wordDifficulty,
              DatabaseFields.createTime: now,
              DatabaseFields.updateTime: now,
            });
            await deckRepo.updateWordCount(favoriteDeck.id);
          }
        } else {
          // 从收藏单词本中物理删除（收藏单词本是派生数据）
          await db.delete(
            DatabaseConstants.tableWords,
            where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ?',
            whereArgs: [favoriteDeck.id, word.term],
          );
          await deckRepo.updateWordCount(favoriteDeck.id);
        }
      }

      AppLogger.i('标星状态更新: wordId=$wordId, term=${word.term}, isStarred=$isStarred');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('标星失败: wordId=$wordId', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 从收藏单词本中删除单词，并同步取消标星状态
  Future<bool> removeFromFavoriteDeck(int favoriteDeckId, String term) async {
    try {
      final db = await _db;

      // 1. 从收藏单词本物理删除（派生数据）
      await db.delete(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ?',
        whereArgs: [favoriteDeckId, term],
      );

      // 2. 取消 user_word_meta 标星状态
      await _upsertUserWordMeta(db, term, isStarred: false);

      // 3. 更新收藏单词本计数
      final deckRepo = DeckRepository();
      await deckRepo.updateWordCount(favoriteDeckId);

      AppLogger.i('从收藏单词本移除: term=$term');
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('从收藏单词本移除失败: term=$term', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 获取单词本中的标星单词（通过 user_word_meta 全局标星状态）
  Future<List<WordModel>> getStarredWordsByDeckId(int deckId, {int? limit}) async {
    try {
      final db = await _db;
      final sql = '''
        SELECT w.*, m.note, m.tag, m.is_starred, m.difficulty,
               m.custom_example as example_sentence
        FROM ${DatabaseConstants.tableWords} w
        INNER JOIN ${DatabaseConstants.tableUserWordMeta} m ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE w.${DatabaseFields.deckId} = ? AND m.${DatabaseFields.isStarred} = 1 AND w.${DatabaseFields.deletedAt} IS NULL
        ORDER BY w.${DatabaseFields.updateTime} DESC
        ${limit != null ? 'LIMIT $limit' : ''}
      ''';
      final maps = await db.rawQuery(sql, [deckId]);
      return maps.map((map) => WordModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取标星单词失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 按 CEFR 等级范围获取单词本中的单词
  Future<List<WordModel>> getWordsByCefrRange(
    int deckId, {
    required int minCefr,
    required int maxCefr,
    int? limit,
  }) async {
    try {
      final db = await _db;
      final sql = '''
        SELECT w.*, m.note, m.tag, m.is_starred, m.difficulty,
               m.custom_example as example_sentence
        FROM ${DatabaseConstants.tableWords} w
        LEFT JOIN ${DatabaseConstants.tableUserWordMeta} m ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE w.${DatabaseFields.deckId} = ?
          AND w.${DatabaseFields.wordDifficulty} >= ?
          AND w.${DatabaseFields.wordDifficulty} <= ?
          AND w.${DatabaseFields.deletedAt} IS NULL
        ORDER BY w.${DatabaseFields.createTime}
        ${limit != null ? 'LIMIT $limit' : ''}
      ''';
      final maps = await db.rawQuery(sql, [deckId, minCefr, maxCefr]);
      return maps.map((map) => WordModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e(
        '获取分级单词失败: deckId=$deckId, cefr=$minCefr-$maxCefr',
        error: e,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  /// 搜索单词本中的单词
  Future<List<WordModel>> searchWordsInDeck(int deckId, String keyword, {int? limit}) async {
    try {
      final db = await _db;
      final sql = '''
        SELECT w.*, m.note, m.tag, m.is_starred, m.difficulty,
               m.custom_example as example_sentence
        FROM ${DatabaseConstants.tableWords} w
        LEFT JOIN ${DatabaseConstants.tableUserWordMeta} m ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE w.${DatabaseFields.deckId} = ? AND w.${DatabaseFields.term} LIKE ? AND w.${DatabaseFields.deletedAt} IS NULL
        ORDER BY w.${DatabaseFields.term}
        ${limit != null ? 'LIMIT $limit' : ''}
      ''';
      final maps = await db.rawQuery(sql, [deckId, '%$keyword%']);
      return maps.map((map) => WordModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('搜索单词失败: deckId=$deckId, keyword=$keyword', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 随机获取单词本中的单词
  Future<List<WordModel>> getRandomWordsByDeckId(int deckId, {int limit = 20}) async {
    try {
      final db = await _db;
      final sql = '''
        SELECT w.*, m.note, m.tag, m.is_starred, m.difficulty,
               m.custom_example as example_sentence
        FROM ${DatabaseConstants.tableWords} w
        LEFT JOIN ${DatabaseConstants.tableUserWordMeta} m ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE w.${DatabaseFields.deckId} = ? AND w.${DatabaseFields.deletedAt} IS NULL
        ORDER BY RANDOM()
        LIMIT $limit
      ''';
      final maps = await db.rawQuery(sql, [deckId]);
      return maps.map((map) => WordModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('随机获取单词失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取单词本下的单词总数（不含已删除）
  Future<int> getWordCountByDeckId(int deckId) async {
    try {
      final db = await _db;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ? AND ${DatabaseFields.deletedAt} IS NULL',
        [deckId],
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.e('获取单词总数失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 获取单词本下的星标单词数（通过 user_word_meta）
  Future<int> getStarredWordCountByDeckId(int deckId) async {
    try {
      final db = await _db;
      final result = await db.rawQuery('''
        SELECT COUNT(*) as count
        FROM ${DatabaseConstants.tableWords} w
        INNER JOIN ${DatabaseConstants.tableUserWordMeta} m ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE w.${DatabaseFields.deckId} = ? AND m.${DatabaseFields.isStarred} = 1 AND w.${DatabaseFields.deletedAt} IS NULL
      ''', [deckId]);
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.e('获取星标单词数失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 按单词 term 查找（不限制单词本，取第一个未删除的）
  Future<WordModel?> findWordByTerm(String term) async {
    try {
      final db = await _db;
      final maps = await db.rawQuery('''
        SELECT w.*, m.note, m.tag, m.is_starred, m.difficulty,
               m.custom_example as example_sentence
        FROM ${DatabaseConstants.tableWords} w
        LEFT JOIN ${DatabaseConstants.tableUserWordMeta} m ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE w.${DatabaseFields.term} = ? AND w.${DatabaseFields.deletedAt} IS NULL
        LIMIT 1
      ''', [term]);
      if (maps.isNotEmpty) {
        return WordModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('查找单词失败: term=$term', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  // ==================== user_word_meta 操作 ====================

  /// 更新用户全局单词数据（标签、难度等）
  Future<bool> updateUserWordMeta(
    String term, {
    String? note,
    String? tag,
    bool? isStarred,
    int? difficulty,
  }) async {
    try {
      final db = await _db;
      await _upsertUserWordMeta(db, term,
          note: note, tag: tag, isStarred: isStarred, difficulty: difficulty);
      return true;
    } catch (e, stackTrace) {
      AppLogger.e('更新用户单词数据失败: term=$term', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 获取用户全局单词数据
  Future<UserWordMetaModel?> getUserWordMetaByTerm(String term) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableUserWordMeta,
        where: '${DatabaseFields.term} = ?',
        whereArgs: [term],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return UserWordMetaModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取用户单词数据失败: term=$term', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// UPSERT user_word_meta：存在则更新指定字段，不存在则插入
  Future<void> _upsertUserWordMeta(
    Database db,
    String term, {
    String? note,
    String? tag,
    bool? isStarred,
    int? difficulty,
  }) async {
    final now = DateTime.now().toIso8601String();
    final existing = await db.query(
      DatabaseConstants.tableUserWordMeta,
      where: '${DatabaseFields.term} = ?',
      whereArgs: [term],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      // 更新
      final updateData = <String, dynamic>{
        DatabaseFields.updateTime: now,
      };
      if (note != null) updateData[DatabaseFields.note] = note;
      if (tag != null) updateData[DatabaseFields.tag] = tag;
      if (isStarred != null) updateData[DatabaseFields.isStarred] = isStarred ? 1 : 0;
      if (difficulty != null) updateData[DatabaseFields.difficulty] = difficulty;

      if (updateData.length > 1) {
        await db.update(
          DatabaseConstants.tableUserWordMeta,
          updateData,
          where: '${DatabaseFields.term} = ?',
          whereArgs: [term],
        );
      }
    } else {
      // 插入
      await db.insert(DatabaseConstants.tableUserWordMeta, {
        DatabaseFields.term: term,
        DatabaseFields.note: note,
        DatabaseFields.tag: tag,
        DatabaseFields.isStarred: isStarred != null ? (isStarred ? 1 : 0) : 0,
        DatabaseFields.difficulty: difficulty ?? 0,
        DatabaseFields.status: 0,
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      });
    }
  }

  /// 转义 LIKE 通配符，避免用户输入 % / _ 干扰匹配结果
  static String _escapeLike(String input) {
    return input
        .replaceAll('\\', '\\\\')
        .replaceAll('%', '\\%')
        .replaceAll('_', '\\_');
  }

  /// 全局搜索所有单词本中的单词
  ///
  /// 匹配范围：单词、释义、笔记、标签、自定义例句、词典例句；
  /// 同一单词出现在多个单词本时只返回一条（按 term 去重）。
  /// 排序：完全匹配 > 前缀匹配 > 其他，同级按字母序。
  Future<List<WordModel>> searchAllWords(
    String keyword, {
    int limit = 100,
  }) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return [];

    try {
      final db = await _db;
      final escaped = _escapeLike(trimmed.toLowerCase());
      final pattern = '%$escaped%';
      final prefix = '$escaped%';
      final sql = '''
        SELECT w.*, m.note, m.tag, m.is_starred, m.difficulty,
               m.custom_example as example_sentence
        FROM ${DatabaseConstants.tableWords} w
        LEFT JOIN ${DatabaseConstants.tableUserWordMeta} m
          ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE w.${DatabaseFields.deletedAt} IS NULL
          AND (
            LOWER(w.${DatabaseFields.term}) LIKE ? ESCAPE '\\'
            OR LOWER(w.${DatabaseFields.definition}) LIKE ? ESCAPE '\\'
            OR LOWER(IFNULL(m.${DatabaseFields.note}, '')) LIKE ? ESCAPE '\\'
            OR LOWER(IFNULL(m.${DatabaseFields.tag}, '')) LIKE ? ESCAPE '\\'
            OR LOWER(IFNULL(m.${DatabaseFields.customExample}, '')) LIKE ? ESCAPE '\\'
            OR LOWER(IFNULL(w.${DatabaseFields.exampleSentence}, '')) LIKE ? ESCAPE '\\'
          )
        GROUP BY w.${DatabaseFields.term}
        ORDER BY
          CASE
            WHEN LOWER(w.${DatabaseFields.term}) = ? THEN 0
            WHEN LOWER(w.${DatabaseFields.term}) LIKE ? ESCAPE '\\' THEN 1
            ELSE 2
          END,
          w.${DatabaseFields.term} COLLATE NOCASE
        LIMIT $limit
      ''';
      final args = <Object?>[
        pattern,
        pattern,
        pattern,
        pattern,
        pattern,
        pattern,
        escaped,
        prefix,
      ];
      final maps = await db.rawQuery(sql, args);
      return maps.map((map) => WordModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('全局搜索单词失败: keyword=$trimmed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取所有单词本中的标星单词（按 term 去重，最近标星的在前）
  Future<List<WordModel>> getAllStarredWords({int? limit}) async {
    try {
      final db = await _db;
      final sql = '''
        SELECT w.*, m.note, m.tag, m.is_starred, m.difficulty,
               m.custom_example as example_sentence
        FROM ${DatabaseConstants.tableWords} w
        INNER JOIN ${DatabaseConstants.tableUserWordMeta} m
          ON w.${DatabaseFields.term} = m.${DatabaseFields.term}
        WHERE m.${DatabaseFields.isStarred} = 1
          AND w.${DatabaseFields.deletedAt} IS NULL
        GROUP BY w.${DatabaseFields.term}
        ORDER BY m.${DatabaseFields.updateTime} DESC, w.${DatabaseFields.term} COLLATE NOCASE
        ${limit != null ? 'LIMIT $limit' : ''}
      ''';
      final maps = await db.rawQuery(sql);
      return maps.map((map) => WordModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取全部标星单词失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }
}
