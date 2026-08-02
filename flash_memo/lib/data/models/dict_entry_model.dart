/// 词典条目数据模型
/// 对应 dictionary.db 中的 dict 表
class DictEntryModel {
  final int id;
  final String word;
  final String? phonetic;
  final String? phoneticUs;
  final String? definition;
  final String? translation;
  final String? example;
  final int? frequency;
  final String? cefrLevel;
  final String? createTime;
  final String? updateTime;

  DictEntryModel({
    required this.id,
    required this.word,
    this.phonetic,
    this.phoneticUs,
    this.definition,
    this.translation,
    this.example,
    this.frequency,
    this.cefrLevel,
    this.createTime,
    this.updateTime,
  });

  factory DictEntryModel.fromMap(Map<String, dynamic> map) {
    return DictEntryModel(
      id: map['id'] as int,
      word: map['word'] as String,
      phonetic: map['phonetic'] as String?,
      phoneticUs: map['phonetic_us'] as String?,
      definition: map['definition'] as String?,
      translation: map['translation'] as String?,
      example: map['example'] as String?,
      frequency: map['frequency'] as int?,
      cefrLevel: map['cefr_level'] as String?,
      createTime: map['create_time'] as String?,
      updateTime: map['update_time'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'word': word,
      'phonetic': phonetic,
      'phonetic_us': phoneticUs,
      'definition': definition,
      'translation': translation,
      'example': example,
      'frequency': frequency,
      'cefr_level': cefrLevel,
      'create_time': createTime,
      'update_time': updateTime,
    };
  }
}
