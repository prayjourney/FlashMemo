import 'dart:convert';

/// 学习会话暂停状态数据模型
/// 用于保存和恢复未完成的闪卡学习进度
class StudySessionPauseModel {
  final int deckId;
  final List<int> wordIds;
  final int currentIndex;
  final DateTime startTime;
  final int newWordCount;
  final int reviewCount;

  StudySessionPauseModel({
    required this.deckId,
    required this.wordIds,
    required this.currentIndex,
    required this.startTime,
    required this.newWordCount,
    required this.reviewCount,
  });

  /// 从 JSON 字符串反序列化
  factory StudySessionPauseModel.fromJsonString(String jsonString) {
    final map = jsonDecode(jsonString) as Map<String, dynamic>;
    return StudySessionPauseModel.fromMap(map);
  }

  /// 从 Map 反序列化
  factory StudySessionPauseModel.fromMap(Map<String, dynamic> map) {
    return StudySessionPauseModel(
      deckId: map['deckId'] as int,
      wordIds: (map['wordIds'] as List<dynamic>).map((e) => e as int).toList(),
      currentIndex: map['currentIndex'] as int,
      startTime: DateTime.parse(map['startTime'] as String),
      newWordCount: map['newWordCount'] as int,
      reviewCount: map['reviewCount'] as int,
    );
  }

  /// 序列化为 Map
  Map<String, dynamic> toMap() {
    return {
      'deckId': deckId,
      'wordIds': wordIds,
      'currentIndex': currentIndex,
      'startTime': startTime.toIso8601String(),
      'newWordCount': newWordCount,
      'reviewCount': reviewCount,
    };
  }

  /// 序列化为 JSON 字符串
  String toJsonString() => jsonEncode(toMap());

  /// 复制并更新当前索引
  StudySessionPauseModel copyWithIndex(int index) {
    return StudySessionPauseModel(
      deckId: deckId,
      wordIds: wordIds,
      currentIndex: index,
      startTime: startTime,
      newWordCount: newWordCount,
      reviewCount: reviewCount,
    );
  }

  /// 获取剩余单词数量
  int get remainingCount => wordIds.length - currentIndex;

  /// 获取已完成单词数量
  int get completedCount => currentIndex;

  /// 获取总单词数量
  int get totalCount => wordIds.length;

  /// 获取进度比例（0.0 ~ 1.0）
  double get progress => wordIds.isEmpty ? 0.0 : currentIndex / wordIds.length;

  /// 暂停是否过期（超过24小时视为过期）
  bool get isExpired {
    final now = DateTime.now();
    return now.difference(startTime).inHours >= 24;
  }
}
