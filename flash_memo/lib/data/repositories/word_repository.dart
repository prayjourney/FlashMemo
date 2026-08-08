import 'package:sqflite/sqflite.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/logger.dart';
import '../database/app_database.dart';
import '../models/word_model.dart';
import 'deck_repository.dart';

/// 单词数据仓库
/// 封装单词的 CRUD 操作
class WordRepository {
  final AppDatabase _appDatabase = AppDatabase.instance;

  Future<Database> get _db async => _appDatabase.database;

  /// 获取单词本下的所有单词
  Future<List<WordModel>> getWordsByDeckId(int deckId, {int? limit}) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.deckId} = ?',
        whereArgs: [deckId],
        orderBy: '${DatabaseFields.createTime} DESC',
        limit: limit,
      );
      return maps.map((map) => WordModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取单词列表失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 根据 ID 获取单词
  Future<WordModel?> getWordById(int id) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return WordModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('获取单词失败: id=$id', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 创建单词
  Future<int> createWord({
    required int deckId,
    required String term,
    String? phonetic,
    String? phoneticUs,
    required String definition,
    String? exampleSentence,
    int source = 0,
    String? tag,
    int difficulty = 0,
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
        DatabaseFields.exampleSentence: exampleSentence,
        DatabaseFields.source: source,
        DatabaseFields.tag: tag,
        DatabaseFields.difficulty: difficulty,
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

  /// 更新单词
  Future<bool> updateWord(int id, {
    String? term,
    String? phonetic,
    String? definition,
    String? exampleSentence,
    String? tag,
    int? difficulty,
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
      if (exampleSentence != null) {
        updateData[DatabaseFields.exampleSentence] = exampleSentence;
      }
      if (tag != null) updateData[DatabaseFields.tag] = tag;
      if (difficulty != null) updateData[DatabaseFields.difficulty] = difficulty;

      final count = await db.update(
        DatabaseConstants.tableWords,
        updateData,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
      );
      AppLogger.i('更新单词成功: id=$id');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('更新单词失败: id=$id', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 删除单词
  Future<bool> deleteWord(int id) async {
    try {
      final db = await _db;
      // 先删除关联的复习记录
      await db.delete(
        DatabaseConstants.tableReviews,
        where: '${DatabaseFields.wordId} = ?',
        whereArgs: [id],
      );
      // 删除单词
      final count = await db.delete(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.id} = ?',
        whereArgs: [id],
      );
      AppLogger.i('删除单词成功: id=$id');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('删除单词失败: id=$id', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 更新单词笔记
  Future<bool> updateNote(int wordId, String? note) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final count = await db.update(
        DatabaseConstants.tableWords,
        {
          DatabaseFields.note: note,
          DatabaseFields.updateTime: now,
        },
        where: '${DatabaseFields.id} = ?',
        whereArgs: [wordId],
      );
      AppLogger.i('更新笔记成功: wordId=$wordId');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('更新笔记失败: wordId=$wordId', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 切换单词标星状态
  /// 标星时自动复制到收藏单词本，取消时自动从收藏单词本移除
  Future<bool> toggleStar(int wordId, bool isStarred) async {
    try {
      final db = await _db;
      final now = DateTime.now().toIso8601String();
      final count = await db.update(
        DatabaseConstants.tableWords,
        {
          DatabaseFields.isStarred: isStarred ? 1 : 0,
          DatabaseFields.updateTime: now,
        },
        where: '${DatabaseFields.id} = ?',
        whereArgs: [wordId],
      );

      // 同步到收藏单词本
      final word = await getWordById(wordId);
      if (word != null) {
        final deckRepo = DeckRepository();
        final favoriteDeck = await deckRepo.getFavoriteDeck();
        if (favoriteDeck != null) {
          if (isStarred) {
            // 检查收藏单词本中是否已有该单词
            final existing = await db.query(
              DatabaseConstants.tableWords,
              where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ?',
              whereArgs: [favoriteDeck.id, word.term],
              limit: 1,
            );
            if (existing.isEmpty) {
              await db.insert(DatabaseConstants.tableWords, {
                DatabaseFields.deckId: favoriteDeck.id,
                DatabaseFields.term: word.term,
                DatabaseFields.phonetic: word.phonetic,
                DatabaseFields.phoneticUs: word.phoneticUs,
                DatabaseFields.definition: word.definition,
                DatabaseFields.exampleSentence: word.exampleSentence,
                DatabaseFields.source: word.source,
                DatabaseFields.isStarred: 1,
                DatabaseFields.note: word.note,
                DatabaseFields.tag: word.tag,
                DatabaseFields.difficulty: word.difficulty,
                DatabaseFields.wordDifficulty: word.wordDifficulty,
                DatabaseFields.createTime: now,
                DatabaseFields.updateTime: now,
              });
              await deckRepo.updateWordCount(favoriteDeck.id);
            }
          } else {
            // 从收藏单词本中删除
            await db.delete(
              DatabaseConstants.tableWords,
              where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ?',
              whereArgs: [favoriteDeck.id, word.term],
            );
            await deckRepo.updateWordCount(favoriteDeck.id);
          }
        }
      }

      AppLogger.i('标星状态更新: wordId=$wordId, isStarred=$isStarred');
      return count > 0;
    } catch (e, stackTrace) {
      AppLogger.e('标星失败: wordId=$wordId', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 从收藏单词本中删除单词，并同步取消原单词的标星状态
  Future<bool> removeFromFavoriteDeck(int favoriteDeckId, String term) async {
    try {
      final db = await _db;

      // 1. 从收藏单词本删除
      await db.delete(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ?',
        whereArgs: [favoriteDeckId, term],
      );

      // 2. 取消原单词的标星状态
      final now = DateTime.now().toIso8601String();
      await db.update(
        DatabaseConstants.tableWords,
        {
          DatabaseFields.isStarred: 0,
          DatabaseFields.updateTime: now,
        },
        where: '${DatabaseFields.term} = ? AND ${DatabaseFields.isStarred} = ?',
        whereArgs: [term, 1],
      );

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

  /// 获取单词本中的标星单词
  Future<List<WordModel>> getStarredWordsByDeckId(int deckId, {int? limit}) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.isStarred} = ?',
        whereArgs: [deckId, 1],
        orderBy: '${DatabaseFields.updateTime} DESC',
        limit: limit,
      );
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
      final maps = await db.query(
        DatabaseConstants.tableWords,
        where:
            '${DatabaseFields.deckId} = ? AND ${DatabaseFields.wordDifficulty} >= ? AND ${DatabaseFields.wordDifficulty} <= ?',
        whereArgs: [deckId, minCefr, maxCefr],
        orderBy: DatabaseFields.createTime,
        limit: limit,
      );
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
      final maps = await db.query(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} LIKE ?',
        whereArgs: [deckId, '%$keyword%'],
        orderBy: DatabaseFields.term,
        limit: limit,
      );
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
      final maps = await db.query(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.deckId} = ?',
        whereArgs: [deckId],
        orderBy: 'RANDOM()',
        limit: limit,
      );
      return maps.map((map) => WordModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('随机获取单词失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取单词本下的单词总数
  Future<int> getWordCountByDeckId(int deckId) async {
    try {
      final db = await _db;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ?',
        [deckId],
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.e('获取单词总数失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 获取单词本下的星标单词数
  Future<int> getStarredWordCountByDeckId(int deckId) async {
    try {
      final db = await _db;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ? AND ${DatabaseFields.isStarred} = 1',
        [deckId],
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.e('获取星标单词数失败: deckId=$deckId', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// 按单词term查找（不限制单词本）
  Future<WordModel?> findWordByTerm(String term) async {
    try {
      final db = await _db;
      final maps = await db.query(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.term} = ?',
        whereArgs: [term],
        limit: 1,
      );
      if (maps.isNotEmpty) {
        return WordModel.fromMap(maps.first);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('查找单词失败: term=$term', error: e, stackTrace: stackTrace);
      return null;
    }
  }
}
