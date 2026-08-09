import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/repositories/deck_repository.dart';
import '../../../domain/providers/deck_provider.dart';
import '../../../data/models/deck_model.dart';
import '../../../data/models/dict_entry_model.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/word_repository.dart';

/// 批量添加单词页面
/// 支持多行输入，自动从内置词典补全音标、释义、例句
class BatchAddWordsScreen extends ConsumerStatefulWidget {
  final DeckModel deck;

  const BatchAddWordsScreen({super.key, required this.deck});

  @override
  ConsumerState<BatchAddWordsScreen> createState() => _BatchAddWordsScreenState();
}

class _BatchAddWordsScreenState extends ConsumerState<BatchAddWordsScreen> {
  final TextEditingController _controller = TextEditingController();
  final WordRepository _wordRepository = WordRepository();
  final DictionaryRepository _dictRepository = DictionaryRepository();
  final ReviewRepository _reviewRepository = ReviewRepository();
  final DeckRepository _deckRepository = DeckRepository();

  bool _isLoading = false;
  int _parsedCount = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 简单正则：仅包含英文字母、空格、连字符和撇号，且不全为数字
  bool _isValidWord(String text) {
    if (text.isEmpty) return false;
    // 至少包含一个英文字母
    if (!RegExp(r'[a-zA-Z]').hasMatch(text)) return false;
    // 不能是纯数字
    if (RegExp(r'^[0-9\s]+$').hasMatch(text)) return false;
    // 允许字母、空格、连字符、撇号
    return RegExp(r"^[a-zA-Z\s\-']+$").hasMatch(text);
  }

