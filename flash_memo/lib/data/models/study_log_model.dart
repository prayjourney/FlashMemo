/// 学习日志数据模型
/// 记录每日学习数据，用于统计和打卡
class StudyLogModel {
  final int id;
  final String studyDate; // YYYY-MM-DD
  final int? deckId;
  final int wordsNew;
  final int wordsReviewed;
  final int durationSeconds;
  final String? createTime;
  final String? updateTime;

  StudyLogModel({
    required this.id,
    required this.studyDate,
    this.deckId,
    this.wordsNew = 0,
    this.wordsReviewed = 0,
    this.durationSeconds = 0,
    this.createTime,
    this.updateTime,
  });

  factory StudyLogModel.fromMap(Map<String, dynamic> map) {
    return StudyLogModel(
      id: map['id'] as int,
      studyDate: map['study_date'] as String,
      deckId: map['deck_id'] as int?,
      wordsNew: map['words_new'] as int? ?? 0,
      wordsReviewed: map['words_reviewed'] as int? ?? 0,
      durationSeconds: map['duration_seconds'] as int? ?? 0,
      createTime: map['create_time'] as String?,
      updateTime: map['update_time'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'study_date': studyDate,
      'deck_id': deckId,
      'words_new': wordsNew,
      'words_reviewed': wordsReviewed,
      'duration_seconds': durationSeconds,
      'create_time': createTime,
      'update_time': updateTime,
    };
  }

  StudyLogModel copyWith({
    int? id,
    String? studyDate,
    int? deckId,
    int? wordsNew,
    int? wordsReviewed,
    int? durationSeconds,
    String? createTime,
    String? updateTime,
  }) {
    return StudyLogModel(
      id: id ?? this.id,
      studyDate: studyDate ?? this.studyDate,
      deckId: deckId ?? this.deckId,
      wordsNew: wordsNew ?? this.wordsNew,
      wordsReviewed: wordsReviewed ?? this.wordsReviewed,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      createTime: createTime ?? this.createTime,
      updateTime: updateTime ?? this.updateTime,
    );
  }
}
