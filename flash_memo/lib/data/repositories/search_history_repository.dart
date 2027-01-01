import 'dart:convert';
import '../../core/utils/logger.dart';
import 'settings_repository.dart';

/// 搜索历史数据仓库
/// 基于 SettingsRepository 持久化存储，支持去重、有效性校验、限制数量
class SearchHistoryRepository {
  static const String _key = 'dict_search_history';
  static const int _maxCount = 30;
  static const int _minLength = 2;

  /// 字母/汉字匹配：用于排除标点、数字、空白等无意义输入
  static final RegExp _letterPattern = RegExp(r'[A-Za-z\u4e00-\u9fff]');

  final SettingsRepository _settingsRepository = SettingsRepository();

  /// 判断一个关键词是否值得被记录
  ///
  /// 防抖自动搜索会在用户输入过程中产生大量碎片（如 "g"、"inte"、
  /// "overwhe"），因此除了最短长度外，还要求至少包含 [_minLength]
  /// 个字母/汉字字符，过滤纯标点、单字符与空白组合。
  static bool isValidKeyword(String keyword) {
    final trimmed = keyword.trim();
    if (trimmed.length < _minLength) return false;
    return _letterPattern.allMatches(trimmed).length >= _minLength;
  }

  /// 获取搜索历史列表（最新的在前）
  ///
  /// 读取时顺带清洗历史遗留的无效记录，并回写持久化，
  /// 使旧版本产生的碎片在升级后自动消失。
  Future<List<String>> getHistory() async {
    try {
      final jsonStr = await _settingsRepository.getSetting(_key);
      if (jsonStr == null || jsonStr.isEmpty) {
        return [];
      }
      final list = jsonDecode(jsonStr) as List<dynamic>;
      // 逐项判断类型，避免单条脏数据导致整段历史解析失败
      final valid = <String>[
        for (final item in list)
          if (item is String && isValidKeyword(item)) item,
      ];
      if (valid.length != list.length || valid.length > _maxCount) {
        if (valid.length > _maxCount) valid.length = _maxCount;
        await _settingsRepository.setSetting(_key, jsonEncode(valid));
      }
      return valid;
    } catch (e, stackTrace) {
      AppLogger.e('获取搜索历史失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 添加一条搜索记录
  /// 若已存在则移至最前，最多保留 [_maxCount] 条
  /// 无效关键词（过短、无字母）直接拒绝
  Future<bool> add(String keyword) async {
    final trimmed = keyword.trim();
    if (!isValidKeyword(trimmed)) return false;

    try {
      final history = await getHistory();
      // 移除已存在的相同记录
      history.removeWhere((item) => item.toLowerCase() == trimmed.toLowerCase());
      // 插入到最前面
      history.insert(0, trimmed);
      // 限制数量
      if (history.length > _maxCount) {
        history.length = _maxCount;
      }
      final jsonStr = jsonEncode(history);
      return await _settingsRepository.setSetting(_key, jsonStr);
    } catch (e, stackTrace) {
      AppLogger.e('添加搜索历史失败: keyword=$trimmed', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 删除单条搜索记录
  Future<bool> remove(String keyword) async {
    try {
      final history = await getHistory();
      history.removeWhere((item) => item.toLowerCase() == keyword.toLowerCase());
      final jsonStr = jsonEncode(history);
      return await _settingsRepository.setSetting(_key, jsonStr);
    } catch (e, stackTrace) {
      AppLogger.e('删除搜索历史失败: keyword=$keyword', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 清空搜索历史
  Future<bool> clear() async {
    try {
      return await _settingsRepository.setSetting(_key, '[]');
    } catch (e, stackTrace) {
      AppLogger.e('清空搜索历史失败', error: e, stackTrace: stackTrace);
      return false;
    }
  }
}
