/// 单词本数据模型
class DeckModel {
  final int id;
  final String name;
  final String? description;
  final int color;
  final bool isDefault;
  final bool isSystem;
  final int wordCount;
  final int sortOrder;
  final String? createTime;
  final String? updateTime;

  DeckModel({
    required this.id,
    required this.name,
    this.description,
    this.color = 0,
    this.isDefault = false,
    this.isSystem = false,
    this.wordCount = 0,
    this.sortOrder = 100,
    this.createTime,
    this.updateTime,
  });

  /// 从数据库 Map 转换
  factory DeckModel.fromMap(Map<String, dynamic> map) {
    return DeckModel(
      id: map['id'] as int,
      name: map['name'] as String,
      description: map['description'] as String?,
      color: map['color'] as int? ?? 0,
      isDefault: (map['is_default'] as int? ?? 0) == 1,
      isSystem: (map['is_system'] as int? ?? 0) == 1,
      wordCount: map['word_count'] as int? ?? 0,
      sortOrder: map['sort_order'] as int? ?? 100,
      createTime: map['create_time'] as String?,
      updateTime: map['update_time'] as String?,
    );
  }

  /// 转换为数据库 Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'color': color,
      'is_default': isDefault ? 1 : 0,
      'is_system': isSystem ? 1 : 0,
      'word_count': wordCount,
      'sort_order': sortOrder,
      'create_time': createTime,
      'update_time': updateTime,
    };
  }

  DeckModel copyWith({
    int? id,
    String? name,
    String? description,
    int? color,
    bool? isDefault,
    bool? isSystem,
    int? wordCount,
    int? sortOrder,
    String? createTime,
    String? updateTime,
  }) {
    return DeckModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      color: color ?? this.color,
      isDefault: isDefault ?? this.isDefault,
      isSystem: isSystem ?? this.isSystem,
      wordCount: wordCount ?? this.wordCount,
      sortOrder: sortOrder ?? this.sortOrder,
      createTime: createTime ?? this.createTime,
      updateTime: updateTime ?? this.updateTime,
    );
  }
}
