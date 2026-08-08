/// 用户全局单词数据模型
/// 按 term 全局存储，跨单词本共享
class UserWordMetaModel {
  final int? id;
  final String term;
  final String? note;
  final String? tag;
  final bool isStarred;
  final String? customDefinition;
  final String? customExample;
  final String? customPhonetic;
  final String? customPhoneticUs;
  final int difficulty; // 0=未设置, 1=简单, 2=中等, 3=困难 (复习难度)
  final int status; // 预留状态字段
  final String? createTime;
  final String? updateTime;

  UserWordMetaModel({
    this.id,
    required this.term,
    this.note,
    this.tag,
    this.isStarred = false,
    this.customDefinition,
    this.customExample,
    this.customPhonetic,
    this.customPhoneticUs,
    this.difficulty = 0,
    this.status = 0,
    this.createTime,
    this.updateTime,
  });

  factory UserWordMetaModel.fromMap(Map<String, dynamic> map) {
    return UserWordMetaModel(
      id: map['id'] as int?,
      term: map['term'] as String,
      note: map['note'] as String?,
      tag: map['tag'] as String?,
      isStarred: (map['is_starred'] as int? ?? 0) == 1,
      customDefinition: map['custom_definition'] as String?,
      customExample: map['custom_example'] as String?,
      customPhonetic: map['custom_phonetic'] as String?,
      customPhoneticUs: map['custom_phonetic_us'] as String?,
      difficulty: map['difficulty'] as int? ?? 0,
      status: map['status'] as int? ?? 0,
      createTime: map['create_time'] as String?,
      updateTime: map['update_time'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'term': term,
      'note': note,
      'tag': tag,
      'is_starred': isStarred ? 1 : 0,
      'custom_definition': customDefinition,
      'custom_example': customExample,
      'custom_phonetic': customPhonetic,
      'custom_phonetic_us': customPhoneticUs,
      'difficulty': difficulty,
      'status': status,
      'create_time': createTime,
      'update_time': updateTime,
    };
  }

  UserWordMetaModel copyWith({
    int? id,
    String? term,
    String? note,
    String? tag,
    bool? isStarred,
    String? customDefinition,
    String? customExample,
    String? customPhonetic,
    String? customPhoneticUs,
    int? difficulty,
    int? status,
    String? createTime,
    String? updateTime,
  }) {
    return UserWordMetaModel(
      id: id ?? this.id,
      term: term ?? this.term,
      note: note ?? this.note,
      tag: tag ?? this.tag,
      isStarred: isStarred ?? this.isStarred,
      customDefinition: customDefinition ?? this.customDefinition,
      customExample: customExample ?? this.customExample,
      customPhonetic: customPhonetic ?? this.customPhonetic,
      customPhoneticUs: customPhoneticUs ?? this.customPhoneticUs,
      difficulty: difficulty ?? this.difficulty,
      status: status ?? this.status,
      createTime: createTime ?? this.createTime,
      updateTime: updateTime ?? this.updateTime,
    );
  }
}
