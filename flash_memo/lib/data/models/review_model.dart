/// 复习状态数据模型
/// SM-2 算法核心数据载体
class ReviewModel {
  final int id;
  final int wordId;
  final int interval; // 当前间隔天数
  final int repetitions; // 连续正确次数
  final double easeFactor; // 简易度系数
  final String? nextReviewTime; // 下次复习时间
  final String? lastReviewTime; // 上次复习时间
  final String status; // new/learning/review/relearn
  final String? createTime;
  final String? updateTime;

  ReviewModel({
    required this.id,
    required this.wordId,
    this.interval = 0,
    this.repetitions = 0,
    this.easeFactor = 2.5,
    this.nextReviewTime,
    this.lastReviewTime,
    this.status = 'new',
    this.createTime,
    this.updateTime,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> map) {
    return ReviewModel(
      id: map['id'] as int,
      wordId: map['word_id'] as int,
      interval: map['interval'] as int? ?? 0,
      repetitions: map['repetitions'] as int? ?? 0,
      easeFactor: (map['ease_factor'] as num?)?.toDouble() ?? 2.5,
      nextReviewTime: map['next_review_time'] as String?,
      lastReviewTime: map['last_review_time'] as String?,
      status: map['status'] as String? ?? 'new',
      createTime: map['create_time'] as String?,
      updateTime: map['update_time'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'word_id': wordId,
      'interval': interval,
      'repetitions': repetitions,
      'ease_factor': easeFactor,
      'next_review_time': nextReviewTime,
      'last_review_time': lastReviewTime,
      'status': status,
      'create_time': createTime,
      'update_time': updateTime,
    };
  }

  ReviewModel copyWith({
    int? id,
    int? wordId,
    int? interval,
    int? repetitions,
    double? easeFactor,
    String? nextReviewTime,
    String? lastReviewTime,
    String? status,
    String? createTime,
    String? updateTime,
  }) {
    return ReviewModel(
      id: id ?? this.id,
      wordId: wordId ?? this.wordId,
      interval: interval ?? this.interval,
      repetitions: repetitions ?? this.repetitions,
      easeFactor: easeFactor ?? this.easeFactor,
      nextReviewTime: nextReviewTime ?? this.nextReviewTime,
      lastReviewTime: lastReviewTime ?? this.lastReviewTime,
      status: status ?? this.status,
      createTime: createTime ?? this.createTime,
      updateTime: updateTime ?? this.updateTime,
    );
  }
}
