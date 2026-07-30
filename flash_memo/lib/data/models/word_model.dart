/// 单词数据模型
class WordModel {
  final int id;
  final int deckId;
  final String term;
  final String? phonetic;
  final String? phoneticUs;
  final String definition;
  final String? exampleSentence;
  final int source; // 0=手动输入, 1=从词典导入
  final bool isStarred;
  final String? note;
  final String? tag;
  final int difficulty; // 0=未设置, 1=简单, 2=中等, 3=困难 (复习难度)
  final int wordDifficulty; // 1=A1, 2=A2, 3=B1, 4=B2, 5=C1, 6=C2 (单词本身CEFR等级)
  final String? definitionEasy;
  final String? definitionHard;
  final String? exampleEasy;
  final String? exampleHard;
  final String? createTime;
  final String? updateTime;

  WordModel({
    required this.id,
    required this.deckId,
    required this.term,
    this.phonetic,
    this.phoneticUs,
    required this.definition,
    this.exampleSentence,
    this.source = 0,
    this.isStarred = false,
    this.note,
    this.tag,
    this.difficulty = 0,
    this.wordDifficulty = 2,
    this.definitionEasy,
    this.definitionHard,
    this.exampleEasy,
    this.exampleHard,
    this.createTime,
    this.updateTime,
  });

  factory WordModel.fromMap(Map<String, dynamic> map) {
    return WordModel(
      id: map['id'] as int,
      deckId: map['deck_id'] as int,
      term: map['term'] as String,
      phonetic: map['phonetic'] as String?,
      phoneticUs: map['phonetic_us'] as String?,
      definition: map['definition'] as String,
      exampleSentence: map['example_sentence'] as String?,
      source: map['source'] as int? ?? 0,
      isStarred: (map['is_starred'] as int? ?? 0) == 1,
      note: map['note'] as String?,
      tag: map['tag'] as String?,
      difficulty: map['difficulty'] as int? ?? 0,
      wordDifficulty: map['word_difficulty'] as int? ?? 2,
      definitionEasy: map['definition_easy'] as String?,
      definitionHard: map['definition_hard'] as String?,
      exampleEasy: map['example_easy'] as String?,
      exampleHard: map['example_hard'] as String?,
      createTime: map['create_time'] as String?,
      updateTime: map['update_time'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'deck_id': deckId,
      'term': term,
      'phonetic': phonetic,
      'phonetic_us': phoneticUs,
      'definition': definition,
      'example_sentence': exampleSentence,
      'source': source,
      'is_starred': isStarred ? 1 : 0,
      'note': note,
      'tag': tag,
      'difficulty': difficulty,
      'word_difficulty': wordDifficulty,
      'definition_easy': definitionEasy,
      'definition_hard': definitionHard,
      'example_easy': exampleEasy,
      'example_hard': exampleHard,
      'create_time': createTime,
      'update_time': updateTime,
    };
  }

  WordModel copyWith({
    int? id,
    int? deckId,
    String? term,
    String? phonetic,
    String? phoneticUs,
    String? definition,
    String? exampleSentence,
    int? source,
    bool? isStarred,
    String? note,
    String? tag,
    int? difficulty,
    int? wordDifficulty,
    String? definitionEasy,
    String? definitionHard,
    String? exampleEasy,
    String? exampleHard,
    String? createTime,
    String? updateTime,
  }) {
    return WordModel(
      id: id ?? this.id,
      deckId: deckId ?? this.deckId,
      term: term ?? this.term,
      phonetic: phonetic ?? this.phonetic,
      phoneticUs: phoneticUs ?? this.phoneticUs,
      definition: definition ?? this.definition,
      exampleSentence: exampleSentence ?? this.exampleSentence,
      source: source ?? this.source,
      isStarred: isStarred ?? this.isStarred,
      note: note ?? this.note,
      tag: tag ?? this.tag,
      difficulty: difficulty ?? this.difficulty,
      wordDifficulty: wordDifficulty ?? this.wordDifficulty,
      definitionEasy: definitionEasy ?? this.definitionEasy,
      definitionHard: definitionHard ?? this.definitionHard,
      exampleEasy: exampleEasy ?? this.exampleEasy,
      exampleHard: exampleHard ?? this.exampleHard,
      createTime: createTime ?? this.createTime,
      updateTime: updateTime ?? this.updateTime,
    );
  }
}