import '../../core/constants/app_constants.dart';

/// SM-2 算法实现
/// 基于 SuperMemo-2 算法的间隔重复调度
class SM2Algorithm {
  SM2Algorithm._();

  /// 计算下一次复习状态
  ///
  /// [interval] 当前间隔天数
  /// [repetitions] 连续正确次数
  /// [easeFactor] 当前简易度系数
  /// [quality] 答案质量 (1=完全不会, 2=模糊, 4=记得, 5=完美掌握)
  ///
  /// 返回包含新 interval、repetitions、easeFactor、status 的 Map
  static Map<String, dynamic> calculate({
    required int interval,
    required int repetitions,
    required double easeFactor,
    required int quality,
  }) {
    assert(quality >= 1 && quality <= 5, 'quality 必须在 1-5 范围内');

    int newInterval;
    int newRepetitions;
    double newEaseFactor;
    String status;

    // 计算新的 easeFactor
    newEaseFactor = easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
    if (newEaseFactor < AppConstants.minEaseFactor) {
      newEaseFactor = AppConstants.minEaseFactor;
    }

    if (quality < 3) {
      // 回答错误，重置学习进度
      newRepetitions = 0;
      newInterval = 1;
      status = 'relearn';
    } else {
      // 回答正确
      newRepetitions = repetitions + 1;
      if (newRepetitions == 1) {
        newInterval = 1;
      } else if (newRepetitions == 2) {
        newInterval = 6;
      } else {
        newInterval = (interval * newEaseFactor).round();
      }
      status = newRepetitions >= 2 ? 'review' : 'learning';
    }

    return {
      'interval': newInterval,
      'repetitions': newRepetitions,
      'easeFactor': newEaseFactor,
      'status': status,
    };
  }

  /// 根据评级获取 quality 值
  /// 完全不会 -> 1, 模糊 -> 2, 记得 -> 4, 完美掌握 -> 5
  static int qualityFromRating(String rating) {
    switch (rating) {
      case 'again':
        return 1;
      case 'hard':
        return 2;
      case 'good':
        return 4;
      case 'easy':
        return 5;
      default:
        return 3;
    }
  }

  /// 计算下次复习日期
  static DateTime calculateNextReviewDate(int interval) {
    return DateTime.now().add(Duration(days: interval));
  }

  /// 格式化日期为 YYYY-MM-DD HH:MM:SS
  static String formatDateTime(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  }
}
