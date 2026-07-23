import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/dict_entry_model.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../domain/services/tts_service.dart';
import '../../../l10n/generated/app_localizations.dart';

/// 词典单词详情页
/// 展示单词的音标、释义、例句，支持发音和加入单词本
class WordDetailScreen extends StatefulWidget {
  final DictEntryModel entry;

  const WordDetailScreen({
    super.key,
    required this.entry,
  });

  @override
  State<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends State<WordDetailScreen> {
  final DeckRepository _deckRepository = DeckRepository();
  final WordRepository _wordRepository = WordRepository();
  final ReviewRepository _reviewRepository = ReviewRepository();
  final DictionaryRepository _dictionaryRepository = DictionaryRepository();

  bool _isPlaying = false;

  /// 朗读单词
  Future<void> _onSpeak() async {
    if (_isPlaying) return;
    setState(() => _isPlaying = true);
    await TtsService.instance.speak(widget.entry.word);
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _isPlaying = false);
  }

  /// 显示选择单词本对话框
  Future<void> _showAddToDeckDialog() async {
    final decks = await _deckRepository.getAllDecks();
    if (!mounted) return;

    if (decks.isEmpty) {
      _showTip('请先创建一个单词本');
      return;
    }

    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text('将「${widget.entry.word}」添加到'),
        message: const Text('选择一个单词本'),
        actions: decks.map((deck) {
          return CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(context);
              await _addWordToDeck(deck);
            },
            child: Text(
              deck.isDefault
                  ? (AppLocalizations.of(context)?.defaultDeck ?? deck.name)
                  : deck.name,
            ),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
      ),
    );
  }

  /// 添加单词到单词本
  Future<void> _addWordToDeck(DeckModel deck) async {
    try {
      // 先检查是否已存在
      final existing = await _wordRepository.getWordsByDeckId(deck.id);
      final isDuplicate = existing.any(
        (w) => w.term.toLowerCase() == widget.entry.word.toLowerCase(),
      );
      if (isDuplicate) {
        if (mounted) _showTip('该单词本中已存在「${widget.entry.word}」');
        return;
      }

      // 创建单词
      final wordId = await _wordRepository.createWord(
        deckId: deck.id,
        term: widget.entry.word,
        phonetic: widget.entry.phonetic,
        definition: widget.entry.translation ?? widget.entry.definition ?? '',
        exampleSentence: widget.entry.example,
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
      }
    } catch (e, stackTrace) {
      AppLogger.e('添加单词失败', error: e, stackTrace: stackTrace);
      if (mounted) _showTip('添加失败，请重试');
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
    final entry = widget.entry;

    final definition = entry.translation ?? entry.definition ?? '';
    final hasExample = entry.example != null && entry.example!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('单词详情'),
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // 收藏按钮
          IconButton(
            icon: const Icon(CupertinoIcons.add_circled),
            onPressed: _showAddToDeckDialog,
            tooltip: '加入单词本',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 单词 + 发音按钮
            _buildWordHeader(theme, isLight),

            const SizedBox(height: 24),

            // 释义
            if (definition.isNotEmpty) ...[
              _buildSectionTitle('释义', theme, isLight),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  definition,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: isLight
                        ? AppTheme.lightTextPrimary
                        : AppTheme.darkTextPrimary,
                  ),
                ),
              ),
            ],

            // 例句
            if (hasExample) ...[
              const SizedBox(height: 20),
              _buildSectionTitle('例句', theme, isLight),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  entry.example!,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: isLight
                        ? AppTheme.lightTextSecondary
                        : AppTheme.darkTextSecondary,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 32),

            // 底部加入单词本按钮
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _showAddToDeckDialog,
                icon: const Icon(CupertinoIcons.add),
                label: const Text('加入单词本'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 单词标题栏（单词 + 音标 + 发音按钮）
  Widget _buildWordHeader(ThemeData theme, bool isLight) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 单词
          Text(
            widget.entry.word,
            style: theme.textTheme.displayLarge?.copyWith(
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          // 音标 + 发音按钮
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.entry.phonetic != null &&
                  widget.entry.phonetic!.isNotEmpty)
                Text(
                  widget.entry.phonetic!,
                  style: TextStyle(
                    fontSize: 18,
                    color: theme.colorScheme.primary,
                    fontFamily: 'serif',
                  ),
                ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _onSpeak,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isPlaying
                        ? CupertinoIcons.volume_up
                        : CupertinoIcons.volume_down,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 小节标题
  Widget _buildSectionTitle(String title, ThemeData theme, bool isLight) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: isLight
            ? AppTheme.lightTextSecondary
            : AppTheme.darkTextSecondary,
        letterSpacing: 0.5,
      ),
    );
  }
}
