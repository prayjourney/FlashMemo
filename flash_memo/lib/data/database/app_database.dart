import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/logger.dart';
import '../../data/repositories/dictionary_repository.dart';
import 'database_helper.dart';

/// 用户数据库管理类
/// 管理应用数据的创建、升级和基本操作
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static Database? _database;

  /// 获取数据库实例
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// 初始化数据库
  Future<Database> _initDatabase() async {
    final path = await DatabaseHelper.instance.getAppDatabasePath();

    AppLogger.i('初始化应用数据库: $path');

    return openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: _onOpen,
    );
  }

  /// 数据库创建回调
  /// 创建所有用户数据表并插入默认设置
  Future<void> _onCreate(Database db, int version) async {
    AppLogger.i('创建应用数据库表...');

    // 创建单词本表
    await db.execute('''
      CREATE TABLE ${DatabaseConstants.tableDecks} (
        ${DatabaseFields.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseFields.name} TEXT NOT NULL,
        ${DatabaseFields.description} TEXT,
        ${DatabaseFields.color} INTEGER DEFAULT 0,
        ${DatabaseFields.isDefault} INTEGER DEFAULT 0,
        ${DatabaseFields.isSystem} INTEGER DEFAULT 0,
        ${DatabaseFields.wordCount} INTEGER DEFAULT 0,
        ${DatabaseFields.sortOrder} INTEGER DEFAULT 100,
        ${DatabaseFields.createTime} TEXT,
        ${DatabaseFields.updateTime} TEXT
      )
    ''');

    // 创建用户单词表
    await db.execute('''
      CREATE TABLE ${DatabaseConstants.tableWords} (
        ${DatabaseFields.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseFields.deckId} INTEGER NOT NULL,
        ${DatabaseFields.term} TEXT NOT NULL,
        ${DatabaseFields.phonetic} TEXT,
        ${DatabaseFields.phoneticUs} TEXT,
        ${DatabaseFields.definition} TEXT NOT NULL,
        ${DatabaseFields.exampleSentence} TEXT,
        ${DatabaseFields.source} INTEGER DEFAULT 0,
        ${DatabaseFields.wordDifficulty} INTEGER DEFAULT 2,
        ${DatabaseFields.deletedAt} TEXT,
        ${DatabaseFields.createTime} TEXT,
        ${DatabaseFields.updateTime} TEXT,
        FOREIGN KEY (${DatabaseFields.deckId}) REFERENCES ${DatabaseConstants.tableDecks}(${DatabaseFields.id})
      )
    ''');

    // 创建用户全局单词数据表
    await db.execute('''
      CREATE TABLE ${DatabaseConstants.tableUserWordMeta} (
        ${DatabaseFields.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseFields.term} TEXT NOT NULL UNIQUE,
        ${DatabaseFields.note} TEXT,
        ${DatabaseFields.tag} TEXT,
        ${DatabaseFields.isStarred} INTEGER DEFAULT 0,
        ${DatabaseFields.customDefinition} TEXT,
        ${DatabaseFields.customExample} TEXT,
        ${DatabaseFields.customPhonetic} TEXT,
        ${DatabaseFields.customPhoneticUs} TEXT,
        ${DatabaseFields.difficulty} INTEGER DEFAULT 0,
        ${DatabaseFields.status} INTEGER DEFAULT 0,
        ${DatabaseFields.createTime} TEXT,
        ${DatabaseFields.updateTime} TEXT
      )
    ''');

    // 创建复习状态表
    await db.execute('''
      CREATE TABLE ${DatabaseConstants.tableReviews} (
        ${DatabaseFields.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseFields.wordId} INTEGER NOT NULL UNIQUE,
        ${DatabaseFields.interval} INTEGER DEFAULT 0,
        ${DatabaseFields.repetitions} INTEGER DEFAULT 0,
        ${DatabaseFields.easeFactor} REAL DEFAULT ${AppConstants.defaultEaseFactor},
        ${DatabaseFields.nextReviewTime} TEXT,
        ${DatabaseFields.lastReviewTime} TEXT,
        ${DatabaseFields.status} TEXT DEFAULT 'new',
        ${DatabaseFields.createTime} TEXT,
        ${DatabaseFields.updateTime} TEXT,
        FOREIGN KEY (${DatabaseFields.wordId}) REFERENCES ${DatabaseConstants.tableWords}(${DatabaseFields.id})
      )
    ''');

    // 创建学习日志表
    await db.execute('''
      CREATE TABLE ${DatabaseConstants.tableStudyLogs} (
        ${DatabaseFields.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseFields.studyDate} TEXT NOT NULL,
        ${DatabaseFields.deckId} INTEGER,
        ${DatabaseFields.wordsNew} INTEGER DEFAULT 0,
        ${DatabaseFields.wordsReviewed} INTEGER DEFAULT 0,
        ${DatabaseFields.durationSeconds} INTEGER DEFAULT 0,
        ${DatabaseFields.createTime} TEXT,
        ${DatabaseFields.updateTime} TEXT,
        FOREIGN KEY (${DatabaseFields.deckId}) REFERENCES ${DatabaseConstants.tableDecks}(${DatabaseFields.id})
      )
    ''');

    // 创建成就表
    await db.execute('''
      CREATE TABLE ${DatabaseConstants.tableAchievements} (
        ${DatabaseFields.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseFields.achievementKey} TEXT NOT NULL UNIQUE,
        ${DatabaseFields.title} TEXT NOT NULL,
        ${DatabaseFields.description} TEXT,
        ${DatabaseFields.icon} TEXT,
        ${DatabaseFields.unlockedTime} TEXT,
        ${DatabaseFields.createTime} TEXT,
        ${DatabaseFields.updateTime} TEXT
      )
    ''');

    // 创建设置表
    await db.execute('''
      CREATE TABLE ${DatabaseConstants.tableSettings} (
        ${DatabaseFields.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DatabaseFields.settingKey} TEXT NOT NULL UNIQUE,
        ${DatabaseFields.settingValue} TEXT,
        ${DatabaseFields.defaultValue} TEXT,
        ${DatabaseFields.description} TEXT,
        ${DatabaseFields.createTime} TEXT,
        ${DatabaseFields.updateTime} TEXT
      )
    ''');

    // 插入默认设置数据
    await _insertDefaultSettings(db);

    // 插入默认单词本
    final defaultDeckId = await _insertDefaultDeck(db);

    // 插入默认单词到默认单词本
    await _insertDefaultWords(db, defaultDeckId);

    // 插入收藏单词本
    await _insertFavoriteDeck(db);

    AppLogger.i('应用数据库表创建完成');
  }

  /// 数据库升级回调
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    AppLogger.i('数据库升级: $oldVersion -> $newVersion');
    if (oldVersion < 2) {
      // v1 -> v2: 添加 phonetic_us 字段到 words 表
      await db.execute(
        'ALTER TABLE ${DatabaseConstants.tableWords} ADD COLUMN ${DatabaseFields.phoneticUs} TEXT',
      );
      AppLogger.i('数据库升级: 已添加 phonetic_us 字段');
    }
    if (oldVersion < 3) {
      // v2 -> v3: 添加 is_starred 字段到 words 表
      await db.execute(
        'ALTER TABLE ${DatabaseConstants.tableWords} ADD COLUMN ${DatabaseFields.isStarred} INTEGER DEFAULT 0',
      );
      AppLogger.i('数据库升级: 已添加 is_starred 字段');
    }
    if (oldVersion < 4) {
      // v3 -> v4: 添加 note 字段到 words 表
      await db.execute(
        'ALTER TABLE ${DatabaseConstants.tableWords} ADD COLUMN ${DatabaseFields.note} TEXT',
      );
      AppLogger.i('数据库升级: 已添加 note 字段');
    }
    if (oldVersion < 5) {
      // v4 -> v5: 添加 tag 和 difficulty 字段到 words 表
      await db.execute(
        'ALTER TABLE ${DatabaseConstants.tableWords} ADD COLUMN ${DatabaseFields.tag} TEXT',
      );
      await db.execute(
        'ALTER TABLE ${DatabaseConstants.tableWords} ADD COLUMN ${DatabaseFields.difficulty} INTEGER DEFAULT 0',
      );
      AppLogger.i('数据库升级: 已添加 tag 和 difficulty 字段');
    }
    if (oldVersion < 6) {
      // v5 -> v6: 添加 CEFR 等级字段到 words 表
      await db.execute(
        'ALTER TABLE ${DatabaseConstants.tableWords} ADD COLUMN ${DatabaseFields.wordDifficulty} INTEGER DEFAULT 2',
      );
      AppLogger.i('数据库升级: 已添加 CEFR 等级字段');
    }
    if (oldVersion < 7) {
      // v6 -> v7: 清空默认单词本的旧单词，重新导入新格式数据
      final deckResult = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.isDefault} = ?',
        whereArgs: [1],
        limit: 1,
      );
      if (deckResult.isNotEmpty) {
        final deckId = deckResult.first[DatabaseFields.id] as int;

        // 删除默认单词本中所有旧单词对应的复习记录
        await db.execute(
          'DELETE FROM ${DatabaseConstants.tableReviews} WHERE ${DatabaseFields.wordId} IN (SELECT ${DatabaseFields.id} FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ?)',
          [deckId],
        );

        // 删除默认单词本中的所有旧单词
        await db.delete(
          DatabaseConstants.tableWords,
          where: '${DatabaseFields.deckId} = ?',
          whereArgs: [deckId],
        );

        AppLogger.i('数据库升级: 已清空默认单词本旧单词');

        // 重新导入新格式默认单词
        await _insertDefaultWords(db, deckId);

        // 更新默认单词本计数
        final countResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ?',
          [deckId],
        );
        final newCount = Sqflite.firstIntValue(countResult) ?? 0;
        await db.update(
          DatabaseConstants.tableDecks,
          {DatabaseFields.wordCount: newCount},
          where: '${DatabaseFields.id} = ?',
          whereArgs: [deckId],
        );

        AppLogger.i('数据库升级: 默认单词本已重新导入 $newCount 个单词');
      }
    }
    if (oldVersion < 8) {
      // v7 -> v8: 重新导入 Oxford 3000 词库
      final deckResult = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.isDefault} = ?',
        whereArgs: [1],
        limit: 1,
      );
      if (deckResult.isNotEmpty) {
        final deckId = deckResult.first[DatabaseFields.id] as int;

        // 删除默认单词本中所有旧单词对应的复习记录
        await db.execute(
          'DELETE FROM ${DatabaseConstants.tableReviews} WHERE ${DatabaseFields.wordId} IN (SELECT ${DatabaseFields.id} FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ?)',
          [deckId],
        );

        // 删除默认单词本中的所有旧单词
        await db.delete(
          DatabaseConstants.tableWords,
          where: '${DatabaseFields.deckId} = ?',
          whereArgs: [deckId],
        );

        AppLogger.i('数据库升级: 已清空默认单词本旧单词(v8)');

        // 重新导入 Oxford 3000 默认单词
        await _insertDefaultWords(db, deckId);

        // 更新默认单词本计数
        final countResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ?',
          [deckId],
        );
        final newCount = Sqflite.firstIntValue(countResult) ?? 0;
        await db.update(
          DatabaseConstants.tableDecks,
          {DatabaseFields.wordCount: newCount},
          where: '${DatabaseFields.id} = ?',
          whereArgs: [deckId],
        );

        AppLogger.i('数据库升级: 默认单词本已重新导入 $newCount 个单词(v8)');
      }
    }
    if (oldVersion < 9) {
      // v8 -> v9: 更新默认单词本中的例句字段，保留复习进度
      final deckResult = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.isDefault} = ?',
        whereArgs: [1],
        limit: 1,
      );
      if (deckResult.isNotEmpty) {
        final deckId = deckResult.first[DatabaseFields.id] as int;

        AppLogger.i('数据库升级: 开始更新默认单词本例句(v9)...');

        // 读取最新的 default_words.json
        final jsonString = await rootBundle.loadString('assets/data/default_words.json');
        final List<dynamic> words = jsonDecode(jsonString) as List<dynamic>;

        var updatedCount = 0;
        var insertedCount = 0;
        final now = DateTime.now().toIso8601String();

        await db.transaction((txn) async {
          final batch = txn.batch();

          for (final word in words) {
            final map = word as Map<String, dynamic>;
            final term = map['term'] as String;
            final exampleSentence = map['example_sentence'] as String?;

            // 先尝试更新已存在的单词
            final updateResult = await txn.update(
              DatabaseConstants.tableWords,
              {
                DatabaseFields.exampleSentence: exampleSentence,
                DatabaseFields.updateTime: now,
              },
              where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ?',
              whereArgs: [deckId, term],
            );

            if (updateResult > 0) {
              updatedCount++;
            } else {
              // 不存在则插入新单词
              batch.insert(DatabaseConstants.tableWords, {
                DatabaseFields.deckId: deckId,
                DatabaseFields.term: term,
                DatabaseFields.phonetic: map['phonetic'] as String?,
                DatabaseFields.phoneticUs: map['phonetic_us'] as String?,
                DatabaseFields.definition: map['definition'] as String,
                DatabaseFields.exampleSentence: exampleSentence,
                DatabaseFields.source: 1,
                DatabaseFields.isStarred: 0,
                DatabaseFields.note: map['note'] as String?,
                DatabaseFields.wordDifficulty: map['word_difficulty'] as int? ?? 2,
                DatabaseFields.createTime: now,
                DatabaseFields.updateTime: now,
              });
              insertedCount++;
            }
          }

          await batch.commit(noResult: true);
        });

        // 更新单词本计数
        final countResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ?',
          [deckId],
        );
        final newCount = Sqflite.firstIntValue(countResult) ?? 0;
        await db.update(
          DatabaseConstants.tableDecks,
          {DatabaseFields.wordCount: newCount},
          where: '${DatabaseFields.id} = ?',
          whereArgs: [deckId],
        );

        AppLogger.i('数据库升级: 例句更新完成(v9)，更新 $updatedCount 个，新增 $insertedCount 个，总计 $newCount 个单词');
      }
    }
    if (oldVersion < 10) {
      // v9 -> v10: 添加 is_system 字段到 decks 表，支持系统单词本
      await db.execute(
        'ALTER TABLE ${DatabaseConstants.tableDecks} ADD COLUMN ${DatabaseFields.isSystem} INTEGER DEFAULT 0',
      );
      // 将默认单词本标记为系统单词本
      await db.update(
        DatabaseConstants.tableDecks,
        {DatabaseFields.isSystem: 1},
        where: '${DatabaseFields.isDefault} = ?',
        whereArgs: [1],
      );
      AppLogger.i('数据库升级: 已添加 is_system 字段并标记默认单词本');
    }
    if (oldVersion < 11) {
      // v10 -> v11: 创建收藏单词本，并迁移已有星标单词
      final existing = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
        whereArgs: ['收藏', 1],
        limit: 1,
      );
      int favoriteDeckId;
      if (existing.isEmpty) {
        final now = DateTime.now().toIso8601String();
        favoriteDeckId = await db.insert(DatabaseConstants.tableDecks, {
          DatabaseFields.name: '收藏',
          DatabaseFields.description: '收藏的单词',
          DatabaseFields.color: 0,
          DatabaseFields.isDefault: 0,
          DatabaseFields.isSystem: 1,
          DatabaseFields.wordCount: 0,
          DatabaseFields.createTime: now,
          DatabaseFields.updateTime: now,
        });
        AppLogger.i('数据库升级: 收藏单词本创建完成: id=$favoriteDeckId');
      } else {
        favoriteDeckId = existing.first[DatabaseFields.id] as int;
      }

      // 迁移已有星标单词到收藏单词本
      final starredWords = await db.query(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.isStarred} = ?',
        whereArgs: [1],
      );

      var copiedCount = 0;
      for (final wordMap in starredWords) {
        final term = wordMap[DatabaseFields.term] as String;
        final checkResult = await db.query(
          DatabaseConstants.tableWords,
          where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ?',
          whereArgs: [favoriteDeckId, term],
          limit: 1,
        );
        if (checkResult.isEmpty) {
          await db.insert(DatabaseConstants.tableWords, {
            DatabaseFields.deckId: favoriteDeckId,
            DatabaseFields.term: term,
            DatabaseFields.phonetic: wordMap[DatabaseFields.phonetic],
            DatabaseFields.phoneticUs: wordMap[DatabaseFields.phoneticUs],
            DatabaseFields.definition: wordMap[DatabaseFields.definition],
            DatabaseFields.exampleSentence: wordMap[DatabaseFields.exampleSentence],
            DatabaseFields.source: wordMap[DatabaseFields.source],
            DatabaseFields.isStarred: 1,
            DatabaseFields.note: wordMap[DatabaseFields.note],
            DatabaseFields.tag: wordMap[DatabaseFields.tag],
            DatabaseFields.difficulty: wordMap[DatabaseFields.difficulty],
            DatabaseFields.wordDifficulty: wordMap[DatabaseFields.wordDifficulty],
            DatabaseFields.createTime: wordMap[DatabaseFields.createTime],
            DatabaseFields.updateTime: wordMap[DatabaseFields.updateTime],
          });
          copiedCount++;
        }
      }

      // 更新收藏单词本计数
      final countResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ?',
        [favoriteDeckId],
      );
      final newCount = Sqflite.firstIntValue(countResult) ?? 0;
      await db.update(
        DatabaseConstants.tableDecks,
        {DatabaseFields.wordCount: newCount},
        where: '${DatabaseFields.id} = ?',
        whereArgs: [favoriteDeckId],
      );

      AppLogger.i('数据库升级: 已迁移 $copiedCount 个星标单词到收藏单词本');
    }
    if (oldVersion < 12) {
      // v11 -> v12: 收藏单词本改名"我的收藏"
      await db.update(
        DatabaseConstants.tableDecks,
        {DatabaseFields.name: '我的收藏'},
        where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
        whereArgs: ['收藏', 1],
      );
      AppLogger.i('数据库升级: 收藏单词本已改名为我的收藏');
    }
    if (oldVersion < 13) {
      // v12 -> v13: 数据架构隔离改造
      // 目标：
      // 1. 创建 user_word_meta 表，全局存储用户数据（笔记/标签/收藏/复习难度）
      // 2. 将 words 表中的用户数据迁移到 user_word_meta
      // 3. 重建 words 表，去掉用户数据字段和例句字段，加 deleted_at
      AppLogger.i('数据库升级: 开始数据架构隔离改造(v13)...');

      await db.execute('PRAGMA foreign_keys = OFF');

      try {
        // 1. 创建 user_word_meta 表
        await db.execute('''
          CREATE TABLE ${DatabaseConstants.tableUserWordMeta} (
            ${DatabaseFields.id} INTEGER PRIMARY KEY AUTOINCREMENT,
            ${DatabaseFields.term} TEXT NOT NULL UNIQUE,
            ${DatabaseFields.note} TEXT,
            ${DatabaseFields.tag} TEXT,
            ${DatabaseFields.isStarred} INTEGER DEFAULT 0,
            ${DatabaseFields.customDefinition} TEXT,
            ${DatabaseFields.customExample} TEXT,
            ${DatabaseFields.customPhonetic} TEXT,
            ${DatabaseFields.customPhoneticUs} TEXT,
            ${DatabaseFields.difficulty} INTEGER DEFAULT 0,
            ${DatabaseFields.status} INTEGER DEFAULT 0,
            ${DatabaseFields.createTime} TEXT,
            ${DatabaseFields.updateTime} TEXT
          )
        ''');
        AppLogger.i('数据库升级: user_word_meta 表创建完成');

        // 2. 迁移 words 表中的用户数据到 user_word_meta
        final now = DateTime.now().toIso8601String();
        final migratedCount = await db.rawInsert('''
          INSERT OR IGNORE INTO ${DatabaseConstants.tableUserWordMeta} (
            ${DatabaseFields.term},
            ${DatabaseFields.note},
            ${DatabaseFields.tag},
            ${DatabaseFields.isStarred},
            ${DatabaseFields.difficulty},
            ${DatabaseFields.status},
            ${DatabaseFields.createTime},
            ${DatabaseFields.updateTime}
          )
          SELECT
            ${DatabaseFields.term},
            MAX(${DatabaseFields.note}) as ${DatabaseFields.note},
            MAX(${DatabaseFields.tag}) as ${DatabaseFields.tag},
            MAX(${DatabaseFields.isStarred}) as ${DatabaseFields.isStarred},
            MAX(${DatabaseFields.difficulty}) as ${DatabaseFields.difficulty},
            0 as ${DatabaseFields.status},
            ? as ${DatabaseFields.createTime},
            ? as ${DatabaseFields.updateTime}
          FROM ${DatabaseConstants.tableWords}
          GROUP BY ${DatabaseFields.term}
        ''', [now, now]);
        AppLogger.i('数据库升级: 已迁移 $migratedCount 条用户数据到 user_word_meta');

        // 3. 备份旧 words 表
        await db.execute(
          'ALTER TABLE ${DatabaseConstants.tableWords} RENAME TO words_old',
        );
        AppLogger.i('数据库升级: 旧 words 表已备份为 words_old');

        // 4. 创建新的 words 表
        await db.execute('''
          CREATE TABLE ${DatabaseConstants.tableWords} (
            ${DatabaseFields.id} INTEGER PRIMARY KEY AUTOINCREMENT,
            ${DatabaseFields.deckId} INTEGER NOT NULL,
            ${DatabaseFields.term} TEXT NOT NULL,
            ${DatabaseFields.phonetic} TEXT,
            ${DatabaseFields.phoneticUs} TEXT,
            ${DatabaseFields.definition} TEXT NOT NULL,
            ${DatabaseFields.source} INTEGER DEFAULT 0,
            ${DatabaseFields.wordDifficulty} INTEGER DEFAULT 2,
            ${DatabaseFields.deletedAt} TEXT,
            ${DatabaseFields.createTime} TEXT,
            ${DatabaseFields.updateTime} TEXT,
            FOREIGN KEY (${DatabaseFields.deckId}) REFERENCES ${DatabaseConstants.tableDecks}(${DatabaseFields.id})
          )
        ''');
        AppLogger.i('数据库升级: 新 words 表创建完成');

        // 5. 迁移数据到新 words 表（保留 id，丢弃用户数据字段和例句字段）
        final wordsCount = await db.rawInsert('''
          INSERT INTO ${DatabaseConstants.tableWords} (
            ${DatabaseFields.id},
            ${DatabaseFields.deckId},
            ${DatabaseFields.term},
            ${DatabaseFields.phonetic},
            ${DatabaseFields.phoneticUs},
            ${DatabaseFields.definition},
            ${DatabaseFields.source},
            ${DatabaseFields.wordDifficulty},
            ${DatabaseFields.deletedAt},
            ${DatabaseFields.createTime},
            ${DatabaseFields.updateTime}
          )
          SELECT
            ${DatabaseFields.id},
            ${DatabaseFields.deckId},
            ${DatabaseFields.term},
            ${DatabaseFields.phonetic},
            ${DatabaseFields.phoneticUs},
            ${DatabaseFields.definition},
            ${DatabaseFields.source},
            ${DatabaseFields.wordDifficulty},
            NULL as ${DatabaseFields.deletedAt},
            ${DatabaseFields.createTime},
            ${DatabaseFields.updateTime}
          FROM words_old
        ''');
        AppLogger.i('数据库升级: 已迁移 $wordsCount 条单词数据到新 words 表');

        // 6. 删除旧 words 表
        await db.execute('DROP TABLE words_old');
        AppLogger.i('数据库升级: 旧 words 表已删除');

        // 7. 更新各单词本计数
        final decks = await db.query(DatabaseConstants.tableDecks);
        for (final deck in decks) {
          final deckId = deck[DatabaseFields.id] as int;
          final countResult = await db.rawQuery(
            'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ? AND ${DatabaseFields.deletedAt} IS NULL',
            [deckId],
          );
          final newCount = Sqflite.firstIntValue(countResult) ?? 0;
          await db.update(
            DatabaseConstants.tableDecks,
            {DatabaseFields.wordCount: newCount},
            where: '${DatabaseFields.id} = ?',
            whereArgs: [deckId],
          );
        }
        AppLogger.i('数据库升级: 单词本计数已更新');
      } finally {
        await db.execute('PRAGMA foreign_keys = ON');
      }

      AppLogger.i('数据库升级: 数据架构隔离改造完成(v13)');
    }
    if (oldVersion < 14) {
      // v13 -> v14: 给 words 表添加 example_sentence 字段，并补全默认单词本例句
      await db.execute(
        'ALTER TABLE ${DatabaseConstants.tableWords} ADD COLUMN ${DatabaseFields.exampleSentence} TEXT',
      );
      AppLogger.i('数据库升级: 已添加 example_sentence 字段(v14)');

      // 补全默认单词本的例句
      final deckResult = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.isDefault} = ?',
        whereArgs: [1],
        limit: 1,
      );
      if (deckResult.isNotEmpty) {
        final deckId = deckResult.first[DatabaseFields.id] as int;

        final jsonString = await rootBundle.loadString('assets/data/default_words.json');
        final List<dynamic> words = jsonDecode(jsonString) as List<dynamic>;

        var updatedCount = 0;
        final now = DateTime.now().toIso8601String();

        for (final word in words) {
          final map = word as Map<String, dynamic>;
          final term = map['term'] as String;
          final exampleSentence = map['example_sentence'] as String?;

          final updateResult = await db.update(
            DatabaseConstants.tableWords,
            {
              DatabaseFields.exampleSentence: exampleSentence,
              DatabaseFields.updateTime: now,
            },
            where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ?',
            whereArgs: [deckId, term],
          );

          if (updateResult > 0) {
            updatedCount++;
          }
        }

        AppLogger.i('数据库升级: 默认单词本例句补全完成(v14)，更新 $updatedCount 个单词');
      }
    }
    if (oldVersion < 15) {
      // v14 -> v15: 给所有没有例句的单词从词典数据库补全例句
      AppLogger.i('数据库升级: 开始补全所有单词例句(v15)...');
      final words = await db.query(
        DatabaseConstants.tableWords,
        where: '${DatabaseFields.exampleSentence} IS NULL OR ${DatabaseFields.exampleSentence} = ?',
        whereArgs: [''],
      );

      final dictRepo = DictionaryRepository();
      var updatedCount = 0;
      for (final word in words) {
        final term = word[DatabaseFields.term] as String;
        final entry = await dictRepo.lookup(term);
        if (entry != null && entry.example != null && entry.example!.isNotEmpty) {
          await db.update(
            DatabaseConstants.tableWords,
            {DatabaseFields.exampleSentence: entry.example},
            where: '${DatabaseFields.id} = ?',
            whereArgs: [word[DatabaseFields.id]],
          );
          updatedCount++;
        }
      }

      AppLogger.i('数据库升级: 已补全 $updatedCount 个单词的例句(v15)');
    }
    if (oldVersion < 16) {
      // v15 -> v16: 清理 words 表中的 example_sentence 冗余数据
      // 例句改为查询时从 dict 表动态获取，words 表不再存储
      final result = await db.rawUpdate(
        'UPDATE ${DatabaseConstants.tableWords} SET ${DatabaseFields.exampleSentence} = NULL',
      );
      AppLogger.i('数据库升级: 已清理 $result 个单词的冗余例句数据(v16)，例句改为从 dict 表查询');
    }
    if (oldVersion < 17) {
      // v16 -> v17: 给 decks 表添加 sort_order 字段，支持单词本手动排序
      await db.execute(
        'ALTER TABLE ${DatabaseConstants.tableDecks} ADD COLUMN ${DatabaseFields.sortOrder} INTEGER DEFAULT 100',
      );
      AppLogger.i('数据库升级: 已添加 sort_order 字段(v17)');

      // 初始化系统单词本的 sort_order（固定顺序）
      await db.update(
        DatabaseConstants.tableDecks,
        {DatabaseFields.sortOrder: 0},
        where: '${DatabaseFields.isDefault} = ?',
        whereArgs: [1],
      );
      await db.update(
        DatabaseConstants.tableDecks,
        {DatabaseFields.sortOrder: 1},
        where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
        whereArgs: ['扩展单词本', 1],
      );
      await db.update(
        DatabaseConstants.tableDecks,
        {DatabaseFields.sortOrder: 2},
        where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
        whereArgs: ['我的收藏', 1],
      );

      // 初始化用户自建单词本的 sort_order：按创建时间排序，从 100 开始递增
      final userDecks = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.isSystem} = ? AND ${DatabaseFields.isDefault} = ?',
        whereArgs: [0, 0],
        orderBy: '${DatabaseFields.createTime} ASC',
      );
      for (var i = 0; i < userDecks.length; i++) {
        await db.update(
          DatabaseConstants.tableDecks,
          {DatabaseFields.sortOrder: 100 + i},
          where: '${DatabaseFields.id} = ?',
          whereArgs: [userDecks[i][DatabaseFields.id]],
        );
      }
      AppLogger.i('数据库升级: 已初始化 ${userDecks.length} 个自建单词本的排序(v17)');
    }
    if (oldVersion < 18) {
      // v17 -> v18: 收藏单词本改名"收藏单词本"，并更新描述
      await db.update(
        DatabaseConstants.tableDecks,
        {
          DatabaseFields.name: '收藏单词本',
          DatabaseFields.description: '从词典或单词详情页收藏的单词',
        },
        where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
        whereArgs: ['我的收藏', 1],
      );
      AppLogger.i('数据库升级: 收藏单词本已改名为收藏单词本(v18)');
    }
    if (oldVersion < 19) {
      // v18 -> v19: 增量更新默认单词本，补充词组并刷新单词数据，保留复习进度
      final deckResult = await db.query(
        DatabaseConstants.tableDecks,
        where: '${DatabaseFields.isDefault} = ?',
        whereArgs: [1],
        limit: 1,
      );
      if (deckResult.isNotEmpty) {
        final deckId = deckResult.first[DatabaseFields.id] as int;

        AppLogger.i('数据库升级: 开始增量更新默认单词本(v19)...');

        final jsonString = await rootBundle.loadString('assets/data/default_words.json');
        final List<dynamic> words = jsonDecode(jsonString) as List<dynamic>;

        var updatedCount = 0;
        var insertedCount = 0;
        final now = DateTime.now().toIso8601String();

        await db.transaction((txn) async {
          final batch = txn.batch();

          for (final word in words) {
            final map = word as Map<String, dynamic>;
            final term = map['term'] as String;

            final updateResult = await txn.update(
              DatabaseConstants.tableWords,
              {
                DatabaseFields.phonetic: map['phonetic'] as String?,
                DatabaseFields.phoneticUs: map['phonetic_us'] as String?,
                DatabaseFields.definition: map['definition'] as String,
                DatabaseFields.exampleSentence: map['example_sentence'] as String?,
                DatabaseFields.wordDifficulty: map['word_difficulty'] as int? ?? 2,
                DatabaseFields.updateTime: now,
              },
              where: '${DatabaseFields.deckId} = ? AND ${DatabaseFields.term} = ?',
              whereArgs: [deckId, term],
            );

            if (updateResult > 0) {
              updatedCount++;
            } else {
              batch.insert(DatabaseConstants.tableWords, {
                DatabaseFields.deckId: deckId,
                DatabaseFields.term: term,
                DatabaseFields.phonetic: map['phonetic'] as String?,
                DatabaseFields.phoneticUs: map['phonetic_us'] as String?,
                DatabaseFields.definition: map['definition'] as String,
                DatabaseFields.exampleSentence: map['example_sentence'] as String?,
                DatabaseFields.source: 1,
                DatabaseFields.wordDifficulty: map['word_difficulty'] as int? ?? 2,
                DatabaseFields.createTime: now,
                DatabaseFields.updateTime: now,
              });
              insertedCount++;
            }
          }

          await batch.commit(noResult: true);
        });

        final countResult = await db.rawQuery(
          'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableWords} WHERE ${DatabaseFields.deckId} = ?',
          [deckId],
        );
        final newCount = Sqflite.firstIntValue(countResult) ?? 0;
        await db.update(
          DatabaseConstants.tableDecks,
          {DatabaseFields.wordCount: newCount},
          where: '${DatabaseFields.id} = ?',
          whereArgs: [deckId],
        );

        AppLogger.i('数据库升级: 默认单词本增量更新完成(v19)，更新 $updatedCount 个，新增 $insertedCount 个，总计 $newCount 个');
      }
    }
  }

  /// 数据库打开回调
  /// 确保默认单词本始终存在且包含默认单词
  /// （适用于数据库已存在但默认单词本被删除或单词数为0的情况）
  Future<void> _onOpen(Database db) async {
    final result = await db.query(
      DatabaseConstants.tableDecks,
      where: '${DatabaseFields.isDefault} = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (result.isEmpty) {
      // 默认单词本不存在，创建并加载单词
      AppLogger.i('默认单词本不存在，自动创建...');
      final defaultDeckId = await _insertDefaultDeck(db);
      await _insertDefaultWords(db, defaultDeckId);
    } else {
      // 默认单词本存在，检查是否已加载单词
      final deckId = result.first[DatabaseFields.id] as int;
      final wordCount = result.first[DatabaseFields.wordCount] as int? ?? 0;
      if (wordCount == 0) {
        AppLogger.i('默认单词本存在但单词数为0，补充加载默认单词...');
        await _insertDefaultWords(db, deckId);
      }
    }

    // 确保收藏单词本存在
    await _ensureFavoriteDeck(db);

    // 确保扩展单词本系统单词本存在
    await _ensureExpansionDeck(db);

    // 补全缺失的美音音标
    await _syncMissingPhoneticUs(db);
  }

  /// 补全 words 表中缺失的 phonetic_us
  Future<void> _syncMissingPhoneticUs(Database db) async {
    try {
      final wordsWithoutUs = await db.rawQuery('''
        SELECT ${DatabaseFields.id}, ${DatabaseFields.term}, ${DatabaseFields.phonetic}
        FROM ${DatabaseConstants.tableWords}
        WHERE (${DatabaseFields.phoneticUs} IS NULL OR ${DatabaseFields.phoneticUs} = '')
        AND ${DatabaseFields.phonetic} IS NOT NULL
        AND ${DatabaseFields.phonetic} != ''
      ''');

      if (wordsWithoutUs.isEmpty) return;

      AppLogger.i('发现 ${wordsWithoutUs.length} 个单词缺少美音音标，开始补全...');

      final dictDbPath = await DatabaseHelper.instance.getDictionaryDatabasePath();
      final dictDb = await openDatabase(dictDbPath, readOnly: true);

      int updatedCount = 0;
      for (final wordMap in wordsWithoutUs) {
        final wordId = wordMap[DatabaseFields.id] as int;
        final term = wordMap[DatabaseFields.term] as String;

        final dictResult = await dictDb.query(
          'dict',
          columns: ['phonetic_us'],
          where: 'word = ?',
          whereArgs: [term],
          limit: 1,
        );

        if (dictResult.isNotEmpty) {
          final phoneticUs = dictResult.first['phonetic_us'] as String?;
          if (phoneticUs != null && phoneticUs.isNotEmpty) {
            await db.update(
              DatabaseConstants.tableWords,
              {DatabaseFields.phoneticUs: phoneticUs},
              where: '${DatabaseFields.id} = ?',
              whereArgs: [wordId],
            );
            updatedCount++;
          }
        }
      }

      await dictDb.close();
      AppLogger.i('美音音标补全完成：$updatedCount / ${wordsWithoutUs.length}');
    } catch (e, stackTrace) {
      AppLogger.e('补全美音音标失败', error: e, stackTrace: stackTrace);
    }
  }

  /// 确保扩展单词本系统单词本存在
  Future<void> _ensureExpansionDeck(Database db) async {
    // 兼容旧数据：将名称"扩展词库"更新为"扩展单词本"
    await db.update(
      DatabaseConstants.tableDecks,
      {DatabaseFields.name: '扩展单词本'},
      where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
      whereArgs: ['扩展词库', 1],
    );

    final result = await db.query(
      DatabaseConstants.tableDecks,
      where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
      whereArgs: ['扩展单词本', 1],
      limit: 1,
    );
    if (result.isEmpty) {
      final now = DateTime.now().toIso8601String();
      final id = await db.insert(DatabaseConstants.tableDecks, {
        DatabaseFields.name: '扩展单词本',
        DatabaseFields.description: '从内置词典自动导入的扩展词汇',
        DatabaseFields.color: 1,
        DatabaseFields.isDefault: 0,
        DatabaseFields.isSystem: 1,
        DatabaseFields.wordCount: 0,
        DatabaseFields.sortOrder: 1,
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      });
      AppLogger.i('扩展单词本系统单词本创建完成: id=$id');
    }
  }

  /// 插入收藏单词本
  Future<int> _insertFavoriteDeck(Database db) async {
    final now = DateTime.now().toIso8601String();
    final id = await db.insert(DatabaseConstants.tableDecks, {
      DatabaseFields.name: '收藏单词本',
      DatabaseFields.description: '从词典或单词详情页收藏的单词',
      DatabaseFields.color: 0,
      DatabaseFields.isDefault: 0,
      DatabaseFields.isSystem: 1,
      DatabaseFields.wordCount: 0,
      DatabaseFields.sortOrder: 2,
      DatabaseFields.createTime: now,
      DatabaseFields.updateTime: now,
    });
    AppLogger.i('收藏单词本创建完成: id=$id');
    return id;
  }

  /// 确保收藏单词本存在
  Future<void> _ensureFavoriteDeck(Database db) async {
    // 兼容旧数据：将名称"收藏"或"我的收藏"更新为"收藏单词本"
    await db.update(
      DatabaseConstants.tableDecks,
      {
        DatabaseFields.name: '收藏单词本',
        DatabaseFields.description: '从词典或单词详情页收藏的单词',
      },
      where: '${DatabaseFields.name} IN (?, ?) AND ${DatabaseFields.isSystem} = ?',
      whereArgs: ['收藏', '我的收藏', 1],
    );

    final result = await db.query(
      DatabaseConstants.tableDecks,
      where: '${DatabaseFields.name} = ? AND ${DatabaseFields.isSystem} = ?',
      whereArgs: ['收藏单词本', 1],
      limit: 1,
    );
    if (result.isEmpty) {
      await _insertFavoriteDeck(db);
    }
  }

  /// 插入默认设置数据
  Future<void> _insertDefaultSettings(Database db) async {
    final now = DateTime.now().toIso8601String();

    final defaultSettings = [
      {
        DatabaseFields.settingKey: 'theme_mode',
        DatabaseFields.settingValue: 'system',
        DatabaseFields.defaultValue: 'system',
        DatabaseFields.description: '主题模式：light/dark/system',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      },
      {
        DatabaseFields.settingKey: 'accent_color',
        DatabaseFields.settingValue: 'blue',
        DatabaseFields.defaultValue: 'blue',
        DatabaseFields.description: '强调色',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      },
      {
        DatabaseFields.settingKey: 'animation_style',
        DatabaseFields.settingValue: 'basic',
        DatabaseFields.defaultValue: 'basic',
        DatabaseFields.description: '动画风格：basic基础/fancy华丽',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      },
      {
        DatabaseFields.settingKey: 'daily_new_words',
        DatabaseFields.settingValue: '${AppConstants.defaultDailyNewWords}',
        DatabaseFields.defaultValue: '${AppConstants.defaultDailyNewWords}',
        DatabaseFields.description: '每日新词目标',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      },
      {
        DatabaseFields.settingKey: 'daily_review_limit',
        DatabaseFields.settingValue: '${AppConstants.defaultDailyReviewLimit}',
        DatabaseFields.defaultValue: '${AppConstants.defaultDailyReviewLimit}',
        DatabaseFields.description: '每日复习上限',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      },
      {
        DatabaseFields.settingKey: 'word_difficulty_level',
        DatabaseFields.settingValue: '1',
        DatabaseFields.defaultValue: '1',
        DatabaseFields.description: '单词难度：1=初级(A1-A2), 2=中级(B1-B2), 3=高级(C1-C2)',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      },
      {
        DatabaseFields.settingKey: 'notification_time',
        DatabaseFields.settingValue: AppConstants.defaultNotificationTime,
        DatabaseFields.defaultValue: AppConstants.defaultNotificationTime,
        DatabaseFields.description: '每日提醒时间',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      },
      {
        DatabaseFields.settingKey: 'notification_enabled',
        DatabaseFields.settingValue: '1',
        DatabaseFields.defaultValue: '1',
        DatabaseFields.description: '是否开启通知：0/1',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      },
      {
        DatabaseFields.settingKey: 'tts_voice',
        DatabaseFields.settingValue: 'both',
        DatabaseFields.defaultValue: 'both',
        DatabaseFields.description: 'TTS语音：uk英式/us美式/both同时显示',
        DatabaseFields.createTime: now,
        DatabaseFields.updateTime: now,
      },
    ];

    for (final setting in defaultSettings) {
      await db.insert(DatabaseConstants.tableSettings, setting);
    }

    AppLogger.i('默认设置数据插入完成');
  }

  /// 插入默认单词本
  /// 返回插入的单词本 ID
  Future<int> _insertDefaultDeck(Database db) async {
    final now = DateTime.now().toIso8601String();

    final id = await db.insert(DatabaseConstants.tableDecks, {
      DatabaseFields.name: '默认单词本',
      DatabaseFields.description: '系统自动创建的默认单词本',
      DatabaseFields.color: 0,
      DatabaseFields.isDefault: 1,
      DatabaseFields.isSystem: 1,
      DatabaseFields.wordCount: 0,
      DatabaseFields.sortOrder: 0,
      DatabaseFields.createTime: now,
      DatabaseFields.updateTime: now,
    });

    AppLogger.i('默认单词本创建完成: id=$id');
    return id;
  }

  /// 从 assets/data/default_words.json 读取默认单词并插入到指定单词本
  /// 使用批量事务插入，支持大词库导入不卡死
  Future<void> _insertDefaultWords(Database db, int deckId) async {
    try {
      AppLogger.i('开始加载默认单词数据...');
      final jsonString = await rootBundle.loadString('assets/data/default_words.json');
      final List<dynamic> words = jsonDecode(jsonString) as List<dynamic>;

      final now = DateTime.now().toIso8601String();
      var insertedCount = 0;

      await db.transaction((txn) async {
        final batch = txn.batch();

        for (final word in words) {
          final map = word as Map<String, dynamic>;
          batch.insert(DatabaseConstants.tableWords, {
            DatabaseFields.deckId: deckId,
            DatabaseFields.term: map['term'] as String,
            DatabaseFields.phonetic: map['phonetic'] as String?,
            DatabaseFields.phoneticUs: map['phonetic_us'] as String?,
            DatabaseFields.definition: map['definition'] as String,
            DatabaseFields.exampleSentence: map['example_sentence'] as String?,
            DatabaseFields.source: 1, // 1=从词典/数据文件导入
            DatabaseFields.wordDifficulty: map['word_difficulty'] as int? ?? 2,
            DatabaseFields.createTime: now,
            DatabaseFields.updateTime: now,
          });
          insertedCount++;
        }

        await batch.commit(noResult: true);
      });

      // 更新默认单词本的单词数量
      await db.update(
        DatabaseConstants.tableDecks,
        {DatabaseFields.wordCount: insertedCount},
        where: '${DatabaseFields.id} = ?',
        whereArgs: [deckId],
      );

      AppLogger.i('默认单词插入完成: 共 $insertedCount 个单词');
    } catch (e, stackTrace) {
      AppLogger.e('加载默认单词数据失败', error: e, stackTrace: stackTrace);
    }
  }

  /// 关闭数据库
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      AppLogger.i('应用数据库已关闭');
    }
  }
}
