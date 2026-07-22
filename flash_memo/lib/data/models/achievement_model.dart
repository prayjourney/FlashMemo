/// 成就数据模型
class AchievementModel {
  final int id;
  final String achievementKey; // 成就唯一标识
  final String title;
  final String? description;
  final String? icon;
  final String? unlockedTime; // 解锁时间，null 表示未解锁
  final String? createTime;
  final String? updateTime;

  AchievementModel({
    required this.id,
    required this.achievementKey,
    required this.title,
    this.description,
    this.icon,
    this.unlockedTime,
    this.createTime,
    this.updateTime,
  });

  factory AchievementModel.fromMap(Map<String, dynamic> map) {
    return AchievementModel(
      id: map['id'] as int,
      achievementKey: map['achievement_key'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      icon: map['icon'] as String?,
      unlockedTime: map['unlocked_time'] as String?,
      createTime: map['create_time'] as String?,
      updateTime: map['update_time'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'achievement_key': achievementKey,
      'title': title,
      'description': description,
      'icon': icon,
      'unlocked_time': unlockedTime,
      'create_time': createTime,
      'update_time': updateTime,
    };
  }

  /// 是否已解锁
  bool get isUnlocked => unlockedTime != null;

  AchievementModel copyWith({
    int? id,
    String? achievementKey,
    String? title,
    String? description,
    String? icon,
    String? unlockedTime,
    String? createTime,
    String? updateTime,
  }) {
    return AchievementModel(
      id: id ?? this.id,
      achievementKey: achievementKey ?? this.achievementKey,
      title: title ?? this.title,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      unlockedTime: unlockedTime ?? this.unlockedTime,
      createTime: createTime ?? this.createTime,
      updateTime: updateTime ?? this.updateTime,
    );
  }
}
