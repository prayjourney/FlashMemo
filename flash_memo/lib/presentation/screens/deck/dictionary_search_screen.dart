import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/dict_entry_model.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/search_history_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../widgets/empty_state_widget.dart';
import 'word_detail_screen.dart';

/// 内置词典搜索页面
/// 支持前缀模糊搜索，点击结果进入详情页，长按可添加到指定单词本
class DictionarySearchScreen extends ConsumerStatefulWidget {
  const DictionarySearchScreen({super.key});

  @override
  ConsumerState<DictionarySearchScreen> createState() => _DictionarySearchScreenState();
}

class _DictionarySearchScreenState extends ConsumerState<DictionarySearchScreen> {
  final DictionaryRepository _dictionaryRepository = DictionaryRepository();
  final DeckRepository _deckRepository = DeckRepository();
  final WordRepository _wordRepository = WordRepository();
  final ReviewRepository _reviewRepository = ReviewRepository();
  final SearchHistoryRepository _searchHistoryRepository = SearchHistoryRepository();
  final SettingsRepository _settingsRepository = SettingsRepository();

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  List<DictEntryModel> _results = [];
  List<String> _history = [];
  bool _isLoading = false;
  String? _error;
  Timer? _debounceTimer;
  String _ttsVoice = 'us';

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
    _loadHistory();
    _loadTtsVoice();
  }

  Future<void> _loadTtsVoice() async {
    final voice = await _settingsRepository.getSettingWithDefault('tts_voice');
    if (mounted) {
      setState(() => _ttsVoice = voice.isNotEmpty ? voice : 'us');
    }
  }

  /// 加载搜索历史
  Future<void> _loadHistory() async {
    final history = await _searchHistoryRepository.getHistory();
    if (mounted) {
      setState(() {
        _history = history;
      });
    }
  }

  /// 点击历史记录进行搜索
  void _onHistoryTap(String keyword) {
    _searchController.text = keyword;
    _searchController.selection = TextSelection.collapsed(offset: keyword.length);
    _performSearch(keyword);
  }

  /// 清空搜索历史
  Future<void> _clearHistory() async {
    await _searchHistoryRepository.clear();
    await _loadHistory();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// 防抖搜索
  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 800), () {
      _performSearch(value);
    });
  }

  /// 执行搜索
  Future<void> _performSearch(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _results = [];
        _error = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await _dictionaryRepository.search(trimmed, limit: 30);
      // 保存搜索历史
      await _searchHistoryRepository.add(trimmed);
      await _loadHistory();
      if (mounted) {
        setState(() {
          _results = results;
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      AppLogger.e('搜索异常', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _error = '搜索出错，请重试';
          _isLoading = false;
        });
      }
    }
  }

  /// 显示选择单词本对话框
  Future<void> _showAddToDeckDialog(DictEntryModel entry) async {
    final decks = await _deckRepository.getAllDecks();
    if (!mounted) return;

    // 过滤出可手动添加的单词本：排除默认、收藏、扩展
    final addableDecks = decks.where((deck) {
      if (deck.isDefault) return false;
      if (deck.name == '收藏单词本') return false;
      if (deck.name == '扩展单词本') return false;
      return true;
    }).toList();

    if (addableDecks.isEmpty) {
      // 自动创建「我的单词本」并直接添加
      final newDeck = await _deckRepository.getOrCreateDefaultUserDeck();
      if (!mounted) return;
      await _addWordToDeck(entry, newDeck);
      if (mounted) {
        _showTip('已自动创建「我的单词本」并添加');
      }
      return;
    }

    showCustomActionSheet<void>(
      context: context,
      title: '将「${entry.word}」添加到',
      message: '选择一个单词本',
      actions: addableDecks.map((deck) {
        return CustomActionSheetAction(
          onPressed: () async {
            Navigator.pop(context);
            await _addWordToDeck(entry, deck);
          },
          child: Text(
            deck.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
    );
  }

  /// 添加单词到单词本
  Future<void> _addWordToDeck(DictEntryModel entry, DeckModel deck) async {
    final deckNotifier = ref.read(deckListProvider.notifier);

    // 先检查是否已存在
    final existing = await _wordRepository.getWordsByDeckId(deck.id);
    final isDuplicate = existing.any((w) => w.term.toLowerCase() == entry.word.toLowerCase());
    if (isDuplicate) {
      if (mounted) _showTip('该单词本中已存在「${entry.word}」');
      return;
    }

    // 创建单词
    final wordId = await _wordRepository.createWord(
      deckId: deck.id,
      term: entry.word,
      phonetic: entry.phonetic,
      phoneticUs: entry.phoneticUs,
      definition: entry.translation ?? entry.definition ?? '',
      source: 1, // 从词典导入
    );

    if (wordId <= 0) {
      if (mounted) _showTip('添加失败，请重试');
      return;
    }

    // 创建复习记录
    await _reviewRepository.createReview(wordId);

    // 更新单词本数量
    await _deckRepository.updateWordCount(deck.id);

    if (mounted) {
      final displayName = deck.isDefault
          ? (AppLocalizations.of(context)?.defaultDeck ?? deck.name)
          : deck.name;
      _showTip('已添加到「$displayName」');
      deckNotifier.loadDecks();
    }
  }

  void _showTip(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final isMinimal = ref.watch(themeProvider).themeMode == AppThemeMode.minimal;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题区域 —— 与学习页面保持完全一致的风格
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        '查词',
                        style: theme.textTheme.displayMedium?.copyWith(
                          color: isMinimal ? theme.colorScheme.primary.withOpacity(0.7) : theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '搜索内置词典，长按可添加到单词本',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isLight
                          ? AppTheme.lightTextSecondary
                          : AppTheme.darkTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // 搜索框
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CupertinoSearchTextField(
                controller: _searchController,
                focusNode: _focusNode,
                placeholder: '输入英文单词搜索',
                onChanged: _onSearchChanged,
                onSubmitted: _performSearch,
                style: TextStyle(
                  color: isLight ? Colors.black : Colors.white,
                  fontSize: 15,
                  fontFamily: AppTheme.getFontFamily(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 结果列表
            Expanded(
              child: _buildBody(isLight),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(bool isLight) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return EmptyStateWidget(
        icon: CupertinoIcons.exclamationmark_circle,
        title: '搜索出错',
        description: _error,
        iconColor: Theme.of(context).colorScheme.error,
      );
    }

    if (_searchController.text.trim().isEmpty) {
      if (_history.isNotEmpty) {
        return _buildHistoryView(isLight);
      }
      return const EmptyStateWidget(
        icon: CupertinoIcons.search,
        title: '搜索内置词典',
        description: '输入英文单词，快速查找释义',
      );
    }

    if (_results.isEmpty) {
      return const EmptyStateWidget(
        icon: CupertinoIcons.doc_text_search,
        title: '未找到结果',
        description: '尝试输入其他单词',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final entry = _results[index];
        return _DictResultCard(
          entry: entry,
          isLight: isLight,
          usePhoneticBracket: ref.watch(phoneticDisplayProvider),
          ttsVoice: _ttsVoice,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => WordDetailScreen(entry: entry),
              ),
            );
          },
          onLongPress: () => _showAddToDeckDialog(entry),
        );
      },
    );
  }

  /// 构建搜索历史视图 —— 卡片风格，与学习页面统一
  Widget _buildHistoryView(bool isLight) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(16),
            border: isLight
                ? Border.all(
                    color: AppTheme.lightTextSecondary.withOpacity(0.08),
                    width: 0.5,
                  )
                : Border.all(
                    color: Colors.white.withOpacity(0.06),
                    width: 0.5,
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '最近搜索',
                    style: theme.textTheme.titleMedium,
                  ),
                  GestureDetector(
                    onTap: _clearHistory,
                    child: Text(
                      '清空',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _history.map((item) {
                  return GestureDetector(
                    onTap: () => _onHistoryTap(item),
                    onLongPress: () {
                      showCustomActionSheet<void>(
                        context: context,
                        title: '删除「$item」？',
                        actions: [
                          CustomActionSheetAction(
                            onPressed: () async {
                              Navigator.pop(context);
                              await _searchHistoryRepository.remove(item);
                              await _loadHistory();
                            },
                            isDestructive: true,
                            child: const Text('删除'),
                          ),
                        ],
                        cancelButton: CustomActionSheetAction(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('取消'),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isLight
                            ? AppTheme.lightTextSecondary.withOpacity(0.08)
                            : Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        item,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isLight
                              ? AppTheme.lightTextSecondary
                              : AppTheme.darkTextSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 词典搜索结果卡片（与单词本列表项布局保持一致）
class _DictResultCard extends ConsumerStatefulWidget {
  final DictEntryModel entry;
  final bool isLight;
  final bool usePhoneticBracket;
  final String ttsVoice;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _DictResultCard({
    required this.entry,
    required this.isLight,
    required this.usePhoneticBracket,
    required this.ttsVoice,
    required this.onTap,
    this.onLongPress,
  });

  @override
  ConsumerState<_DictResultCard> createState() => _DictResultCardState();
}

class _DictResultCardState extends ConsumerState<_DictResultCard> {
  final WordRepository _wordRepository = WordRepository();
  final DeckRepository _deckRepository = DeckRepository();

  bool? _isStarred;
  int? _wordId;

  @override
  void initState() {
    super.initState();
    _checkStarStatus();
  }

  Future<void> _checkStarStatus() async {
    final word = await _wordRepository.findWordByTerm(widget.entry.word);
    if (mounted) {
      setState(() {
        _isStarred = word?.isStarred ?? false;
        _wordId = word?.id;
      });
    }
  }

  Future<void> _toggleStar() async {
    if (_isStarred == null) return;

    if (_wordId != null) {
      // 单词已存在，直接切换标星状态
      final deckNotifier = ref.read(deckListProvider.notifier);
      final newState = !_isStarred!;
      final success = await _wordRepository.toggleStar(_wordId!, newState);
      if (success && mounted) {
        setState(() => _isStarred = newState);
        deckNotifier.loadDecks();
      }
    } else {
      // 单词不存在，先创建到「我的单词本」，再标星
      final deckNotifier = ref.read(deckListProvider.notifier);
      final userDeck = await _deckRepository.getOrCreateDefaultUserDeck();

      final newWordId = await _wordRepository.createWord(
        deckId: userDeck.id,
        term: widget.entry.word,
        phonetic: widget.entry.phonetic,
        phoneticUs: widget.entry.phoneticUs,
        definition: widget.entry.translation ?? widget.entry.definition ?? '',
        source: 1,
      );

      if (newWordId > 0) {
        await _wordRepository.toggleStar(newWordId, true);
        if (mounted) {
          setState(() {
            _isStarred = true;
            _wordId = newWordId;
          });
          deckNotifier.loadDecks();
        }
      }
    }
  }

  (String, Color) _getCefrInfo(String? level) {
    final upper = level?.toUpperCase();
    return switch (upper) {
      'A1' => ('A1', const Color(0xFF34C759)),
      'A2' => ('A2', const Color(0xFF34C759)),
      'B1' => ('B1', const Color(0xFFFF9500)),
      'B2' => ('B2', const Color(0xFFFF9500)),
      'C1' => ('C1', const Color(0xFFFF3B30)),
      'C2' => ('C2', const Color(0xFFFF3B30)),
      _ => ('', Colors.transparent),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final definition = widget.entry.translation ?? widget.entry.definition ?? '暂无释义';
    final phoneticText = getListPhoneticText(
      ttsVoice: widget.ttsVoice,
      phonetic: widget.entry.phonetic,
      phoneticUs: widget.entry.phoneticUs,
      useBracket: widget.usePhoneticBracket,
    );
    final (cefrLabel, cefrColor) = _getCefrInfo(widget.entry.cefrLevel);
    final showCefr = cefrLabel.isNotEmpty;
    final isStarred = _isStarred ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: widget.isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
        border: widget.isLight
            ? Border.all(
                color: AppTheme.lightTextSecondary.withOpacity(0.08),
                width: 0.5,
              )
            : Border.all(
                color: Colors.white.withOpacity(0.06),
                width: 0.5,
              ),
      ),
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 星标按钮
              GestureDetector(
                onTap: _toggleStar,
                child: Transform.translate(
                  offset: const Offset(-3, 0),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isStarred
                          ? const Color(0xFFFF9500).withOpacity(0.12)
                          : (widget.isLight
                              ? AppTheme.lightTextSecondary.withOpacity(0.08)
                              : AppTheme.darkTextSecondary.withOpacity(0.08)),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        isStarred ? CupertinoIcons.star_fill : CupertinoIcons.star,
                        color: isStarred
                            ? const Color(0xFFFF9500)
                            : (widget.isLight
                                ? AppTheme.lightTextTertiary
                                : AppTheme.darkTextTertiary),
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              // 左侧：单词 + 释义
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.entry.word,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      definition.replaceAll(r'\n', '\n'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: widget.isLight
                            ? AppTheme.lightTextSecondary
                            : AppTheme.darkTextSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // 右侧：音标 + CEFR
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (phoneticText.isNotEmpty)
                    Text(
                      phoneticText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: widget.isLight
                            ? AppTheme.lightTextSecondary
                            : AppTheme.darkTextSecondary,
                        height: 1.4,
                      ),
                    ),
                  if (phoneticText.isNotEmpty && showCefr)
                    const SizedBox(height: 4),
                  if (showCefr)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: cefrColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        cefrLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: cefrColor,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

