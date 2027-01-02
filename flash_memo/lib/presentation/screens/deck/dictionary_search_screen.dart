import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/app_theme.dart';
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
import '../../../core/utils/deck_display.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../widgets/empty_state_widget.dart';
import 'word_detail_screen.dart';
import '../../../../l10n/app_text.dart';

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
    setState(() {});
    _performSearch(keyword, saveHistory: false);
  }

  /// 清空输入框
  void _clearInput() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _results = [];
      _error = null;
      _isLoading = false;
    });
    _focusNode.requestFocus();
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
    if (value.trim().isEmpty) {
      setState(() {
        _results = [];
        _error = null;
        _isLoading = false;
      });
      return;
    }
    _debounceTimer = Timer(const Duration(milliseconds: 800), () {
      // 防抖触发的自动搜索只展示结果，不写入搜索历史
      _performSearch(value, saveHistory: false);
    });
  }

  /// 执行搜索
  ///
  /// [saveHistory] 仅在用户明确提交（回车/搜索键）并命中结果时为 true，
  /// 避免输入过程中的中间态被记进「最近搜索」。
  Future<void> _performSearch(String keyword, {bool saveHistory = true}) async {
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
      // 仅明确提交且命中结果时记录，防止输入碎片污染历史
      if (saveHistory && results.isNotEmpty) {
        await _searchHistoryRepository.add(trimmed);
        await _loadHistory();
      }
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
          _error = tr('搜索出错，请重试');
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
      if (isFavoriteDeck(deck)) return false;
      if (isExtensionDeck(deck)) return false;
      return true;
    }).toList();

    if (addableDecks.isEmpty) {
      // 自动创建「我的单词本」并直接添加
      final newDeck = await _deckRepository.getOrCreateDefaultUserDeck();
      if (!mounted) return;
      await _addWordToDeck(entry, newDeck);
      if (mounted) {
        _showTip(tr('已自动创建「我的单词本」并添加'));
      }
      return;
    }

    showCustomActionSheet<void>(
      context: context,
      title: tr('将「{word}」添加到', {'word': entry.word}),
      message: tr('选择一个单词本'),
      actions: addableDecks.map((deck) {
        return CustomActionSheetAction(
          onPressed: () async {
            Navigator.pop(context);
            await _addWordToDeck(entry, deck);
          },
          child: Text(
            deckDisplayName(deck),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('取消')),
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
      if (mounted) _showTip(tr('该单词本中已存在「{word}」', {'word': entry.word}));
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
      if (mounted) _showTip(tr('添加失败，请重试'));
      return;
    }

    // 创建复习记录
    await _reviewRepository.createReview(wordId);

    // 更新单词本数量
    await _deckRepository.updateWordCount(deck.id);

    if (mounted) {
      final displayName = deckDisplayName(deck);
      _showTip(tr('已添加到「{deck}」', {'deck': displayName}));
      deckNotifier.loadDecks();
    }
  }

  void _showTip(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppPageHeader(
                    title: tr('查词'),
                    subtitle: tr('搜索内置词典，长按可添加到单词本'),
                    padding: EdgeInsets.fromLTRB(4, 20, 4, 14),
                  ),
                  _buildSearchField(theme),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _buildBody(isLight),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField(ThemeData theme) {
    final hasText = _searchController.text.isNotEmpty;
    return TextField(
      controller: _searchController,
      focusNode: _focusNode,
      onChanged: (value) {
        setState(() {});
        _onSearchChanged(value);
      },
      onSubmitted: (value) => _performSearch(value),
      textInputAction: TextInputAction.search,
      style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
      decoration: InputDecoration(
        hintText: tr('输入英文单词搜索'),
        fillColor: AppTheme.surface(context),
        prefixIcon: Icon(
          CupertinoIcons.search,
          size: 18,
          color: AppTheme.textTertiary(context),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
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
    );
  }

  Widget _buildBody(bool isLight) {
    if (_isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }

    if (_error != null) {
      return EmptyStateWidget(
        icon: CupertinoIcons.exclamationmark_circle,
        title: tr('搜索出错'),
        description: _error,
        iconColor: Theme.of(context).colorScheme.error,
      );
    }

    if (_searchController.text.trim().isEmpty) {
      if (_history.isNotEmpty) {
        return _buildHistoryView(isLight);
      }
      return EmptyStateWidget(
        icon: CupertinoIcons.search,
        title: tr('搜索内置词典'),
        description: tr('输入英文单词，快速查找释义'),
        iconColor: Theme.of(context).colorScheme.primary,
      );
    }

    if (_results.isEmpty) {
      return EmptyStateWidget(
        icon: CupertinoIcons.doc_text_search,
        title: tr('未找到结果'),
        description: tr('尝试输入其他单词'),
        iconColor: Theme.of(context).colorScheme.primary,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final entry = _results[index];
        return _DictResultCard(
          entry: entry,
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

  /// 构建搜索历史视图
  Widget _buildHistoryView(bool isLight) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('最近搜索'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _clearHistory,
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.delete,
                          size: 14,
                          color: AppTheme.textTertiary(context),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          tr('清空'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _history.map((item) {
                  return AppChip(
                    label: item,
                    onTap: () => _onHistoryTap(item),
                    onLongPress: () {
                      showCustomActionSheet<void>(
                        context: context,
                        title: tr('删除「{item}」？', {'item': item}),
                        actions: [
                          CustomActionSheetAction(
                            onPressed: () async {
                              Navigator.pop(context);
                              await _searchHistoryRepository.remove(item);
                              await _loadHistory();
                            },
                            isDestructive: true,
                            child: Text(tr('删除')),
                          ),
                        ],
                        cancelButton: CustomActionSheetAction(
                          onPressed: () => Navigator.pop(context),
                          child: Text(tr('取消')),
                        ),
                      );
                    },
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

/// 词典搜索结果卡片
class _DictResultCard extends ConsumerStatefulWidget {
  final DictEntryModel entry;
  final bool usePhoneticBracket;
  final String ttsVoice;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _DictResultCard({
    required this.entry,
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
      'A1' => ('A1', AppTheme.green),
      'A2' => ('A2', AppTheme.green),
      'B1' => ('B1', AppTheme.orange),
      'B2' => ('B2', AppTheme.orange),
      'C1' => ('C1', AppTheme.red),
      'C2' => ('C2', AppTheme.red),
      _ => ('', Colors.transparent),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final definition = widget.entry.translation ?? widget.entry.definition ?? tr('暂无释义');
    final phoneticText = getListPhoneticText(
      ttsVoice: widget.ttsVoice,
      phonetic: widget.entry.phonetic,
      phoneticUs: widget.entry.phoneticUs,
      useBracket: widget.usePhoneticBracket,
    );
    final (cefrLabel, cefrColor) = _getCefrInfo(widget.entry.cefrLevel);
    final showCefr = cefrLabel.isNotEmpty;
    final isStarred = _isStarred ?? false;

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: widget.onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 星标按钮
          GestureDetector(
            onTap: _toggleStar,
            behavior: HitTestBehavior.opaque,
            child: AppIconBadge(
              icon: isStarred ? CupertinoIcons.star_fill : CupertinoIcons.star,
              color: isStarred ? AppTheme.orange : AppTheme.textTertiary(context),
              size: 32,
              iconSize: 16,
              radius: AppRadius.pill,
            ),
          ),
          const SizedBox(width: 10),
          // 单词 + 释义
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.entry.word,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  definition.replaceAll(r'\n', '\n'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary(context),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // 音标 + CEFR
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (phoneticText.isNotEmpty)
                Text(
                  phoneticText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppTheme.textSecondary(context),
                    height: 1.4,
                  ),
                ),
              if (phoneticText.isNotEmpty && showCefr)
                const SizedBox(height: 4),
              if (showCefr)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: cefrColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    cefrLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cefrColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