  /// 解析输入文本，返回有效单词列表
  List<String> _parseInput() {
    final raw = _controller.text;
    final lines = raw.split('\n');
    final List<String> words = [];
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      if (!_isValidWord(trimmed)) continue;
      words.add(trimmed);
    }
    return words;
  }

  void _onTextChanged() {
    final words = _parseInput();
    if (words.length != _parsedCount) {
      setState(() => _parsedCount = words.length);
    }
  }

  Future<void> _onSubmit() async {
    final words = _parseInput();
    if (words.isEmpty) {
      _showTip('请输入有效的英文单词');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. 获取当前单词本已有单词，用于去重
      final existingWords = await _wordRepository.getWordsByDeckId(widget.deck.id);
      final existingTerms = existingWords.map((w) => w.term.toLowerCase()).toSet();

      // 2. 与输入去重
      final uniqueWords = <String>[];
      final duplicates = <String>[];
      for (final word in words) {
        final lower = word.toLowerCase();
        if (existingTerms.contains(lower)) {
          duplicates.add(word);
        } else {
          uniqueWords.add(word);
          existingTerms.add(lower); // 防止输入列表内部重复
        }
      }

      // 3. 批量查询词典
      final Map<String, DictEntryModel> dictMap = await _dictRepository.lookupBatch(uniqueWords);

      final added = <String>[];
      final notFound = <String>[];

      // 4. 逐个插入
      for (final word in uniqueWords) {
        final entry = dictMap[word];
        if (entry == null) {
          notFound.add(word);
          continue;
        }

        final wordId = await _wordRepository.createWord(
          deckId: widget.deck.id,
          term: entry.word,
          phonetic: entry.phonetic,
          phoneticUs: entry.phoneticUs,
          definition: entry.definition ?? entry.translation ?? entry.word,
          source: 1, // 从词典导入
        );

        if (wordId > 0) {
          await _reviewRepository.createReview(wordId);
          added.add(word);
        } else {
          notFound.add(word);
        }
      }

      if (added.isNotEmpty) {
        await _deckRepository.updateWordCount(widget.deck.id);
      }

      if (mounted) {
        setState(() => _isLoading = false);
        if (added.isNotEmpty) {
          ref.read(deckListProvider.notifier).loadDecks();
        }
        _showResultDialog(
          addedCount: added.length,
          duplicateCount: duplicates.length,
          notFoundCount: notFound.length,
          notFoundWords: notFound,
        );
        // 如果有成功添加的，清空输入框
        if (added.isNotEmpty) {
          _controller.clear();
          setState(() => _parsedCount = 0);
        }
      }

      AppLogger.i(
        '批量添加完成: added=${added.length}, duplicates=${duplicates.length}, notFound=${notFound.length}',
      );
    } catch (e, stackTrace) {
      AppLogger.e('批量添加失败', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isLoading = false);
        _showTip('添加失败: ${e.toString()}');
      }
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

  void _showResultDialog({
    required int addedCount,
    required int duplicateCount,
    required int notFoundCount,
    required List<String> notFoundWords,
  }) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    showModalBottomSheet(
      context: context,
      backgroundColor: isLight ? const Color(0xFFF2F2F7) : const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isLight
                        ? const Color(0xFF000000).withOpacity(0.20)
                        : const Color(0xFFFFFFFF).withOpacity(0.20),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '批量添加结果',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w400,
                    color: isLight ? Colors.black54 : Colors.white60,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  decoration: BoxDecoration(
                    color: isLight ? Colors.white : const Color(0xFF2C2C2E),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(CupertinoIcons.checkmark_circle_fill, color: Color(0xFF34C759), size: 18),
                          const SizedBox(width: 8),
                          Text('成功添加 $addedCount 个单词'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(CupertinoIcons.arrow_2_circlepath, color: Color(0xFFFF9500), size: 18),
                          const SizedBox(width: 8),
                          Text('跳过 $duplicateCount 个已存在'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(CupertinoIcons.xmark_circle_fill, color: Color(0xFFFF3B30), size: 18),
                          const SizedBox(width: 8),
                          Text('未找到 $notFoundCount 个单词'),
                        ],
                      ),
                      if (notFoundWords.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          '以下单词未找到：',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isLight ? AppTheme.lightTextSecondary : AppTheme.darkTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: notFoundWords.map((w) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              w,
                              style: theme.textTheme.labelSmall,
                            ),
                          )).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  decoration: BoxDecoration(
                    color: isLight ? Colors.white : const Color(0xFF2C2C2E),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      '确定',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return Scaffold(
      appBar: AppBar(
        title: const Text('批量添加单词'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _onSubmit,
            child: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('开始添加'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 提示文本
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    CupertinoIcons.info_circle_fill,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '每行输入一个英文单词或词组（如 "abandon" 或 "take away"）。'
                      '系统将自动从内置词典匹配音标、释义和例句。',
                      style: theme.textTheme.labelSmall?.copyWith(
                        height: 1.5,
                        color: isLight
                            ? AppTheme.lightTextSecondary
                            : AppTheme.darkTextSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // 输入框
            Expanded(
              child: TextField(
                controller: _controller,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                autocorrect: false,
                enableSuggestions: false,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
                decoration: InputDecoration(
                  hintText: '在此粘贴单词列表...\nabandon\ntake away\nresilience',
                  hintStyle: TextStyle(
                    color: isLight
                        ? AppTheme.lightTextSecondary.withOpacity(0.5)
                        : AppTheme.darkTextSecondary.withOpacity(0.5),
                  ),
                  filled: true,
                  fillColor: isLight ? AppTheme.lightSurface : AppTheme.darkSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
                onChanged: (_) => _onTextChanged(),
              ),
            ),
            const SizedBox(height: 12),
            // 底部统计
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '已识别 $_parsedCount 个有效单词',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isLight
                        ? AppTheme.lightTextSecondary
                        : AppTheme.darkTextSecondary,
                  ),
                ),
                if (_parsedCount > 0)
                  TextButton.icon(
                    onPressed: () {
                      _controller.clear();
                      setState(() => _parsedCount = 0);
                    },
                    icon: const Icon(CupertinoIcons.clear, size: 16),
                    label: const Text('清空'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
