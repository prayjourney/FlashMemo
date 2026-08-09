import '../../core/utils/logger.dart';
import '../database/dictionary_database.dart';
import '../models/dict_entry_model.dart';

/// 词典数据仓库
/// 封装内置词典的查询操作，隔离底层数据库实现
class DictionaryRepository {
  final DictionaryDatabase _dictDatabase = DictionaryDatabase.instance;

  /// 根据单词精确查询
  Future<DictEntryModel?> lookup(String word) async {
    try {
      final result = await _dictDatabase.queryByWord(word.toLowerCase().trim());
      if (result != null) {
        return DictEntryModel.fromMap(result);
      }
      return null;
    } catch (e, stackTrace) {
      AppLogger.e('词典查询失败: word=$word', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// 前缀模糊搜索单词
  Future<List<DictEntryModel>> search(String keyword, {int limit = 30}) async {
    try {
      if (keyword.trim().isEmpty) {
        return [];
      }
      final results = await _dictDatabase.searchWords(
        keyword.toLowerCase().trim(),
        limit: limit,
      );
      return results.map((map) => DictEntryModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('词典搜索失败: keyword=$keyword', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 批量查询多个单词
  Future<Map<String, DictEntryModel>> lookupBatch(List<String> words) async {
    final result = <String, DictEntryModel>{};
    for (final word in words) {
      final entry = await lookup(word);
      if (entry != null) {
        result[word] = entry;
      }
    }
    return result;
  }

  /// 按词频获取前 N 个高频单词
  Future<List<DictEntryModel>> getTopWords(int limit) async {
    try {
      final results = await _dictDatabase.getTopWords(limit);
      return results.map((map) => DictEntryModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取高频词失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 按 CEFR 等级范围获取前 N 个高频单词
  Future<List<DictEntryModel>> getTopWordsByCefrRange(
    String minCefr,
    String maxCefr, {
    int limit = 20,
  }) async {
    try {
      final results = await _dictDatabase.getTopWordsByCefrRange(minCefr, maxCefr, limit: limit);
      return results.map((map) => DictEntryModel.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.e('获取分级高频词失败', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// 获取单词的音标和释义（快速查询）
  Future<Map<String, String?>> getQuickInfo(String word) async {
    final entry = await lookup(word);
    return {
      'phonetic': entry?.phonetic,
      'definition': entry?.translation ?? entry?.definition,
      'example': entry?.example,
    };
  }
}
