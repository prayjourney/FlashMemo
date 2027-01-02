import 'dart:async';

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

/// 全局单词搜索页
/// 跨所有单词本，按单词 / 释义 / 笔记 / 标签 / 例句模糊搜索
class GlobalWordSearchScreen extends ConsumerStatefulWidget {
  const GlobalWordSearchScreen({super.key});

  @override
  ConsumerState<GlobalWordSearchScreen> createState() =>
      _GlobalWordSearchScreenState();
}

class _GlobalWordSearchScreenState
    extends ConsumerState<GlobalWordSearchScreen> {
  final WordRepository _wordRepository = WordRepository();
  final DeckRepository _deckRepository = DeckRepository();
  final TextEditingController _searchController = TextEditingController();

  Timer? _debounceTimer;
  int _requestId = 0;

  bool _isLoading = false;
  bool _hasSearched = false;
  List<WordModel> _results = [];
  Map<int, DeckModel> _decks = {};

  @override
  void initState() {
    super.initState();
    _loadDecks();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDecks() async {
    final decks = await _deckRepository.getAllDecks();
    if (!mounted) return;
    setState(() {
      _decks = {for (final deck in decks) deck.id: deck};
    });
  }

  void _onChanged(String value) {
    _debounceTimer?.cancel();
    if (value.trim().isEmpty) {
      _requestId++;
      setState(() {
        _isLoading = false;
        _hasSearched = false;
        _results = [];
      });
      return;
    }
    _debounceTimer = Timer(const Duration(milliseconds: 320), () {
      _search(value);
    });
  }

  Future<void> _search(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;

    final requestId = ++_requestId;
    setState(() => _isLoading = true);

    final results = await _wordRepository.searchAllWords(trimmed);
    if (!mounted || requestId != _requestId) return;
    setState(() {
      _results = results;
      _isLoading = false;
      _hasSearched = true;
    });
  }

  void _clearInput() {
    _debounceTimer?.cancel();
    _requestId++;
    _searchController.clear();
    setState(() {
      _isLoading = false;
      _hasSearched = false;
      _results = [];
    });
  }

  Future<void> _toggleStar(WordModel word) async {
    final success =
        await _wordRepository.toggleStar(word.id, !word.isStarred);
    if (!mounted || !success) return;
    setState(() {
      _results = [
        for (final item in _results)
          if (item.id == word.id)
            item.copyWith(isStarred: !word.isStarred)
          else
            item,
      ];
    });
  }

  Future<void> _openWord(WordModel word) async {
    final deck = _decks[word.deckId] ?? await _deckRepository.getDeckById(word.deckId);
    if (!mounted || deck == null) return;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WordEditScreen(deck: deck, word: word),
      ),
    );
    if (!mounted) return;
    // 编辑返回后刷新当前搜索结果与标星状态
    final keyword = _searchController.text.trim();
    if (keyword.isNotEmpty) {
      await _search(keyword);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasText = _searchController.text.isNotEmpty;

    return AppSubPageScaffold(
      title: tr('搜索单词'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: (value) {
                setState(() {});
                _onChanged(value);
              },
              textInputAction: TextInputAction.search,
              style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
              decoration: InputDecoration(
                hintText: tr('搜索单词、释义、标签或例句'),
                fillColor: AppTheme.surface(context),
                prefixIcon: Icon(
                  CupertinoIcons.search,
                  size: 18,
                  color: AppTheme.textTertiary(context),
                ),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 40, minHeight: 40),
                suffixIcon: hasText
                    ? IconButton(
                        icon: Icon(
                          CupertinoIcons.clear_thick_circled,
                          size: 18,
                          color: AppTheme.textTertiary(context),
                        ),
                        onPressed: _clearInput,
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          Expanded(child: _buildBody(theme)),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CupertinoActivityIndicator(radius: 14));
    }

    if (_searchController.text.trim().isEmpty) {
      return EmptyStateWidget(
        icon: CupertinoIcons.search,
        title: tr('搜索所有单词本'),
        description: tr('输入关键词，支持按单词、释义、笔记、标签与例句查找'),
      );
    }

    if (_results.isEmpty && _hasSearched) {
      return EmptyStateWidget(
        icon: CupertinoIcons.search,
        title: tr('未找到匹配单词'),
        description: tr('换个关键词试试，可搜索释义、标签或例句内容'),
      );
    }

    if (_results.isEmpty) {
      return const SizedBox.shrink();
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: _results.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(
              tr('找到 {count} 个单词', {'count': '${_results.length}'}),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondary(context),
              ),
            ),
          );
        }
        final word = _results[index - 1];
        final deck = _decks[word.deckId];
        final deckName = deck == null ? tr('未知单词本') : deckDisplayName(deck);
        return _WordSearchCard(
          word: word,
          deckName: deckName,
          onTap: () => _openWord(word),
          onToggleStar: () => _toggleStar(word),
        );
      },
    );
  }
}

/// 搜索结果卡片
class _WordSearchCard extends StatelessWidget {
  final WordModel word;
  final String deckName;
  final VoidCallback onTap;
  final VoidCallback onToggleStar;

  const _WordSearchCard({
    required this.word,
    required this.deckName,
    required this.onTap,
    required this.onToggleStar,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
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
          const SizedBox(width: 8),
          AppCircleButton(
            icon: word.isStarred
                ? CupertinoIcons.star_fill
                : CupertinoIcons.star,
            color: word.isStarred
                ? AppTheme.orange
                : AppTheme.textTertiary(context),
            backgroundColor: word.isStarred
                ? AppTheme.orange.withValues(alpha: 0.12)
                : AppTheme.fill(context),
            size: 30,
            iconSize: 16,
            onTap: onToggleStar,
          ),
          const SizedBox(width: 2),
          Icon(
            CupertinoIcons.chevron_right,
            size: 15,
            color: AppTheme.textTertiary(context),
          ),
        ],
      ),
    );
  }
}
