import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../data/models/word_model.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../domain/services/tts_service.dart';
import '../study/quick_review_screen.dart';
import '../study/study_setup_screen.dart';
import 'batch_add_words_screen.dart';
import 'word_edit_screen.dart';
import 'word_note_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:share_plus/share_plus.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../../data/repositories/dictionary_repository.dart';

/// 单词本详情页面
/// 展示单词本信息和单词列表
class DeckDetailScreen extends ConsumerStatefulWidget {
  final DeckModel deck;

  const DeckDetailScreen({super.key, required this.deck});

  @override
  ConsumerState<DeckDetailScreen> createState() => _DeckDetailScreenState();
}

class _DeckDetailScreenState extends ConsumerState<DeckDetailScreen> {
  final WordRepository _wordRepository = WordRepository();
  List<WordModel> _words = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;
  bool _isSearching = false;
  String _currentFilter = 'all'; // all, starred, noted, a1, a2, b1, b2, c1, c2
  int _totalCount = 0;
  int _starredCount = 0;
  String _ttsVoice = 'us';

  /// 判断当前单词本是否为收藏单词本
  bool get _isFavoriteDeck => widget.deck.name == '收藏单词本';

  /// 判断当前单词本是否为默认单词本
  bool get _isDefaultDeck => widget.deck.isDefault;

  @override
  void initState() {
    super.initState();
    _loadTtsVoice();
    _loadWords();
  }

