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
import '../../widgets/app_ui.dart';
import '../../../../l10n/app_text.dart';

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
      _showTip(tr('请输入有效的英文单词'));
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
        _showTip(tr('添加失败: {error}', {'error': e.toString()}));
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

    showAppSheet(
      context,
      builder: (sheetContext) {
        return AppSheetSurface(
          title: tr('批量添加结果'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppCard(
                padding: const EdgeInsets.all(16),
                shadow: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildResultRow(
                      theme,
                      icon: CupertinoIcons.checkmark_circle_fill,
                      color: AppTheme.green,
                      label: tr('成功添加 {count} 个单词', {'count': '$addedCount'}),
                    ),
                    const SizedBox(height: 10),
                    _buildResultRow(
                      theme,
                      icon: CupertinoIcons.arrow_2_circlepath,
                      color: AppTheme.orange,
                      label: tr('跳过 {count} 个已存在', {'count': '$duplicateCount'}),
                    ),
                    const SizedBox(height: 10),
                    _buildResultRow(
                      theme,
                      icon: CupertinoIcons.xmark_circle_fill,
                      color: AppTheme.red,
                      label: tr('未找到 {count} 个单词', {'count': '$notFoundCount'}),
                    ),
                    if (notFoundWords.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const AppHairline(),
                      const SizedBox(height: 12),
                      Text(
                        tr('以下单词未找到：'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: notFoundWords
                            .map((w) => AppChip(
                                  label: w,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppPrimaryButton(
                label: tr('确定'),
                height: 48,
                onPressed: () => Navigator.pop(sheetContext),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildResultRow(
    ThemeData theme, {
    required IconData icon,
    required Color color,
    required String label,
  }) {
    return Row(
      children: [
        AppIconBadge(
          icon: icon,
          color: color,
          size: 26,
          iconSize: 14,
          radius: AppRadius.sm,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = AppTheme.isLight(context);

    return AppSubPageScaffold(
      title: tr('批量添加单词'),
      trailing: _isLoading
          ? const Padding(
              padding: EdgeInsets.only(right: 8),
              child: CupertinoActivityIndicator(radius: 8),
            )
          : TextButton(
              onPressed: _onSubmit,
              child: Text(
                tr('开始添加'),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 提示文本
            AppCard(
              padding: const EdgeInsets.all(12),
              radius: AppRadius.md,
              color: theme.colorScheme.primary.withValues(
                alpha: isLight ? 0.08 : 0.14,
              ),
              bordered: false,
              shadow: false,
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
                      tr('每行输入一个英文单词或词组（如 "abandon" 或 "take away"）。系统将自动从内置词典匹配音标、释义和例句。'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        height: 1.5,
                        color: AppTheme.textSecondary(context),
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
                  fillColor: AppTheme.surface(context),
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
                  tr('已识别 {count} 个有效单词', {'count': '$_parsedCount'}),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                if (_parsedCount > 0)
                  TextButton.icon(
                    onPressed: () {
                      _controller.clear();
                      setState(() => _parsedCount = 0);
                    },
                    icon: const Icon(CupertinoIcons.clear, size: 16),
                    label: Text(tr('清空')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
