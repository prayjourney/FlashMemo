import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/phonetic_display_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../core/utils/deck_display.dart';
import '../../../data/models/word_model.dart';
import '../../../data/models/study_session_pause.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../domain/services/tts_service.dart';
import '../study/flashcard_screen.dart';
import '../study/quick_review_screen.dart';
import 'batch_add_words_screen.dart';
import 'word_edit_screen.dart';
import 'word_note_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:share_plus/share_plus.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_action_sheet.dart';
import '../../widgets/empty_state_widget.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../../l10n/app_text.dart';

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
  bool get _isFavoriteDeck => isFavoriteDeck(widget.deck);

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

  /// 从当前单词本直接开始学习，不再经过学习计划/选词页
  Future<void> _startStudy() async {
    final reviewRepository = ReviewRepository();
    final settingsRepository = SettingsRepository();

    // 保留未完成的暂停会话提示，避免重复学习或丢失进度
    try {
      final pauseJson = await settingsRepository.getSetting('study_session_pause');
      if (pauseJson != null && pauseJson.isNotEmpty) {
        final pause = StudySessionPauseModel.fromJsonString(pauseJson);
        if (!pause.isExpired && pause.remainingCount > 0 && mounted) {
          _showResumeDialog(pause);
          return;
        }
      }
    } catch (e, stackTrace) {
      AppLogger.e('检查暂停会话失败', error: e, stackTrace: stackTrace);
    }

    final dueCount = await reviewRepository.getDueCount(widget.deck.id);
    final isDefaultDeck = widget.deck.isDefault;
    final difficultySetting = await settingsRepository
        .getSettingWithDefault('study_plan_difficulty_level');
    final level = int.tryParse(difficultySetting.isNotEmpty
        ? difficultySetting
        : await settingsRepository.getSettingWithDefault('word_difficulty_level')) ?? 1;
    final (minCefr, maxCefr) = switch (level) {
      1 => (1, 2),
      2 => (3, 4),
      3 => (5, 6),
      _ => (1, 2),
    };
    final availableNew = await reviewRepository.getNewWordCount(
      widget.deck.id,
      minCefr: isDefaultDeck ? null : minCefr,
      maxCefr: isDefaultDeck ? null : maxCefr,
    );
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardScreen(
          deck: widget.deck,
          newWordCount: availableNew > 10 ? 10 : availableNew,
          reviewCount: dueCount,
        ),
      ),
    ).then((_) => _loadWords());
  }

  void _showResumeDialog(StudySessionPauseModel pause) {
    final percent = (pause.progress * 100).round();
    showAppSheet<void>(
      context,
      isDismissible: false,
      enableDrag: false,
      builder: (sheetContext) {
        return AppSheetSurface(
          title: tr('继续上次学习？'),
          subtitle: tr('上次学习完成了 {percent}%，还剩 {remaining} 个单词', {'percent': '$percent', 'remaining': '${pause.remainingCount}'}),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 6),
              AppProgressBar(value: pause.progress, height: 8),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: AppSecondaryButton(
                      label: tr('重新开始'),
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        await SettingsRepository().setSetting('study_session_pause', '');
                        if (mounted) _startStudy();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppPrimaryButton(
                      label: tr('继续学习'),
                      height: 50,
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        final deck = await DeckRepository().getDeckById(pause.deckId);
                        if (deck != null && mounted) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FlashcardScreen(
                                deck: deck,
                                newWordCount: pause.newWordCount,
                                reviewCount: pause.reviewCount,
                                resumeData: pause,
                              ),
                            ),
                          ).then((_) => _loadWords());
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _openQuickReview() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => QuickReviewScreen(deck: widget.deck)),
    ).then((_) => _loadWords());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);
    final accentColor = _isFavoriteDeck
        ? AppTheme.orange
        : AppTheme.accentColors.values.elementAt(
            widget.deck.color % AppTheme.accentColors.length,
          );
    final deckTitle = deckDisplayName(widget.deck);

    return AppSubPageScaffold(
      title: deckTitle,
      trailing: (!widget.deck.isDefault && !widget.deck.isSystem)
          ? AppCircleButton(
              icon: CupertinoIcons.add,
              onTap: _showAddWordMenu,
            )
          : null,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 单词本信息卡片
            AppCard(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              radius: AppRadius.lg,
              bordered: false,
              shadow: false,
              color: accentColor.withValues(alpha: isLight ? 0.08 : 0.14),
              child: Row(
                children: [
                  AppIconBadge(
                    icon: _isFavoriteDeck
                        ? CupertinoIcons.star_fill
                        : CupertinoIcons.folder_fill,
                    color: accentColor,
                    size: 56,
                    iconSize: 28,
                    radius: AppRadius.lg,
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
                                deckTitle,
                                style: theme.textTheme.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              tr('{count} 词', {'count': '$_totalCount'}),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        if (widget.deck.description != null &&
                            widget.deck.description!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              deckDisplayDescription(widget.deck),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppTheme.textSecondary(context),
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
                  child: AppPrimaryButton(
                    label: tr('开始学习'),
                    icon: CupertinoIcons.play_fill,
                    onPressed: _words.isEmpty ? null : _startStudy,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppTonalButton(
                    label: tr('随机复习'),
                    icon: CupertinoIcons.shuffle,
                    color: accentColor,
                    onPressed: _words.isEmpty ? null : _openQuickReview,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 搜索框
            TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {});
                _debounceTimer?.cancel();
                _debounceTimer = Timer(const Duration(milliseconds: 500), () {
                  _performSearch(value);
                });
              },
              textInputAction: TextInputAction.search,
              style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
              decoration: InputDecoration(
                hintText: tr('搜索单词...'),
                fillColor: AppTheme.surface(context),
                prefixIcon: Icon(
                  CupertinoIcons.search,
                  size: 18,
                  color: AppTheme.textTertiary(context),
                ),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 40, minHeight: 40),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          CupertinoIcons.clear_thick_circled,
                          size: 18,
                          color: AppTheme.textTertiary(context),
                        ),
                        onPressed: () {
                          _searchController.clear();
                          _debounceTimer?.cancel();
                          setState(() {});
                          _performSearch('');
                        },
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),

            const SizedBox(height: 12),

            // 筛选栏
            Row(
              children: [
                Expanded(
                  child: Text(
                    _searchController.text.isNotEmpty
                        ? tr('{count} 个结果', {'count': '${_words.length}'})
                        : _getFilterLabel(),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                AppChip(
                  label: _getFilterButtonLabel(),
                  icon: CupertinoIcons.chevron_down,
                  selected: _currentFilter != 'all',
                  onTap: () => _showFilterPicker(context),
                ),
              ],
            ),

            const SizedBox(height: 6),

            // 单词列表
            Expanded(
              child: _isLoading || _isSearching
                  ? const Center(child: CupertinoActivityIndicator(radius: 14))
                  : _words.isEmpty
                      ? _buildEmptyState(
                          _searchController.text.isNotEmpty ||
                              _currentFilter != 'all',
                        )
                      : SlidableAutoCloseBehavior(
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: _words.length,
                            itemBuilder: (context, index) {
                              final word = _words[index];
                              return _WordListTile(
                                word: word,
                                usePhoneticBracket:
                                    ref.watch(phoneticDisplayProvider),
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
                                    ref
                                        .read(deckListProvider.notifier)
                                        .refreshWordCount(widget.deck.id);
                                  }
                                },
                                onDelete: () => _deleteWord(word),
                                onPreview: () async => _showPreviewSheet(word),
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
    );
  }

  String _getFilterLabel() {
    switch (_currentFilter) {
      case 'starred':
        return tr('{count} 个星标', {'count': '$_starredCount'});
      case 'noted':
        return tr('{count} 个笔记', {'count': '${_words.length}'});
      case 'beginner':
        return tr('{count} 个初级', {'count': '${_words.length}'});
      case 'intermediate':
        return tr('{count} 个中级', {'count': '${_words.length}'});
      case 'advanced':
        return tr('{count} 个高级', {'count': '${_words.length}'});
      default:
        return tr('{count} 个单词', {'count': '$_totalCount'});
    }
  }

  String _getFilterButtonLabel() {
    switch (_currentFilter) {
      case 'starred': return tr('星标');
      case 'noted': return tr('笔记');
      case 'beginner': return tr('初级');
      case 'intermediate': return tr('中级');
      case 'advanced': return tr('高级');
      default: return tr('筛选');
    }
  }

  void _showFilterPicker(BuildContext context) {
    showCustomActionSheet<void>(
      context: context,
      title: tr('筛选单词'),
      actions: [
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'all');
            _performSearch(_searchController.text);
          },
          child: Text(tr('全部')),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'starred');
            _performSearch(_searchController.text);
          },
          child: Text(tr('星标')),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'noted');
            _performSearch(_searchController.text);
          },
          child: Text(tr('笔记')),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'beginner');
            _performSearch(_searchController.text);
          },
          child: Text(tr('初级 (A1-A2)')),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'intermediate');
            _performSearch(_searchController.text);
          },
          child: Text(tr('中级 (B1-B2)')),
        ),
        CustomActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            setState(() => _currentFilter = 'advanced');
            _performSearch(_searchController.text);
          },
          child: Text(tr('高级 (C1-C2)')),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('取消')),
      ),
    );
  }

  Widget _buildEmptyState(bool isSearching) {
    return EmptyStateWidget(
      icon: isSearching ? CupertinoIcons.search : CupertinoIcons.doc_text,
      title: isSearching ? tr('未找到匹配单词') : tr('还没有单词'),
      description: isSearching
          ? tr('尝试其他关键词')
          : (widget.deck.isDefault || widget.deck.isSystem)
              ? tr('暂无单词')
              : tr('点击右上角的 + 添加单词'),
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
      title: tr('添加单词'),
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
          child: Text(tr('添加单词')),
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
          child: Text(tr('批量添加')),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('取消')),
      ),
    );
  }

  Future<void> _deleteWord(WordModel word) async {
    if (_isDefaultDeck) {
      _showTip(tr('默认单词本不支持删除单词'));
      return;
    }

    final confirmed = await showCustomActionSheet<bool>(
      context: context,
      title: tr('删除单词'),
      message: tr('确定要删除这个单词吗？'),
      actions: [
        CustomActionSheetAction(
          onPressed: () => Navigator.pop(context, true),
          isDestructive: true,
          child: Text(tr('删除')),
        ),
      ],
      cancelButton: CustomActionSheetAction(
        onPressed: () => Navigator.pop(context, false),
        child: Text(tr('取消')),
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
        bottom: MediaQuery.of(context).padding.bottom + 16,
        left: 24,
        right: 24,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF323232),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 1), () => entry.remove());
  }

  /// 预览单词：底部弹出面板
  Future<void> _showPreviewSheet(WordModel word) async {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);

    // 字段为空时回查词典补全
    if (word.definition.isEmpty ||
        word.phonetic?.isNotEmpty != true ||
        word.exampleSentence?.isNotEmpty != true) {
      final dictInfo = await DictionaryRepository().getQuickInfo(word.term);
      word = word.copyWith(
        definition: word.definition.isNotEmpty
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
    if (!mounted) return;
    showAppSheet(
      context,
      isScrollControlled: true,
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
                color: isLight ? AppTheme.lightBackground : AppTheme.darkSurface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
              ),
              child: Column(
                children: [
                  // 顶部拖动指示条（iOS 风格：36×5pt，20% 透明度）
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: (isLight ? Colors.black : Colors.white)
                          .withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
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
                                  _showCopyToast(context, tr('已复制「{text}」', {'text': word.term}));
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
                                    isPrimary: _ttsVoice == 'us' || _ttsVoice == 'both',
                                    onSpeak: () => TtsService.instance.speak(word.term, overrideVoice: 'us'),
                                  ),
                              // 英音
                              if (_ttsVoice == 'uk' || _ttsVoice == 'both')
                                if (phonetic != null && phonetic.isNotEmpty)
                                  _buildPreviewPhoneticItem(
                                    label: 'UK',
                                    phonetic: formatPhonetic(phonetic, useBracket),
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
                                  AppChip(
                                    label: word.tag!,
                                    color: AppTheme.blue,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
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
                                        color: AppTheme.orange,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        // 释义
                        _buildPreviewSection(tr('释义'), word.definition),
                        // 例句
                        if (word.exampleSentence != null && word.exampleSentence!.isNotEmpty)
                          _buildPreviewSection(tr('例句'), word.exampleSentence!),
                        // 笔记
                        if (word.note != null && word.note!.isNotEmpty)
                          _buildPreviewSection(tr('笔记'), word.note!,
                              accentColor: AppTheme.orange),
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
  required bool isPrimary,
  required VoidCallback onSpeak,
}) {
  final theme = Theme.of(context);
  final primaryColor = theme.colorScheme.primary;
  final secondary = AppTheme.textSecondary(context);
  return Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: isPrimary
              ? primaryColor.withValues(alpha: 0.12)
              : primaryColor.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: isPrimary
                ? primaryColor
                : primaryColor.withValues(alpha: 0.5),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Transform.translate(
        offset: const Offset(0, -1),
        child: Text(
          phonetic,
          style: theme.textTheme.labelSmall?.copyWith(color: secondary),
        ),
      ),
      const SizedBox(width: 6),
      GestureDetector(
        onTap: onSpeak,
        child: Icon(
          CupertinoIcons.speaker_2_fill,
          size: 14,
          color: secondary,
        ),
      ),
    ],
  );
}

  Widget _buildPreviewSection(String title, String content, {Color? accentColor}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: accentColor ?? AppTheme.textPrimary(context),
          ),
        ),
        const SizedBox(height: 6),
        AppCard(
          padding: const EdgeInsets.all(16),
          shadow: false,
          child: SizedBox(
            width: double.infinity,
            child: Text(
              content.replaceAll(r'\n', '\n'),
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.5,
                color: AppTheme.textPrimary(context),
              ),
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
      buffer.writeln(tr('✏️ 笔记：{note}', {'note': '${word.note}'}));
    }
    buffer.writeln('\n— 来自 闪卡单词');

    Share.share(buffer.toString(), subject: tr('闪卡单词: {word}', {'word': word.term}));
  }
}

