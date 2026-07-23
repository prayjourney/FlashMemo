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
      createTime: createTime ?? this.createTime,
      updateTime: updateTime ?? this.updateTime,
    );
  }
}