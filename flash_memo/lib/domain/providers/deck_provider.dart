import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/logger.dart';
import '../../data/models/deck_model.dart';
import '../../data/repositories/deck_repository.dart';
import '../../l10n/app_text.dart';

/// 单词本列表状态
class DeckListState {
  final List<DeckModel> decks;
  final bool isLoading;
  final String? error;

  const DeckListState({
    this.decks = const [],
    this.isLoading = false,
    this.error,
  });

  DeckListState copyWith({
    List<DeckModel>? decks,
    bool? isLoading,
    String? error,
  }) {
    return DeckListState(
      decks: decks ?? this.decks,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// 单词本列表状态管理器
class DeckListNotifier extends StateNotifier<DeckListState> {
  final DeckRepository _repository = DeckRepository();

  DeckListNotifier() : super(const DeckListState(isLoading: true)) {
    loadDecks();
  }

  /// 加载所有单词本
  Future<void> loadDecks() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final decks = await _repository.getAllDecks();
      state = state.copyWith(decks: decks, isLoading: false);
    } catch (e, stackTrace) {
      AppLogger.e('加载单词本列表失败', error: e, stackTrace: stackTrace);
      state = state.copyWith(isLoading: false, error: tr('加载失败'));
    }
  }

  /// 创建单词本
  Future<bool> createDeck(String name, {String? description, int color = 0}) async {
    try {
      final id = await _repository.createDeck(name, description: description, color: color);
      if (id > 0) {
        await loadDecks();
        return true;
      }
      return false;
    } catch (e, stackTrace) {
      AppLogger.e('创建单词本失败', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 更新单词本
  Future<bool> updateDeck(int id, {String? name, String? description, int? color}) async {
    try {
      final success = await _repository.updateDeck(id, name: name, description: description, color: color);
      if (success) {
        await loadDecks();
      }
      return success;
    } catch (e, stackTrace) {
      AppLogger.e('更新单词本失败', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 删除单词本
  Future<bool> deleteDeck(int id) async {
    try {
      final success = await _repository.deleteDeck(id);
      if (success) {
        await loadDecks();
      }
      return success;
    } catch (e, stackTrace) {
      AppLogger.e('删除单词本失败', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 刷新单词数量
  Future<void> refreshWordCount(int deckId) async {
    await _repository.updateWordCount(deckId);
    await loadDecks();
  }

  /// 重新排序单词本（仅调整自建单词本的顺序）
  /// [orderedDeckIds] 为排序后的自建单词本 ID 列表
  Future<bool> reorderDecks(List<int> orderedDeckIds) async {
    try {
      final orders = <int, int>{};
      // 自建单词本从 sort_order = 100 开始递增
      for (var i = 0; i < orderedDeckIds.length; i++) {
        orders[orderedDeckIds[i]] = 100 + i;
      }
      final success = await _repository.updateSortOrders(orders);
      if (success) {
        await loadDecks();
      }
      return success;
    } catch (e, stackTrace) {
      AppLogger.e('重新排序单词本失败', error: e, stackTrace: stackTrace);
      return false;
    }
  }
}

/// 单词本列表 Provider
final deckListProvider = StateNotifierProvider<DeckListNotifier, DeckListState>(
  (ref) => DeckListNotifier(),
);

/// 当前选中单词本 Provider
final selectedDeckProvider = StateProvider<DeckModel?>((ref) => null);
