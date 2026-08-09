/// 数据库表名常量
/// 集中管理数据库表名，避免硬编码
class DatabaseConstants {
  DatabaseConstants._();

  // app.db 表名
  static const String tableDecks = 'decks';
  static const String tableWords = 'words';
  static const String tableReviews = 'reviews';
  static const String tableStudyLogs = 'study_logs';
  static const String tableAchievements = 'achievements';
  static const String tableSettings = 'settings';
  static const String tableUserWordMeta = 'user_word_meta';

  // dictionary.db 表名
  static const String tableDict = 'dict';
}

/// 数据库字段名常量
class DatabaseFields {
  DatabaseFields._();

  // 通用字段
  static const String id = 'id';
  static const String createTime = 'create_time';
  static const String updateTime = 'update_time';

  // decks 表字段
  static const String name = 'name';
  static const String description = 'description';
  static const String color = 'color';
  static const String isDefault = 'is_default';
  static const String isSystem = 'is_system';
  static const String wordCount = 'word_count';
  static const String sortOrder = 'sort_order';

  // words 表字段
  static const String deckId = 'deck_id';
  static const String term = 'term';
  static const String phonetic = 'phonetic';
  static const String phoneticUs = 'phonetic_us';
  static const String definition = 'definition';
  static const String exampleSentence = 'example_sentence';
  static const String source = 'source';
  static const String isStarred = 'is_starred';
  static const String note = 'note';
  static const String tag = 'tag';
  static const String difficulty = 'difficulty';

  // words 表 CEFR 等级字段
  static const String wordDifficulty = 'word_difficulty';

  // reviews 表字段
  static const String wordId = 'word_id';
  static const String interval = 'interval';
  static const String repetitions = 'repetitions';
  static const String easeFactor = 'ease_factor';
  static const String nextReviewTime = 'next_review_time';
  static const String lastReviewTime = 'last_review_time';
  static const String status = 'status';

  // study_logs 表字段
  static const String studyDate = 'study_date';
  static const String wordsNew = 'words_new';
  static const String wordsReviewed = 'words_reviewed';
  static const String durationSeconds = 'duration_seconds';

  // achievements 表字段
  static const String achievementKey = 'achievement_key';
  static const String title = 'title';
  static const String icon = 'icon';
  static const String unlockedTime = 'unlocked_time';

  // settings 表字段
  static const String settingKey = 'setting_key';
  static const String settingValue = 'setting_value';
  static const String defaultValue = 'default_value';

  // dict 表字段
  static const String word = 'word';
  static const String translation = 'translation';
  static const String example = 'example';
  static const String frequency = 'frequency';

  // user_word_meta 表字段
  static const String customDefinition = 'custom_definition';
  static const String customExample = 'custom_example';
  static const String customPhonetic = 'custom_phonetic';
  static const String customPhoneticUs = 'custom_phonetic_us';

  // words 表假删除字段
  static const String deletedAt = 'deleted_at';
}