  Future<void> _loadTtsVoice() async {
    final settingsRepository = SettingsRepository();
    final voice = await settingsRepository.getSettingWithDefault('tts_voice');
    if (mounted) {
      setState(() => _ttsVoice = voice.isNotEmpty ? voice : 'us');
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWords() async {
    setState(() => _isLoading = true);
    try {
      final totalCount = await _wordRepository.getWordCountByDeckId(widget.deck.id);
      final starredCount = await _wordRepository.getStarredWordCountByDeckId(widget.deck.id);
      List<WordModel> words;
      switch (_currentFilter) {
        case 'starred':
          words = await _wordRepository.getStarredWordsByDeckId(widget.deck.id, limit: 30);
          break;
        case 'noted':
          words = await _wordRepository.getWordsByDeckId(widget.deck.id, limit: 30);
          words = words.where((w) => w.note != null && w.note!.isNotEmpty).toList();
          break;
        case 'beginner':
          words = await _wordRepository.getWordsByCefrRange(widget.deck.id, minCefr: 1, maxCefr: 2, limit: 30);
          break;
        case 'intermediate':
          words = await _wordRepository.getWordsByCefrRange(widget.deck.id, minCefr: 3, maxCefr: 4, limit: 30);
          break;
        case 'advanced':
          words = await _wordRepository.getWordsByCefrRange(widget.deck.id, minCefr: 5, maxCefr: 6, limit: 30);
          break;
        default:
          words = await _wordRepository.getWordsByDeckId(widget.deck.id, limit: 30);
      }
      setState(() {
        _words = words;
        _totalCount = totalCount;
        _starredCount = starredCount;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      AppLogger.e('加载单词列表失败', error: e, stackTrace: stackTrace);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _performSearch(String keyword) async {
    if (keyword.trim().isEmpty) {
      await _loadWords();
      return;
    }
    setState(() => _isSearching = true);
    try {
      final results = await _wordRepository.searchWordsInDeck(
        widget.deck.id,
        keyword.trim(),
        limit: 30,
      );
      final filtered = _applyFilter(results);
      setState(() {
        _words = filtered;
        _isSearching = false;
      });
    } catch (e, stackTrace) {
      AppLogger.e('搜索单词失败', error: e, stackTrace: stackTrace);
      setState(() => _isSearching = false);
    }
  }

  List<WordModel> _applyFilter(List<WordModel> words) {
    switch (_currentFilter) {
      case 'starred':
        return words.where((w) => w.isStarred).toList();
      case 'noted':
        return words.where((w) => w.note != null && w.note!.isNotEmpty).toList();
      case 'beginner':
        return words.where((w) => w.wordDifficulty >= 1 && w.wordDifficulty <= 2).toList();
      case 'intermediate':
        return words.where((w) => w.wordDifficulty >= 3 && w.wordDifficulty <= 4).toList();
      case 'advanced':
        return words.where((w) => w.wordDifficulty >= 5 && w.wordDifficulty <= 6).toList();
      default:
        return words;
    }
  }

  Future<void> _toggleStar(WordModel word) async {
    final deckNotifier = ref.read(deckListProvider.notifier);
    final newState = !word.isStarred;
    final success = await _wordRepository.toggleStar(word.id, newState);
    if (success && mounted) {
      setState(() {
        final index = _words.indexWhere((w) => w.id == word.id);
        if (index != -1) {
          _words[index] = word.copyWith(isStarred: newState);
        }
        // 如果当前筛选是星标且取消星标，从列表移除
        if (_currentFilter == 'starred' && !newState) {
          _words.removeWhere((w) => w.id == word.id);
        }
        // 如果在收藏单词本中取消标星，从列表移除（因为已从收藏单词本删除）
        if (_isFavoriteDeck && !newState) {
          _words.removeWhere((w) => w.id == word.id);
        }
      });
      await _loadWords();
      deckNotifier.loadDecks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final accentColor = AppTheme.accentColors.values.elementAt(
      widget.deck.color % AppTheme.accentColors.length,
    );

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 72, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
          // 单词本信息卡片
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _isFavoriteDeck
                  ? const Color(0xFFFF9500).withOpacity(0.1)
                  : accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _isFavoriteDeck
                        ? const Color(0xFFFF9500).withOpacity(0.2)
                        : accentColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    _isFavoriteDeck ? CupertinoIcons.star_fill : CupertinoIcons.folder_fill,
                    color: _isFavoriteDeck ? const Color(0xFFFF9500) : accentColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.deck.isDefault
                                  ? (AppLocalizations.of(context)?.defaultDeck ?? widget.deck.name)
                                  : (_isFavoriteDeck ? '收藏单词本' : widget.deck.name),
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '$_totalCount 词',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                      if (widget.deck.description != null &&
                          widget.deck.description!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            widget.deck.description!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isLight
                                  ? AppTheme.lightTextSecondary
                                  : AppTheme.darkTextSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 学习按钮行
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _words.isEmpty
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudySetupScreen(deck: widget.deck),
                            ),
                          );
                        },
                  icon: const Icon(CupertinoIcons.play_fill),
                  label: const Text('开始学习'),
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _words.isEmpty
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuickReviewScreen(deck: widget.deck),
                            ),
                          );
                        },
                  icon: const Icon(CupertinoIcons.shuffle),
                  label: const Text('随机复习'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accentColor,
                    side: BorderSide(color: accentColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 搜索框
          CupertinoSearchTextField(
            controller: _searchController,
            placeholder: '搜索单词...',
            onChanged: (value) {
              _debounceTimer?.cancel();
              _debounceTimer = Timer(const Duration(milliseconds: 500), () {
                _performSearch(value);
              });
            },
            style: TextStyle(
              color: isLight ? Colors.black : Colors.white,
              fontSize: 15,
              fontFamily: AppTheme.getFontFamily(),
            ),
          ),

          const SizedBox(height: 12),

          // 筛选栏
          Row(
            children: [
              Expanded(
                child: Text(
                  _searchController.text.isNotEmpty
                      ? '${_words.length} 个结果'
                      : _getFilterLabel(),
                  style: theme.textTheme.bodySmall,
                ),
              ),
              GestureDetector(
                onTap: () => _showFilterPicker(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _currentFilter == 'all'
                        ? (isLight ? AppTheme.lightTextSecondary.withOpacity(0.08) : Colors.white.withOpacity(0.08))
                        : theme.colorScheme.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _getFilterButtonLabel(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: _currentFilter == 'all' ? FontWeight.w400 : FontWeight.w500,
                          color: _currentFilter == 'all'
                              ? (isLight ? AppTheme.lightTextSecondary : AppTheme.darkTextSecondary)
                              : theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        CupertinoIcons.chevron_down,
                        size: 12,
                        color: _currentFilter == 'all'
                            ? (isLight ? AppTheme.lightTextSecondary : AppTheme.darkTextSecondary)
                            : theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // 单词列表
          Expanded(
            child: _isLoading || _isSearching
                ? const Center(child: CircularProgressIndicator())
                : _words.isEmpty
                    ? _buildEmptyState(isLight, _searchController.text.isNotEmpty || _currentFilter != 'all')
                    : SlidableAutoCloseBehavior(
                        child: ListView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: _words.length,
                          itemBuilder: (context, index) {
                            final word = _words[index];
                            return _WordListTile(
                              word: word,
                              isLight: isLight,
                              usePhoneticBracket: ref.watch(phoneticDisplayProvider),
                              ttsVoice: _ttsVoice,
                              canDelete: !_isDefaultDeck,
                              onToggleStar: () => _toggleStar(word),
                              onEdit: () async {
                                final result = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => WordEditScreen(
                                      deck: widget.deck,
                                      word: word,
                                    ),
                                  ),
                                );
                                if (result == true) {
                                  await _loadWords();
                                  ref.read(deckListProvider.notifier).refreshWordCount(widget.deck.id);
                                }
                              },
                              onDelete: () => _deleteWord(word),
                              onPreview: () async => _showPreviewSheet(word, isLight),
                              onShare: () => _shareWord(word),
                              onNote: () async {
                                final result = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => WordNoteScreen(word: word),
                                  ),
                                );
                                if (result == true) {
                                  await _loadWords();
                                }
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    ),
  ),
  // 固定导航栏
  Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isLight ? AppTheme.lightBackground : AppTheme.darkBackground,
            border: Border(
              bottom: BorderSide(
                color: isLight ? const Color(0xFFD1D1D6) : const Color(0xFF48484A),
                width: 1,
              ),
            ),
          ),
          child: SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  widget.deck.isDefault
                      ? (AppLocalizations.of(context)?.defaultDeck ?? widget.deck.name)
                      : widget.deck.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: isLight
                        ? AppTheme.lightTextSecondary
                        : AppTheme.darkTextSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isLight
                          ? theme.colorScheme.primary.withOpacity(0.08)
                          : Colors.white.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        CupertinoIcons.back,
                        size: 18,
                        color: isLight
                            ? theme.colorScheme.primary
                            : Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
                if (!widget.deck.isDefault && !widget.deck.isSystem)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isLight
                            ? theme.colorScheme.primary.withOpacity(0.08)
                            : Colors.white.withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          CupertinoIcons.add,
                          size: 18,
                          color: isLight
                              ? theme.colorScheme.primary
                              : Colors.white,
                        ),
                        onPressed: _showAddWordMenu,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
      ],
    ),
  );
}

  String _getFilterLabel() {
    switch (_currentFilter) {
      case 'starred':
        return '$_starredCount 个星标';
      case 'noted':
        return '${_words.length} 个笔记';
      case 'beginner':
        return '${_words.length} 个初级';
      case 'intermediate':
        return '${_words.length} 个中级';
      case 'advanced':
        return '${_words.length} 个高级';
      default:
        return '$_totalCount 个单词';
    }
  }

  String _getFilterButtonLabel() {
    switch (_currentFilter) {
      case 'starred': return '星标';
      case 'noted': return '笔记';
      case 'beginner': return '初级';
      case 'intermediate': return '中级';
      case 'advanced': return '高级';
      default: return '筛选';
    }
  }

  void _showFilterPicker(BuildContext context) {
    showCustomActionSheet<void>(
      context: context,
      title: '筛选单词',
      actions: [
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'all');
            _performSearch(_searchController.text);
          },
          child: const Text('全部'),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'starred');
            _performSearch(_searchController.text);
          },
          child: const Text('星标'),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'noted');
            _performSearch(_searchController.text);
          },
          child: const Text('笔记'),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'beginner');
            _performSearch(_searchController.text);
          },
          child: const Text('初级 (A1-A2)'),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'intermediate');
            _performSearch(_searchController.text);
          },
          child: const Text('中级 (B1-B2)'),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'advanced');
            _performSearch(_searchController.text);
          },
          child: const Text('高级 (C1-C2)'),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
    );
  }

  Widget _buildEmptyState(bool isLight, bool isSearching) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSearching ? CupertinoIcons.search : CupertinoIcons.doc_text,
            size: 48,
            color: theme.colorScheme.primary.withOpacity(0.3),
          ),
          const SizedBox(height: 12),
          Text(
            isSearching ? '未找到匹配单词' : '还没有单词',
            style: theme.textTheme.titleLarge?.copyWith(
              color: isLight
                  ? AppTheme.lightTextSecondary
                  : AppTheme.darkTextSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isSearching
                ? '尝试其他关键词'
                : (widget.deck.isDefault || widget.deck.isSystem)
                    ? '暂无单词'
                    : '点击右上角添加单词',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }


  void _showTip(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showAddWordMenu() {
    showCustomActionSheet<void>(
      context: context,
      title: '添加单词',
      actions: [
        CustomActionSheetAction(
          onPressed: () async {
            Navigator.pop(context);
            final result = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => WordEditScreen(deck: widget.deck),
              ),
            );
            if (result == true) {
              await _loadWords();
              ref.read(deckListProvider.notifier).refreshWordCount(widget.deck.id);
            }
          },
          child: const Text('添加单词'),
        ),
        CustomActionSheetAction(
          onPressed: () async {
            Navigator.pop(context);
            final result = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => BatchAddWordsScreen(deck: widget.deck),
              ),
            );
            if (result == true || result == null) {
              await _loadWords();
              ref.read(deckListProvider.notifier).refreshWordCount(widget.deck.id);
            }
          },
          child: const Text('批量添加'),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
    );
  }

  Future<void> _deleteWord(WordModel word) async {
    if (_isDefaultDeck) {
      _showTip('默认单词本不支持删除单词');
      return;
    }

    final confirmed = await showCustomActionSheet<bool>(
      context: context,
      title: '删除单词',
      message: '确定要删除这个单词吗？',
      actions: [
        CustomActionSheetAction(
          onPressed: () => Navigator.pop(context, true),
          isDestructive: true,
          child: const Text('删除'),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('取消'),
      ),
    );

    if (confirmed == true) {
      if (_isFavoriteDeck) {
        await _wordRepository.removeFromFavoriteDeck(widget.deck.id, word.term);
      } else {
        await _wordRepository.deleteWord(word.id);
      }
      await _loadWords();
      ref.read(deckListProvider.notifier).refreshWordCount(widget.deck.id);
    }
  }

  /// 显示复制成功提示（使用 Overlay，确保在底部弹窗上层可见）
  void _showCopyToast(BuildContext context, String message) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => Positioned(
        bottom: MediaQuery.of(context).padding.bottom + 10,
        left: 10,
        right: 10,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF323232),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 1), () => entry.remove());
  }

  /// 预览单词：底部弹出面板
  Future<void> _showPreviewSheet(WordModel word, bool isLight) async {
    final theme = Theme.of(context);

    // 字段为空时回查词典补全
    if (word.definition?.isNotEmpty != true ||
        word.phonetic?.isNotEmpty != true ||
        word.exampleSentence?.isNotEmpty != true) {
      final dictInfo = await DictionaryRepository().getQuickInfo(word.term);
      word = word.copyWith(
        definition: word.definition?.isNotEmpty == true
            ? word.definition
            : (dictInfo['definition']?.isNotEmpty == true
                ? dictInfo['definition']
                : word.definition),
        phonetic: word.phonetic?.isNotEmpty == true
            ? word.phonetic
            : (dictInfo['phonetic']?.isNotEmpty == true
                ? dictInfo['phonetic']
                : word.phonetic),
        exampleSentence: word.exampleSentence?.isNotEmpty == true
            ? word.exampleSentence
            : (dictInfo['example']?.isNotEmpty == true
                ? dictInfo['example']
                : word.exampleSentence),
      );
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollController) {
            final phonetic = word.phonetic;
            final phoneticUs = word.phoneticUs;
            final useBracket = ref.watch(phoneticDisplayProvider);
            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: isLight ? const Color(0xFFF2F2F7) : const Color(0xFF1C1C1E),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  // 顶部拖动指示条（iOS 风格：36×5pt，20% 透明度）
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isLight
                          ? const Color(0xFF000000).withOpacity(0.20)
                          : const Color(0xFFFFFFFF).withOpacity(0.20),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      children: [
                        // 单词标题行 + CEFR（最右）
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            GestureDetector(
                              onTap: () async {
                                await Clipboard.setData(ClipboardData(text: word.term));
                                if (context.mounted) {
                                  _showCopyToast(context, '已复制「${word.term}」');
                                }
                              },
                              child: Text(
                                word.term,
                                style: theme.textTheme.headlineLarge,
                              ),
                            ),
                            const Spacer(),
                            Transform.translate(
                              offset: const Offset(0, 1),
                              child: _buildCefrTag(word.wordDifficulty, theme),
                            ),
                          ],
                        ),
                        // 音标（根据 TTS 设置显示，美前英后，超宽自动换行）
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(
                            alignment: WrapAlignment.start,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              // 美音
                              if (_ttsVoice == 'us' || _ttsVoice == 'both')
                                if (phoneticUs != null && phoneticUs.isNotEmpty)
                                  _buildPreviewPhoneticItem(
                                    label: 'US',
                                    phonetic: formatPhonetic(phoneticUs, useBracket),
                                    isLight: isLight,
                                    isPrimary: _ttsVoice == 'us' || _ttsVoice == 'both',
                                    onSpeak: () => TtsService.instance.speak(word.term, overrideVoice: 'us'),
                                  ),
                              // 英音
                              if (_ttsVoice == 'uk' || _ttsVoice == 'both')
                                if (phonetic != null && phonetic.isNotEmpty)
                                  _buildPreviewPhoneticItem(
                                    label: 'UK',
                                    phonetic: formatPhonetic(phonetic, useBracket),
                                    isLight: isLight,
                                    isPrimary: _ttsVoice == 'uk',
                                    onSpeak: () => TtsService.instance.speak(word.term, overrideVoice: 'uk'),
                                  ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        // 标签和难度
                        if (word.tag != null && word.tag!.isNotEmpty || word.difficulty > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              children: [
                                if (word.tag != null && word.tag!.isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF007AFF).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      word.tag!,
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        color: const Color(0xFF007AFF),
                                      ),
                                    ),
                                  ),
                                ],
                                if (word.tag != null && word.tag!.isNotEmpty && word.difficulty > 0)
                                  const SizedBox(width: 8),
                                if (word.difficulty > 0) ...[
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: List.generate(
                                      word.difficulty,
                                      (_) => const Icon(
                                        CupertinoIcons.star_fill,
                                        size: 14,
                                        color: Color(0xFFFF9500),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        // 释义
                        _buildPreviewSection('释义', word.definition, isLight),
                        // 例句
                        if (word.exampleSentence != null && word.exampleSentence!.isNotEmpty)
                          _buildPreviewSection('例句', word.exampleSentence!, isLight),
                        // 笔记
                        if (word.note != null && word.note!.isNotEmpty)
                          _buildPreviewSection('笔记', word.note!, isLight,
                              accentColor: const Color(0xFFFF9500)),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

/// 预览弹窗中的音标项（标签 + 音标 + 朗读按钮）
Widget _buildPreviewPhoneticItem({
  required String label,
  required String phonetic,
  required bool isLight,
  required bool isPrimary,
  required VoidCallback onSpeak,
}) {
  final theme = Theme.of(context);
  final primaryColor = theme.colorScheme.primary;
  return Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: isPrimary
              ? primaryColor.withOpacity(0.12)
              : primaryColor.withOpacity(0.06),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: isPrimary
                ? primaryColor
                : primaryColor.withOpacity(0.5),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Transform.translate(
        offset: const Offset(0, -1),
        child: Text(
          phonetic,
          style: theme.textTheme.labelSmall?.copyWith(
            color: isLight
                ? AppTheme.lightTextSecondary
                : AppTheme.darkTextSecondary,
          ),
        ),
      ),
      const SizedBox(width: 6),
      GestureDetector(
        onTap: onSpeak,
        child: Icon(
          CupertinoIcons.speaker_2_fill,
          size: 14,
          color: isLight
              ? AppTheme.lightTextSecondary
              : AppTheme.darkTextSecondary,
        ),
      ),
    ],
  );
}

  Widget _buildPreviewSection(String title, String content, bool isLight, {Color? accentColor}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: accentColor ?? (isLight ? AppTheme.lightTextPrimary : AppTheme.darkTextPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            content.replaceAll(r'\n', '\n'),
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.5,
              color: isLight ? AppTheme.lightTextPrimary : AppTheme.darkTextPrimary,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  /// 分享单词
  void _shareWord(WordModel word) {
    final buffer = StringBuffer();
    buffer.writeln('📖 ${word.term}');
    if (word.phonetic != null && word.phonetic!.isNotEmpty) {
      buffer.writeln('🔊 ${word.phonetic}');
    }
    buffer.writeln('📝 ${word.definition}');
    if (word.exampleSentence != null && word.exampleSentence!.isNotEmpty) {
      buffer.writeln('💬 ${word.exampleSentence}');
    }
    if (word.note != null && word.note!.isNotEmpty) {
      buffer.writeln('✏️ 笔记：${word.note}');
    }
    buffer.writeln('\n— 来自 FlashMemo');

    Share.share(buffer.toString(), subject: 'FlashMemo: ${word.term}');
  }
}

/// CEFR 等级标签（顶级函数，供 DeckDetailScreen 和 _WordListTile 共用）
Widget _buildCefrTag(int level, ThemeData theme) {
  final (label, color) = switch (level) {
    1 => ('A1', const Color(0xFF34C759)),
    2 => ('A2', const Color(0xFF34C759)),
    3 => ('B1', const Color(0xFFFF9500)),
    4 => ('B2', const Color(0xFFFF9500)),
    5 => ('C1', const Color(0xFFFF3B30)),
    6 => ('C2', const Color(0xFFFF3B30)),
    _ => ('A1', const Color(0xFF34C759)),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      label,
      style: theme.textTheme.labelSmall?.copyWith(
        color: color,
      ),
    ),
  );
}

/// 单词列表项组件
class _WordListTile extends StatelessWidget {
  final WordModel word;
  final bool isLight;
  final bool usePhoneticBracket;
  final String ttsVoice;
  final bool canDelete;
  final VoidCallback onToggleStar;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onPreview;
  final VoidCallback onShare;
  final VoidCallback onNote;

  const _WordListTile({
    required this.word,
    required this.isLight,
    required this.usePhoneticBracket,
    required this.ttsVoice,
    this.canDelete = true,
    required this.onToggleStar,
    required this.onEdit,
    required this.onDelete,
    required this.onPreview,
    required this.onShare,
    required this.onNote,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phoneticText = getListPhoneticText(
      ttsVoice: ttsVoice,
      phonetic: word.phonetic,
      phoneticUs: word.phoneticUs,
      useBracket: usePhoneticBracket,
    );
    return Slidable(
      groupTag: 'deck_detail_words',
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: canDelete ? 0.45 : 0.30,
        children: [
          SlidableAction(
            onPressed: (_) => onNote(),
            backgroundColor: const Color(0xFF34C759),
            foregroundColor: Colors.white,
            icon: CupertinoIcons.doc_text,
            label: '笔记',
          ),
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: const Color(0xFF007AFF),
            foregroundColor: Colors.white,
            icon: CupertinoIcons.pencil,
            label: '编辑',
          ),
          if (canDelete)
            SlidableAction(
              onPressed: (_) => onDelete(),
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              icon: CupertinoIcons.delete,
              label: '删除',
            ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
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
      child: InkWell(
        onTap: onPreview,
        onLongPress: onShare,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 星标按钮（圆形背景，增强视觉重量和对齐）
              GestureDetector(
                onTap: onToggleStar,
                child: Transform.translate(
                  offset: const Offset(-3, 0),
                  child: Container(
                    width: 28,
                    height: 28,
                  decoration: BoxDecoration(
                    color: word.isStarred
                        ? const Color(0xFFFF9500).withOpacity(0.12)
                        : (isLight
                            ? AppTheme.lightTextSecondary.withOpacity(0.08)
                            : AppTheme.darkTextSecondary.withOpacity(0.08)),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      word.isStarred ? CupertinoIcons.star_fill : CupertinoIcons.star,
                      color: word.isStarred
                          ? const Color(0xFFFF9500)
                          : (isLight
                              ? AppTheme.lightTextTertiary
                              : AppTheme.darkTextTertiary),
                      size: 18,
                    ),
                  ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              // 单词信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word.term,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      word.definition.replaceAll(r'\n', '\n'),
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // 标签和难度
                    if (word.tag != null && word.tag!.isNotEmpty || word.difficulty > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            if (word.tag != null && word.tag!.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF007AFF).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  word.tag!,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: const Color(0xFF007AFF),
                                  ),
                                ),
                              ),
                            ],
                            if (word.tag != null && word.tag!.isNotEmpty && word.difficulty > 0)
                              const SizedBox(width: 6),
                            if (word.difficulty > 0) ...[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(
                                  word.difficulty,
                                  (_) => const Icon(
                                    CupertinoIcons.star_fill,
                                    size: 12,
                                    color: Color(0xFFFF9500),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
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
                        color: isLight
                            ? AppTheme.lightTextSecondary
                            : AppTheme.darkTextSecondary,
                        height: 1.4,
                      ),
                    ),
                  if (phoneticText.isNotEmpty && word.wordDifficulty > 0)
                    const SizedBox(height: 4),
                  _buildCefrTag(word.wordDifficulty, theme),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
