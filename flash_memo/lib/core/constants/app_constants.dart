/// 应用常量配置
/// 集中管理全局常量，禁止硬编码
class AppConstants {
  AppConstants._();

  /// 应用名称
  static const String appName = 'FlashMemo';

  /// 数据库版本号
  static const int databaseVersion = 19;

  /// 词典数据库文件名
  static const String dictionaryDbName = 'dictionary.db';

  /// 用户数据库文件名
  static const String appDbName = 'app.db';

  /// 默认每日新词目标
  static const int defaultDailyNewWords = 10;

  /// 默认每日复习上限
  static const int defaultDailyReviewLimit = 50;

  /// 默认通知时间
  static const String defaultNotificationTime = '20:00';

  /// SM-2 默认简易度系数
  static const double defaultEaseFactor = 2.5;

  /// SM-2 最小简易度系数
  static const double minEaseFactor = 1.3;

  /// 窗口最小宽度（桌面端）
  static const double minWindowWidth = 360;

  /// 窗口最小高度（桌面端）
  static const double minWindowHeight = 640;

  /// 闪卡最大宽度（桌面端响应式）
  static const double flashcardMaxWidth = 480;
}