/// CEFR 等级标签（顶级函数，供 DeckDetailScreen 和 _WordListTile 共用）
Widget _buildCefrTag(int level, ThemeData theme) {
  final (label, color) = switch (level) {
    1 => ('A1', AppTheme.green),
    2 => ('A2', AppTheme.green),
    3 => ('B1', AppTheme.orange),
    4 => ('B2', AppTheme.orange),
    5 => ('C1', AppTheme.red),
    6 => ('C2', AppTheme.red),
    _ => ('A1', AppTheme.green),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppRadius.xs),
    ),
    child: Text(
      label,
      style: theme.textTheme.labelSmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// 单词列表项组件
class _WordListTile extends StatelessWidget {
  final WordModel word;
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
    final secondary = AppTheme.textSecondary(context);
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
            backgroundColor: AppTheme.green,
            foregroundColor: Colors.white,
            icon: CupertinoIcons.doc_text,
            label: tr('笔记'),
          ),
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: AppTheme.blue,
            foregroundColor: Colors.white,
            icon: CupertinoIcons.pencil,
            label: tr('编辑'),
          ),
          if (canDelete)
            SlidableAction(
              onPressed: (_) => onDelete(),
              backgroundColor: AppTheme.red,
              foregroundColor: Colors.white,
              icon: CupertinoIcons.delete,
              label: tr('删除'),
            ),
        ],
      ),
      child: AppCard(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: EdgeInsets.zero,
        radius: AppRadius.lg,
        onTap: onPreview,
        onLongPress: onShare,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 星标按钮（圆形底，增强视觉重量和对齐）
              Transform.translate(
                offset: const Offset(-3, 0),
                child: AppCircleButton(
                  icon: word.isStarred
                      ? CupertinoIcons.star_fill
                      : CupertinoIcons.star,
                  color: word.isStarred
                      ? AppTheme.orange
                      : AppTheme.textTertiary(context),
                  backgroundColor: word.isStarred
                      ? AppTheme.orange.withValues(alpha: 0.12)
                      : AppTheme.fill(context),
                  size: 28,
                  iconSize: 16,
                  onTap: onToggleStar,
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
                    if ((word.tag != null && word.tag!.isNotEmpty) ||
                        word.difficulty > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            if (word.tag != null && word.tag!.isNotEmpty) ...[
                              AppChip(
                                label: word.tag!,
                                color: AppTheme.blue,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                              ),
                            ],
                            if (word.tag != null &&
                                word.tag!.isNotEmpty &&
                                word.difficulty > 0)
                              const SizedBox(width: 6),
                            if (word.difficulty > 0) ...[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(
                                  word.difficulty,
                                  (_) => const Icon(
                                    CupertinoIcons.star_fill,
                                    size: 12,
                                    color: AppTheme.orange,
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
                        color: secondary,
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
    );
  }
}
