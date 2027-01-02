import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/deck_display.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/empty_state_widget.dart';
import 'word_edit_screen.dart';
import '../../../../l10n/app_text.dart';

/// 星标单词页面（界面显示为「单词本」）
/// 汇总所有单词本中标星的单词，支持取消标星与进入编辑
class StarredWordsScreen extends ConsumerStatefulWidget {
  const StarredWordsScreen({super.key});

  @override
  ConsumerState<StarredWordsScreen> createState() => _StarredWordsScreenState();
}

class _StarredWordsScreenState extends ConsumerState<StarredWordsScreen> {
  final WordRepository _wordRepository = WordRepository();
  final DeckRepository _deckRepository = DeckRepository();

  bool _isLoading = true;
  List<WordModel> _words = [];
  Map<int, DeckModel> _decks = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      _wordRepository.getAllStarredWords(),
      _deckRepository.getAllDecks(),
    ]);
    if (!mounted) return;
    final words = results[0] as List<WordModel>;
    final decks = results[1] as List<DeckModel>;
    setState(() {
      _words = words;
      _decks = {for (final deck in decks) deck.id: deck};
      _isLoading = false;
    });
  }

  Future<void> _unstar(WordModel word) async {
    final success = await _wordRepository.toggleStar(word.id, false);
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('取消标星失败，请重试'))),
      );
      return;
    }
    setState(() {
      _words = _words.where((item) => item.id != word.id).toList();
    });
  }

  Future<void> _openWord(WordModel word) async {
    final deck =
        _decks[word.deckId] ?? await _deckRepository.getDeckById(word.deckId);
    if (!mounted || deck == null) return;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WordEditScreen(deck: deck, word: word),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return AppSubPageScaffold(
      title: tr('生词本'),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator(radius: 14))
          : _words.isEmpty
              ? _buildEmptyState()
              : _buildList(context),
    );
  }

  Widget _buildEmptyState() {
    return EmptyStateWidget(
      icon: CupertinoIcons.star,
      iconColor: AppTheme.orange,
      title: tr('还没有星标单词'),
      description: tr('在单词本或搜索结果中点击星标，把需要重点记忆的单词收藏到这里'),
    );
  }

  Widget _buildList(BuildContext context) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _words.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
              child: Text(
                tr('共 {count} 个生词', {'count': '${_words.length}'}),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.textSecondary(context),
                ),
              ),
            );
          }
          final word = _words[index - 1];
          final deck = _decks[word.deckId];
          final deckName = deck == null ? tr('未知单词本') : deckDisplayName(deck);
          return AppCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            onTap: () => _openWord(word),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AppCircleButton(
                  icon: CupertinoIcons.star_fill,
                  color: AppTheme.orange,
                  backgroundColor: AppTheme.orange.withValues(alpha: 0.12),
                  size: 34,
                  iconSize: 17,
                  onTap: () => _unstar(word),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        word.term,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (word.definition.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            word.definition.replaceAll(r'\n', ' '),
                            style: theme.textTheme.bodySmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          AppChip(
                            label: deckName,
                            color: AppTheme.gray,
                            icon: CupertinoIcons.folder,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                          ),
                          if (word.tag != null && word.tag!.isNotEmpty)
                            AppChip(
                              label: word.tag!,
                              color: AppTheme.blue,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 15,
                  color: AppTheme.textTertiary(context),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
