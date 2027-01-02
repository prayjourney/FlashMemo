import '../../core/utils/logger.dart';
import '../../data/repositories/study_log_repository.dart';
import '../../../l10n/app_text.dart';

/// 成就服务
/// 定义成就规则并在条件满足时触发解锁
class AchievementService {
  final StudyLogRepository _studyLogRepository = StudyLogRepository();

  Map<String, Map<String, dynamic>> get _achievements => {
    'first_study': {
      'title': tr('初次学习'),
      'description': tr('完成第一次单词学习'),
      'icon': 'book.fill',
    },
    'streak_7': {
      'title': tr('坚持不懈'),
      'description': tr('连续打卡 7 天'),
      'icon': 'flame.fill',
    },
    'streak_30': {
      'title': tr('学习达人'),
      'description': tr('连续打卡 30 天'),
      'icon': 'star.fill',
    },
    'words_100': {
      'title': tr('百词斩'),
      'description': tr('累计学习 100 个单词'),
      'icon': 'number',
    },
    'words_1000': {
      'title': tr('词汇大师'),
      'description': tr('累计学习 1000 个单词'),
      'icon': 'crown.fill',
    },
  };

  /// 获取所有成就定义
  Map<String, Map<String, dynamic>> get achievements => _achievements;

  /// 检查并返回已解锁的成就 key 列表
  Future<List<String>> checkUnlockedAchievements() async {
    final unlocked = <String>[];
    try {
      final totalWords = await _studyLogRepository.getTotalWordsStudied();
      final streak = await _studyLogRepository.getStreakDays();
      final totalDays = await _studyLogRepository.getTotalStudyDays();

      if (totalDays >= 1) unlocked.add('first_study');
      if (streak >= 7) unlocked.add('streak_7');
      if (streak >= 30) unlocked.add('streak_30');
      if (totalWords >= 100) unlocked.add('words_100');
      if (totalWords >= 1000) unlocked.add('words_1000');
    } catch (e, stackTrace) {
      AppLogger.e('检查成就失败', error: e, stackTrace: stackTrace);
    }
    return unlocked;
  }

  /// 获取成就标题
  String getTitle(String key) => _achievements[key]?['title'] ?? key;

  /// 获取成就描述
  String getDescription(String key) => _achievements[key]?['description'] ?? '';

  /// 获取成就图标
  String getIcon(String key) => _achievements[key]?['icon'] ?? 'star';
}
