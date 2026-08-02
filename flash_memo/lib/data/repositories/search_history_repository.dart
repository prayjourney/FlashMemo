import 'dart:convert';
import '../../core/utils/logger.dart';
import 'settings_repository.dart';

/// 搜索历史数据仓库
/// 基于 SettingsRepository 持久化存储，支持去重、限制数量
class SearchHistoryRepository {
  static const String _key = 'dict_search_history';
  static const int _maxCount = 100;

  final SettingsRepository _settingsRepository = SettingsRepository();

  /// 获取搜索历史列表（最新的在前）
  Future<List<String>> getHistory() async {
    try {
      final jsonStr = await _settingsRepository.getSetting(_key);
      if (jsonStr == null || jsonStr.isEmpty) {
        return [];
      }
      final list = jsonDecode(jsonStr) as List<dynamic>;
      return list.cast<String>();
    } catch (e, stackTrace) {
      AppLogger.e('获取搜索历史失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 添加一条搜索记录
  /// 若已存在则移至最前，最多保留 [_maxCount] 条
  Future<bool> add(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return false;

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
